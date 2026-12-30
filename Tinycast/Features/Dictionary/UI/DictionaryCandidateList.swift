import SwiftUI

/// The words the typed text could be, beside the page of the selected one.
struct DictionaryCandidateList: View {
    @Environment(\.metrics) private var metrics
    let candidates: [DictionaryCandidate]
    let selectedID: DictionaryCandidate.ID?
    let scroll: ScrollIntent
    let onSelect: (DictionaryCandidate) -> Void
    let onActivate: () -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(candidates) { candidate in
                        DictionaryCandidateRow(word: candidate.word, selected: candidate.id == selectedID)
                            .selectionFrame(candidate.id == selectedID)
                            .contentShape(Rectangle())
                            .onRowClick(
                                select: { onSelect(candidate) },
                                activate: {
                                    onSelect(candidate)
                                    onActivate()
                                })
                    }
                }
                .padding(.horizontal, metrics.spacing.md)
                .padding(.vertical, metrics.spacing.md)
                .hideNativeScrollers()
                .scrollOriginAnchor()
            }
            .edgeDissolve()
            .thinScrollbar()
            .scrollFollowsSelection(
                scroll, row: selectedID, atOrigin: selectedID == candidates.first?.id, proxy: proxy)
        }
    }
}

private struct DictionaryCandidateRow: View {
    @Environment(\.metrics) private var metrics
    let word: String
    let selected: Bool
    @State private var hovered = false

    private var fill: Color {
        if selected { return Theme.Colors.selection }
        return hovered ? Theme.Colors.rowHover : .clear
    }

    var body: some View {
        Text(word)
            .font(metrics.typography.menuRow)
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, metrics.spacing.md)
            .padding(.vertical, metrics.spacing.md)
            .background(
                RoundedRectangle(cornerRadius: metrics.radius.row, style: .continuous).fill(fill)
            )
            .armedHover($hovered)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
