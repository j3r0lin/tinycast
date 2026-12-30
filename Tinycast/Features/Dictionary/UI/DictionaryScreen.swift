import SwiftUI

/// The search field is the term; its candidates sit beside the selected one's page.
struct DictionaryScreen: PaletteScreen {
    let session: DictionarySession
    let core: AppCore
    let vm: PaletteState

    private var term: String { vm.query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var rows: [DictionaryCandidate] { session.lookup?.candidates ?? [] }

    var primaryActionTitle: String { String(localized: "Copy Definition") }

    private func candidate(at selection: Int) -> DictionaryCandidate? {
        let rows = rows
        return rows.indices.contains(selection) ? rows[selection] : nil
    }

    private func entry(at selection: Int) -> DictionaryEntry? {
        candidate(at: selection).flatMap(session.entry(for:))
    }

    func actions(at selection: Int) -> PopoverMenuContent? {
        guard let candidate = candidate(at: selection) else { return nil }
        return PopoverMenuContent(
            header: candidate.word,
            items: [
                PopoverMenuItem(
                    title: String(localized: "Copy Definition"), systemImage: "doc.on.doc", shortcut: "↵"
                ) {
                    if let entry = session.entry(for: candidate) { core.dictionaryCoordinator.copy(entry) }
                },
                PopoverMenuItem(
                    title: String(localized: "Open in Dictionary"), systemImage: "book", shortcut: "⌘↵"
                ) {
                    guard let entry = session.entry(for: candidate) else { return }
                    core.dictionaryCoordinator.openInDictionary(entry)
                }
            ])
    }

    func activate(at selection: Int) {
        guard let entry = entry(at: selection) else { return }
        core.dictionaryCoordinator.copy(entry)
    }

    func secondary(at selection: Int) -> Bool {
        guard let entry = entry(at: selection) else { return false }
        core.dictionaryCoordinator.openInDictionary(entry)
        return true
    }

    /// ⇥ completes the typed text; with nothing left to complete it stays rather than leaving.
    func tab(at selection: Int, backwards: Bool) -> Bool {
        guard !backwards, let word = candidate(at: selection)?.word else { return false }
        if word != term { vm.rewriteQuery(word) }
        return true
    }

    func body(selection: Int, scroll: ScrollIntent) -> AnyView {
        if term.isEmpty { return AnyView(EmptyResults(text: String(localized: "Type a word to define"))) }
        if let candidate = candidate(at: selection) {
            return AnyView(content(candidate, scroll: scroll))
        }
        if let lookup = session.lookup, lookup.term == term, lookup.scope == session.scope {
            return AnyView(EmptyResults(text: String(localized: "No definition found")))
        }
        return AnyView(Color.clear)
    }

    private func content(_ selected: DictionaryCandidate, scroll: ScrollIntent) -> some View {
        HStack(spacing: 0) {
            DictionaryCandidateList(
                candidates: rows, selectedID: selected.id, scroll: scroll,
                onSelect: { vm.selection = rows.firstIndex(of: $0) ?? 0 },
                onActivate: { activate(at: vm.selection) }
            )
            .frame(width: core.settings.interfaceSize.metrics.size.dictionaryListWidth)
            Rectangle()
                .fill(Theme.Colors.separator)
                .frame(width: 1)
            Group {
                if let entry = session.entry { DictionaryEntryView(entry: entry) } else { Color.clear }
            }
            .frame(maxWidth: .infinity)
        }
        .task(id: Page(lookup: session.lookup?.id, candidate: selected)) { await session.show(selected) }
    }

    /// Keyed by the lookup too: a new list may hold the same word at the selection.
    private struct Page: Equatable {
        let lookup: UUID?
        let candidate: DictionaryCandidate
    }
}
