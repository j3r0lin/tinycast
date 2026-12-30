import Testing

@testable import Tinycast

struct DictionaryCandidateTests {
    /// What the dictionaries file each word under; a word missing here is in none of them.
    private static let headwords = [
        "take": ["take"], "takes": ["take"], "takeaway": ["takeaway"], "mitigation": ["mitigation"],
        "mitigating": ["mitigate"], "mitigated": ["mitigate"], "mitigate": ["mitigate"],
        "better": ["good"], "receive": ["receive"], "中堂": ["中堂"]
    ]

    private static func words(
        _ term: String, isDefined: Bool = false, _ suggestions: [String]
    ) -> [String] {
        DictionaryCandidate.list(
            for: term, isDefined: isDefined, suggestions: suggestions,
            headwords: { headwords[$0] ?? [] }
        ).map(\.word)
    }

    @Test func aTypedWordLeadsItsCompletions() {
        #expect(Self.words("take", isDefined: true, ["takeaway", "take"]) == ["take", "takeaway"])
    }

    @Test func aTermNoDictionaryKnowsIsNotListed() {
        #expect(Self.words("recieve", ["receive"]) == ["receive"])
    }

    @Test func aKnownSpellingOfAnUnknownTermIsListed() {
        #expect(Self.words("Receive", ["receive"]) == ["receive"])
    }

    @Test func aSuggestionWithNoPageIsLeftOut() {
        #expect(Self.words("tak", ["takoyaki", "take"]) == ["take"])
    }

    @Test func inflectionsOfOneWordAreListedOnce() {
        #expect(
            Self.words("mitig", ["mitigation", "mitigating", "mitigated", "mitigate"]) == [
                "mitigation", "mitigate"
            ])
    }

    @Test func inflectionsOfTheTypedWordAreNotListedAgain() {
        #expect(Self.words("take", isDefined: true, ["takes", "takeaway"]) == ["take", "takeaway"])
    }

    @Test func aWordFiledUnderAnotherStemKeepsWhatWasSuggested() {
        #expect(Self.words("bett", ["better"]) == ["better"])
    }

    @Test func theListStopsAtItsLimit() {
        let many = (0..<50).map { "word\($0)" }
        let listed = DictionaryCandidate.list(
            for: "word", isDefined: true, suggestions: many, headwords: { [$0] })
        #expect(listed.count == DictionaryCandidate.limit)
    }

    @Test(arguments: [("中堂  zhōngtáng", "中堂"), ("take off", "take off"), ("serendipity", "serendipity")])
    func aHeadwordLosesOnlyItsPinyin(_ raw: String, _ expected: String) {
        #expect(DictionaryCandidate.headword(raw) == expected)
    }

    @Test(arguments: [("s", false), ("se", true), ("中", true)])
    func oneLatinLetterCompletesNothing(_ term: String, _ expected: Bool) {
        #expect(DictionaryCandidate.completes(term) == expected)
    }
}
