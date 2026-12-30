import AppKit

/// The system spell checker, which orders a partial word's endings by how common they are.
@MainActor
enum WordSpeller {
    /// Fixed: the checker's own language follows the system, and Chinese has no completions.
    private static let language = "en"

    static func completions(of term: String) -> [String] {
        guard DictionaryCandidate.spells(term) else { return [] }
        return NSSpellChecker.shared.completions(
            forPartialWordRange: NSRange(location: 0, length: term.utf16.count), in: term,
            language: language, inSpellDocumentWithTag: 0) ?? []
    }

    static func corrections(of term: String) -> [String] {
        guard DictionaryCandidate.spells(term) else { return [] }
        return NSSpellChecker.shared.guesses(
            forWordRange: NSRange(location: 0, length: term.utf16.count), in: term,
            language: language, inSpellDocumentWithTag: 0) ?? []
    }
}
