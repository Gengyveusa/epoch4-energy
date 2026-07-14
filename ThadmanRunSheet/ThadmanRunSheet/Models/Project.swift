import Foundation
import SwiftData

enum ProjectKind: String, Codable, CaseIterable {
    case manual
    case github
}

@Model
final class Project {
    var id: UUID
    var name: String
    var detail: String
    var kindRaw: String
    var githubFullName: String?
    var lastCommitMessage: String?
    var lastCommitBranch: String?
    var lastActivityAt: Date?
    var openIssueCount: Int
    var isArchived: Bool
    var createdAt: Date

    /// Set by the LLM re-rank; nil means "use the on-device heuristic order".
    var aiRank: Int?
    var aiReason: String?

    var goal: Goal?

    @Relationship(deleteRule: .cascade, inverse: \ParkNote.project)
    var parkNotes: [ParkNote] = []

    @Relationship(deleteRule: .cascade, inverse: \TodoItem.project)
    var todos: [TodoItem] = []

    var kind: ProjectKind {
        get { ProjectKind(rawValue: kindRaw) ?? .manual }
        set { kindRaw = newValue.rawValue }
    }

    var latestParkNote: ParkNote? {
        parkNotes.max(by: { $0.createdAt < $1.createdAt })
    }

    var openTodos: [TodoItem] {
        todos.filter { !$0.isDone }.sorted { $0.createdAt < $1.createdAt }
    }

    init(name: String, detail: String = "", kind: ProjectKind = .manual, githubFullName: String? = nil) {
        self.id = UUID()
        self.name = name
        self.detail = detail
        self.kindRaw = kind.rawValue
        self.githubFullName = githubFullName
        self.openIssueCount = 0
        self.isArchived = false
        self.createdAt = .now
    }
}

extension Project {
    var snapshot: ProjectSnapshot {
        ProjectSnapshot(
            id: id,
            name: name,
            detail: detail,
            goalText: goal?.text,
            goalRank: goal?.rank,
            lastActivityAt: lastActivityAt,
            openTodoCount: openTodos.count,
            latestParkNote: latestParkNote?.text
        )
    }
}
