import Foundation

struct LLMRanking: Decodable {
    let id: UUID
    let reason: String
}

enum LLMError: LocalizedError {
    case badResponse(status: Int, body: String)
    case emptyResponse
    case unparseable

    var errorDescription: String? {
        switch self {
        case .badResponse(let status, let body):
            return "AI service returned HTTP \(status): \(body.prefix(200))"
        case .emptyResponse:
            return "AI service returned an empty response."
        case .unparseable:
            return "Could not parse the AI ranking."
        }
    }
}

/// Re-ranks projects with an OpenAI-compatible chat-completions API.
/// Used only when a key is configured and the network call succeeds;
/// otherwise the app falls back to PriorityEngine's offline ranking.
struct LLMReRanker {
    var apiKey: String
    var model: String
    var endpoint: URL = URL(string: "https://api.openai.com/v1/chat/completions")!

    func rerank(projects: [ProjectSnapshot], goals: [String]) async throws -> [LLMRanking] {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let projectsJSON = String(data: try encoder.encode(projects), encoding: .utf8) ?? "[]"

        let goalsList = goals.isEmpty
            ? "(no goals stated yet — prioritize by staleness and ease of resuming)"
            : goals.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")

        let systemPrompt = """
        You are a prioritization assistant for a builder who juggles many projects and \
        gets sidetracked. Rank the projects from what they should work on FIRST to last. \
        The user's stated goals are the dominant signal; staleness and having a parked \
        "where I left off" note are secondary. Respond ONLY with a JSON array, no prose, \
        no markdown fences. Each element: {"id": "<uuid exactly as given>", "reason": \
        "<one short sentence: why now, and where they left off if known>"}. \
        Include every project exactly once.
        """

        let userPrompt = """
        My stated goals, most important first:
        \(goalsList)

        My projects as JSON:
        \(projectsJSON)
        """

        let payload: [String: Any] = [
            "model": model,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt],
            ],
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw LLMError.badResponse(status: http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
        }

        struct ChatResponse: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String }
                let message: Message
            }
            let choices: [Choice]
        }

        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content else {
            throw LLMError.emptyResponse
        }

        guard let rankings = Self.parseRankings(from: content) else {
            throw LLMError.unparseable
        }
        return rankings
    }

    /// Extracts a JSON array from the model output, tolerating markdown fences
    /// or stray prose around the array.
    static func parseRankings(from content: String) -> [LLMRanking]? {
        guard let start = content.firstIndex(of: "["),
              let end = content.lastIndex(of: "]"),
              start < end else { return nil }
        let jsonSlice = String(content[start...end])
        guard let data = jsonSlice.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode([LLMRanking].self, from: data)
    }
}
