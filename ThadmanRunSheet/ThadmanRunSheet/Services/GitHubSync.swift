import Foundation
import SwiftData

/// Pulls your GitHub repos into the run sheet: upserts a Project per repo
/// (keyed by full name) and refreshes the "where you left off" facts —
/// latest commit message, branch, activity date, and open issue count.
@MainActor
enum GitHubSync {
    struct Result {
        var added: Int
        var updated: Int
    }

    static func sync(token: String, context: ModelContext) async throws -> Result {
        let service = GitHubService(token: token)
        let repos = try await service.fetchRepos()

        let existing = try context.fetch(FetchDescriptor<Project>())
        var byFullName: [String: Project] = [:]
        for project in existing {
            if let fullName = project.githubFullName {
                byFullName[fullName] = project
            }
        }

        var result = Result(added: 0, updated: 0)

        for repo in repos where !repo.archived && !repo.fork {
            let project: Project
            if let found = byFullName[repo.fullName] {
                project = found
                result.updated += 1
            } else {
                project = Project(
                    name: repo.name,
                    detail: repo.description ?? "",
                    kind: .github,
                    githubFullName: repo.fullName
                )
                context.insert(project)
                result.added += 1
            }

            project.name = repo.name
            if let description = repo.description, !description.isEmpty {
                project.detail = description
            }
            project.openIssueCount = repo.openIssuesCount
            if let pushed = repo.pushedAt {
                project.lastActivityAt = pushed
            }

            if let commit = try? await service.fetchLatestCommit(fullName: repo.fullName, branch: repo.defaultBranch) {
                project.lastCommitMessage = commit.message.components(separatedBy: "\n").first
                project.lastCommitBranch = repo.defaultBranch
                if let date = commit.date {
                    project.lastActivityAt = date
                }
            }
        }

        try context.save()
        return result
    }
}
