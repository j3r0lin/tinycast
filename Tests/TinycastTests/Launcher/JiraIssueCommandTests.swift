import Foundation
import Testing

@testable import Tinycast

@MainActor
struct JiraIssueCommandTests {
    private static let baseURL = "https://jira.example.com"

    @Test(arguments: ["NP-1832", "np-1832", "  NP-1832 "])
    func anIssueKeyOpensItsPage(_ query: String) throws {
        let entry = try #require(CommandCatalog.openJiraIssue(for: query, baseURL: Self.baseURL))
        #expect(entry.url.absoluteString == "https://jira.example.com/browse/NP-1832")
        #expect(entry.name.contains("NP-1832"))
    }

    @Test(arguments: ["https://example.com/jira", "https://example.com/jira/"])
    func aBaseURLKeepsItsPath(_ baseURL: String) throws {
        let entry = try #require(CommandCatalog.openJiraIssue(for: "WEB2_X-7", baseURL: baseURL))
        #expect(entry.url.absoluteString == "https://example.com/jira/browse/WEB2_X-7")
    }

    @Test(arguments: [
        "", "NP", "NP-", "NP-0", "NP-1832a", "NP 1832", "N-1", "1NP-2", "fix NP-1832", "NP-1832 fix",
        "NP-1-2", "10-4"
    ])
    func anythingElseIsNotAnIssue(_ query: String) {
        #expect(CommandCatalog.openJiraIssue(for: query, baseURL: Self.baseURL) == nil)
    }

    @Test(arguments: [nil, "", "not a url", "file:///tmp"])
    func withoutAWebAddressNoIssueIsOffered(_ baseURL: String?) {
        #expect(CommandCatalog.openJiraIssue(for: "NP-1832", baseURL: baseURL) == nil)
    }
}
