import Foundation

struct GitHubRepo: Decodable, Identifiable, Sendable {
    let id: Int
    let fullName: String
    let name: String
    let description: String?
    let pushedAt: Date?
    let openIssuesCount: Int
    let defaultBranch: String
    let fork: Bool
    let archived: Bool
}

struct GitHubCommitInfo: Sendable {
    let message: String
    let date: Date?
}

enum GitHubError: LocalizedError {
    case badResponse(status: Int, body: String)

    var errorDescription: String? {
        switch self {
        case .badResponse(let status, let body):
            if status == 401 { return "GitHub rejected the token (401). Check it in Settings." }
            return "GitHub returned HTTP \(status): \(body.prefix(200))"
        }
    }
}

struct GitHubService {
    var token: String

    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private func request(path: String) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://api.github.com\(path)")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.timeoutInterval = 30
        return request
    }

    private func fetch(path: String) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request(path: path))
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw GitHubError.badResponse(status: http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
        }
        return data
    }

    /// Repos you own, most recently pushed first.
    func fetchRepos() async throws -> [GitHubRepo] {
        let data = try await fetch(path: "/user/repos?sort=pushed&direction=desc&per_page=50&affiliation=owner")
        return try decoder.decode([GitHubRepo].self, from: data)
    }

    /// Latest commit on the given branch, if any.
    func fetchLatestCommit(fullName: String, branch: String) async throws -> GitHubCommitInfo? {
        struct CommitEnvelope: Decodable {
            struct Commit: Decodable {
                struct Person: Decodable { let date: Date? }
                let message: String
                let committer: Person?
            }
            let commit: Commit
        }

        let escapedBranch = branch.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? branch
        let data = try await fetch(path: "/repos/\(fullName)/commits?sha=\(escapedBranch)&per_page=1")
        let envelopes = try decoder.decode([CommitEnvelope].self, from: data)
        guard let latest = envelopes.first else { return nil }
        return GitHubCommitInfo(message: latest.commit.message, date: latest.commit.committer?.date)
    }
}
