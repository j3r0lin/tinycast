import CoreServices
import Darwin
import Foundation

/// Looks a term up in the dictionaries enabled in Dictionary.app, entirely on this Mac.
enum DictionaryService {
    /// Blocking and parse-heavy for a long entry, so the session runs it off the main actor.
    nonisolated static func entry(for term: String, in scope: DictionaryScope) -> DictionaryEntry? {
        if let blocks = DictionaryRecords.resolved?.blocks(for: term, in: scope) {
            return DictionaryEntry(term: term, blocks: blocks)
        }
        // The public call reads every enabled dictionary, so it cannot answer for the thesauri alone.
        guard scope == .dictionary else { return nil }
        return plainText(for: term).map { DictionaryEntry(term: term, plainText: $0) }
    }

    struct Answer: Sendable {
        let candidates: [DictionaryCandidate]
        /// The first candidate's page, so the list and its definition appear together.
        let entry: DictionaryEntry?
    }

    /// `suggestions` lead in their own order; the dictionaries' headwords fill what they leave.
    nonisolated static func answer(
        for term: String, suggestions: [String], in scope: DictionaryScope
    ) -> Answer {
        let own = entry(for: term, in: scope)
        guard let records = DictionaryRecords.resolved else {
            return Answer(candidates: own == nil ? [] : [DictionaryCandidate(word: term)], entry: own)
        }
        let completions =
            DictionaryCandidate.completes(term) ? records.headwords(startingWith: term, in: scope) : []
        let candidates = DictionaryCandidate.list(
            for: term, isDefined: own != nil, suggestions: suggestions + completions,
            headwords: { records.headwords(of: $0, in: scope) })
        return Answer(
            candidates: candidates,
            entry: own ?? candidates.first.flatMap { entry(for: $0.word, in: scope) })
    }

    nonisolated static func hasThesaurus() -> Bool {
        DictionaryRecords.resolved?.hasThesaurus() ?? false
    }

    private nonisolated static func plainText(for term: String) -> String? {
        let range = CFRange(location: 0, length: term.utf16.count)
        guard let text = DCSCopyTextDefinition(nil, term as CFString, range)?.takeRetainedValue()
        else { return nil }
        let trimmed = (text as String).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// Dictionary Services' record calls: what Dictionary.app reads, though no header declares them.
private struct DictionaryRecords: Sendable {
    private typealias ActiveDictionaries = @convention(c) () -> Unmanaged<CFArray>?
    private typealias CopyRecords =
        @convention(c) (
            DCSDictionary, CFString, CFIndex, UnsafeRawPointer?
        ) -> Unmanaged<CFArray>?
    private typealias CopyData = @convention(c) (CFTypeRef, CFIndex) -> Unmanaged<CFString>?
    private typealias GetHeadword = @convention(c) (CFTypeRef) -> Unmanaged<CFString>?
    private typealias GetURL = @convention(c) (DCSDictionary) -> Unmanaged<CFURL>?

    /// `DCSRecordCopyData`'s XHTML version; the plain-text one is what the public API returns.
    private static let xhtml: CFIndex = 0
    /// The search methods `DCSCopyRecordsForSearchString` takes: whole headword, or its start.
    private static let exactMatch: CFIndex = 0
    private static let prefixMatch: CFIndex = 1
    /// Enough to fill the list past the repeats one headword leaves across its records.
    private static let prefixRecordLimit = 80

    private let activeDictionaries: ActiveDictionaries
    private let copyRecords: CopyRecords
    private let copyData: CopyData
    private let headword: GetHeadword
    private let url: GetURL

    /// Looked up at run time: a macOS that drops a symbol loses the layout, not the launch.
    static let resolved: DictionaryRecords? = {
        let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
        guard let active = dlsym(rtldDefault, "DCSGetActiveDictionaries"),
            let records = dlsym(rtldDefault, "DCSCopyRecordsForSearchString"),
            let data = dlsym(rtldDefault, "DCSRecordCopyData"),
            let headword = dlsym(rtldDefault, "DCSRecordGetHeadword"),
            let url = dlsym(rtldDefault, "DCSDictionaryGetURL")
        else { return nil }
        return DictionaryRecords(
            activeDictionaries: unsafeBitCast(active, to: ActiveDictionaries.self),
            copyRecords: unsafeBitCast(records, to: CopyRecords.self),
            copyData: unsafeBitCast(data, to: CopyData.self),
            headword: unsafeBitCast(headword, to: GetHeadword.self),
            url: unsafeBitCast(url, to: GetURL.self))
    }()

    func hasThesaurus() -> Bool {
        dictionaries().contains(where: isThesaurus)
    }

    /// The first enabled dictionary in scope that knows the term, in Dictionary.app's own order.
    func blocks(for term: String, in scope: DictionaryScope) -> [DictionaryEntry.Block]? {
        for dictionary in dictionaries(in: scope) {
            let blocks = records(of: dictionary, for: term).flatMap { record in
                (copyData(record, Self.xhtml)?.takeRetainedValue() as String?)
                    .map(DictionaryMarkup.blocks(fromXHTML:)) ?? []
            }
            if !blocks.isEmpty { return blocks }
        }
        return nil
    }

    /// What the first dictionary that knows the term files it under.
    func headwords(of term: String, in scope: DictionaryScope) -> [String] {
        for dictionary in dictionaries(in: scope) {
            let words = records(of: dictionary, for: term).compactMap(headword(of:))
            if !words.isEmpty { return words }
        }
        return []
    }

    func headwords(startingWith term: String, in scope: DictionaryScope) -> [String] {
        dictionaries(in: scope).flatMap { dictionary in
            records(of: dictionary, for: term, method: Self.prefixMatch)
                .prefix(Self.prefixRecordLimit).compactMap(headword(of:))
        }
    }

    private func records(
        of dictionary: DCSDictionary, for term: String, method: CFIndex = exactMatch
    ) -> [CFTypeRef] {
        copyRecords(dictionary, term as CFString, method, nil)?.takeRetainedValue() as? [CFTypeRef] ?? []
    }

    private func headword(of record: CFTypeRef) -> String? {
        (headword(record)?.takeUnretainedValue() as String?).map(DictionaryCandidate.headword)
    }

    private func dictionaries(in scope: DictionaryScope) -> [DCSDictionary] {
        scope == .thesaurus ? dictionaries().filter(isThesaurus) : dictionaries()
    }

    private func dictionaries() -> [DCSDictionary] {
        activeDictionaries()?.takeUnretainedValue() as? [DCSDictionary] ?? []
    }

    /// No key marks a thesaurus, but every one Apple ships names itself so in `CFBundleName`.
    private func isThesaurus(_ dictionary: DCSDictionary) -> Bool {
        guard let location = url(dictionary)?.takeUnretainedValue() as URL?,
            let name = Bundle(url: location)?.object(forInfoDictionaryKey: "CFBundleName") as? String
        else { return false }
        return name.contains("Thesaurus")
    }
}
