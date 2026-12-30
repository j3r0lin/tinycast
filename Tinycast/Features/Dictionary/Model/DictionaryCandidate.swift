import Foundation

/// One word the dictionary screen lists beside its definition.
struct DictionaryCandidate: Equatable, Identifiable, Sendable {
    let word: String

    var id: String { word }
}

extension DictionaryCandidate {
    static let limit = 20

    /// One Latin letter starts tens of thousands of headwords, and says nothing about the word.
    static func completes(_ term: String) -> Bool {
        term.count > 1 || term.unicodeScalars.contains { !$0.isASCII }
    }

    /// The spell checker reads one word at a time and knows no Chinese.
    static func spells(_ term: String) -> Bool {
        term.count > 1 && term.allSatisfy { $0.isLetter && $0.isASCII || $0 == "'" || $0 == "-" }
    }

    /// The typed word first when it is one, then each suggestion a dictionary can define.
    static func list(
        for term: String, isDefined: Bool, suggestions: [String], headwords: (String) -> [String]
    ) -> [DictionaryCandidate] {
        var seen: Set<String> = isDefined ? [key(term)] : []
        var words = isDefined ? [term] : []
        for suggestion in suggestions {
            guard words.count < limit else { break }
            guard !suggestion.hasSuffix("'s"), !suggestion.hasSuffix("’s"),
                seen.insert(key(suggestion)).inserted
            else { continue }
            let headwords = headwords(suggestion)
            guard !headwords.isEmpty else { continue }
            let word = listed(suggestion, headwords: headwords, term: term)
            guard key(word) == key(suggestion) || seen.insert(key(word)).inserted else { continue }
            words.append(word)
        }
        return words.map(DictionaryCandidate.init)
    }

    /// `mitigated` and `mitigating` open one page, so the list carries `mitigate` once.
    private static func listed(_ suggestion: String, headwords: [String], term: String) -> String {
        guard !headwords.contains(where: { key($0) == key(suggestion) }) else { return suggestion }
        return headwords.first { key($0).hasPrefix(key(term)) } ?? suggestion
    }

    private static func key(_ word: String) -> String {
        word.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// The Oxford Chinese headword carries its pinyin after two spaces: `中堂  zhōngtáng`.
    static func headword(_ raw: String) -> String {
        let word = raw.range(of: "  ").map { raw[..<$0.lowerBound] } ?? raw[...]
        return word.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
