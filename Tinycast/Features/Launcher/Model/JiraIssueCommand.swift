import Foundation

extension CommandCatalog {
    /// Set per machine with `defaults write`; unset, no query is an issue key.
    static let jiraBaseURLKey = "jiraBaseURL"

    /// The row a typed issue key earns, an Open in Browser row whose URL is the issue's page.
    static func openJiraIssue(for query: String, baseURL: String?) -> AppEntry? {
        guard let baseURL, case .web(let base)? = QuicklinkDestination.detect(baseURL) else { return nil }
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard key.wholeMatch(of: /[A-Z][A-Z0-9_]+-[1-9][0-9]*/) != nil else { return nil }
        let command = CommandID.openInBrowser
        return AppEntry(
            id: command.rawValue, name: String(localized: "Open \(key) in Jira"),
            url: base.appending(path: "browse/\(key)"), bundleID: nil,
            kind: command.entryKind, settingsOwner: command.owner)
    }
}
