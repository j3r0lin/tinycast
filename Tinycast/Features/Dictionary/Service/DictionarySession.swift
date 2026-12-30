import Foundation

/// The dictionary screen's lookup: one term in flight, answered off the main actor.
@MainActor
@Observable
final class DictionarySession {
    struct Lookup: Equatable {
        let id = UUID()
        let term: String
        let scope: DictionaryScope
        /// Empty when no enabled dictionary knows the term or a word like it.
        let candidates: [DictionaryCandidate]
    }

    /// The last answered lookup; it stays up while the next term resolves, so typing never blanks.
    private(set) var lookup: Lookup?
    /// The selected candidate's page; the last one stays up while the next is read.
    private(set) var entry: DictionaryEntry?
    private(set) var scope = DictionaryScope.dictionary
    private(set) var hasThesaurus = false
    @ObservationIgnored private var term = ""
    @ObservationIgnored private var task: Task<Void, Never>?

    /// Coalesces a burst of keystrokes into the lookup for the word they settle on.
    private static let debounce = Duration.milliseconds(90)

    /// Dictionary.app's list can change between visits, so each one reads it afresh.
    func refreshScopes() {
        hasThesaurus = DictionaryService.hasThesaurus()
        if !hasThesaurus { scope = .dictionary }
    }

    func select(_ scope: DictionaryScope) {
        guard scope != self.scope else { return }
        self.scope = scope
        let query = term
        term = ""
        lookUp { query }
    }

    /// Reads the query again after the pause: SwiftUI drops the last change of a fast burst.
    func lookUp(_ query: @escaping @MainActor () -> String) {
        let typed = Self.term(in: query())
        guard typed != term else { return }
        term = typed
        task?.cancel()
        guard !term.isEmpty else {
            lookup = nil
            entry = nil
            return
        }
        let scope = scope
        task = Task { [weak self] in
            try? await Task.sleep(for: Self.debounce)
            guard !Task.isCancelled, let self else { return }
            term = Self.term(in: query())
            let term = term
            var answer = await Self.answer(term, WordSpeller.completions(of: term), scope)
            guard !Task.isCancelled else { return }
            if answer.candidates.isEmpty {
                answer = await Self.answer(term, WordSpeller.corrections(of: term), scope)
                guard !Task.isCancelled else { return }
            }
            lookup = Lookup(term: term, scope: scope, candidates: answer.candidates)
            entry = answer.entry
        }
    }

    private static func term(in query: String) -> String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func answer(
        _ term: String, _ suggestions: [String], _ scope: DictionaryScope
    ) async -> DictionaryService.Answer {
        await Task.detached(priority: .userInitiated) {
            DictionaryService.answer(for: term, suggestions: suggestions, in: scope)
        }.value
    }

    /// Reads the page of a candidate the selection moved to; the caller cancels when it moves on.
    func show(_ candidate: DictionaryCandidate) async {
        // A list about to be replaced must not swap the page for one of its own.
        guard let lookup, lookup.term == term, entry?.term != candidate.word else { return }
        let page = await Task.detached(priority: .userInitiated) {
            DictionaryService.entry(for: candidate.word, in: lookup.scope)
        }.value
        guard !Task.isCancelled, self.lookup == lookup else { return }
        entry = page
    }

    /// The candidate's own page, read now if ↵ arrives before it is on screen.
    func entry(for candidate: DictionaryCandidate) -> DictionaryEntry? {
        if let entry, entry.term == candidate.word { return entry }
        return DictionaryService.entry(for: candidate.word, in: scope)
    }

    func reset() {
        task?.cancel()
        task = nil
        term = ""
        lookup = nil
        entry = nil
    }
}
