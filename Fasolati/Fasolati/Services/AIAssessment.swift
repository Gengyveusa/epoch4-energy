import Foundation

/// Produces the "here's your story" narrative report. Hybrid by design:
/// the ScienceEngine always yields grounded system scores and an offline
/// narrative; when an API key is present and reachable, an LLM writes a
/// richer, more personal narrative on top of the same grounded facts.
struct AIAssessment {
    var engine: ScienceEngine = .default

    struct Result: Sendable {
        var systems: [SystemAssessment]
        var narrative: String
        var isAI: Bool
        var carePlan: [CarePlanSuggestion]
    }

    struct CarePlanSuggestion: Sendable {
        var text: String
        var targetSignal: OralSignal?
    }

    struct Inputs: Sendable {
        var readings: [SignalReading]
        var lookScore: Double
        var smellScore: Double
        var feelScore: Double
        var priorVitalsIndex: Double?
        var restingHeartRate: Double?
        var hrv: Double?
        var sleepHours: Double?
    }

    /// Always-available offline assessment.
    func offline(_ inputs: Inputs) -> Result {
        let systems = engine.assess(inputs.readings)
        return Result(
            systems: systems,
            narrative: Self.offlineNarrative(inputs: inputs, systems: systems),
            isAI: false,
            carePlan: Self.carePlan(for: inputs.readings, systems: systems)
        )
    }

    /// Attempts an AI narrative; falls back to offline on any failure.
    func assess(_ inputs: Inputs, apiKey: String?, model: String) async -> Result {
        let base = offline(inputs)
        guard let apiKey, !apiKey.isEmpty else { return base }
        do {
            let narrative = try await Self.aiNarrative(inputs: inputs, systems: base.systems, apiKey: apiKey, model: model)
            return Result(systems: base.systems, narrative: narrative, isAI: true, carePlan: base.carePlan)
        } catch {
            return base
        }
    }

    // MARK: - Offline narrative

    static func offlineNarrative(inputs: Inputs, systems: [SystemAssessment]) -> String {
        var lines: [String] = []

        if let prior = inputs.priorVitalsIndex {
            let now = (inputs.lookScore + inputs.smellScore + inputs.feelScore) / 3
            let delta = now - prior
            if abs(delta) < 0.05 {
                lines.append("Your oral vitals are holding steady since your last check-in.")
            } else if delta < 0 {
                lines.append("Good news — your oral vitals eased since last time, a sign things are settling.")
            } else {
                lines.append("Your oral vitals ticked up since last time, so this is a good moment to pay attention.")
            }
        } else {
            lines.append("This is your first chapter. Here's what your mouth is saying today.")
        }

        if let top = systems.first, top.score >= 0.25, let why = top.rationales.first {
            lines.append("The signal drawing the most attention points toward your \(top.system.label.lowercased()) system. \(why)")
        } else {
            lines.append("Nothing is standing out strongly today — a calm reading across the board.")
        }

        if let hrv = inputs.hrv {
            lines.append("Your recent HRV of \(Int(hrv)) ms is logged alongside this reading, so Fasolati can start connecting how your recovery and your mouth move together.")
        }

        lines.append("This is educational, not a diagnosis. If something here concerns you, share it with your dentist or doctor.")
        return lines.joined(separator: "\n\n")
    }

    // MARK: - Care plan

    static func carePlan(for readings: [SignalReading], systems: [SystemAssessment]) -> [CarePlanSuggestion] {
        var plan: [CarePlanSuggestion] = []
        let present = Dictionary(readings.map { ($0.signal, $0.severity) }, uniquingKeysWith: max)

        if (present[.gumBleeding] ?? 0) >= 0.34 || (present[.gumRedness] ?? 0) >= 0.34 {
            plan.append(.init(text: "Floss gently along the gumline morning and night; note if bleeding lessens by next check-in.", targetSignal: .gumBleeding))
        }
        if (present[.plaqueBiofilm] ?? 0) >= 0.34 || (present[.tongueCoating] ?? 0) >= 0.34 {
            plan.append(.init(text: "Add tongue scraping to your routine and brush for a full two minutes.", targetSignal: .tongueCoating))
        }
        if (present[.halitosisVSC] ?? 0) >= 0.34 {
            plan.append(.init(text: "Hydrate through the day and try an alcohol-free antibacterial rinse; re-check breath in a few days.", targetSignal: .halitosisVSC))
        }
        if (present[.dryMouth] ?? 0) >= 0.34 {
            plan.append(.init(text: "Increase water intake and limit caffeine; a dry mouth over time is worth mentioning to a professional.", targetSignal: .dryMouth))
        }
        if plan.isEmpty {
            plan.append(.init(text: "Keep your routine steady: brush twice, floss once, and check in again next week.", targetSignal: nil))
        }
        return plan
    }

    // MARK: - AI narrative

    struct LLMFailure: Error {}

    static func aiNarrative(inputs: Inputs, systems: [SystemAssessment], apiKey: String, model: String) async throws -> String {
        let systemsSummary = systems.prefix(5).map {
            "\($0.system.label): score \(String(format: "%.2f", $0.score)) (\($0.band.rawValue)). " + ($0.rationales.first ?? "")
        }.joined(separator: "\n")

        let systemPrompt = """
        You are a careful, warm wellness guide for Fasolati, an app that reads the mouth as a \
        window to whole-body health. Write a short, second-person narrative "chapter" (3 short \
        paragraphs max) describing what today's oral check-in suggests. Ground every claim in the \
        provided system scores and rationales — do NOT invent associations. Be encouraging and \
        specific. You are NOT diagnosing; use hedged language ("may", "can be associated with") and \
        end by suggesting the user discuss anything concerning with their dentist or doctor. No lists, \
        no markdown headers — flowing prose only.
        """

        let userPrompt = """
        Tri-sensory scores (0-1, higher = more attention): look \(fmt(inputs.lookScore)), smell \(fmt(inputs.smellScore)), feel \(fmt(inputs.feelScore)).
        Prior vitals index: \(inputs.priorVitalsIndex.map(fmt) ?? "none (first check-in)").
        Wearables: HR \(inputs.restingHeartRate.map { "\(Int($0)) bpm" } ?? "n/a"), HRV \(inputs.hrv.map { "\(Int($0)) ms" } ?? "n/a"), sleep \(inputs.sleepHours.map { "\(fmt($0)) h" } ?? "n/a").

        Grounded system assessment:
        \(systemsSummary)
        """

        let payload: [String: Any] = [
            "model": model,
            "temperature": 0.5,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt],
            ],
        ]

        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw LLMFailure()
        }

        struct ChatResponse: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String }
                let message: Message
            }
            let choices: [Choice]
        }
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content, !content.isEmpty else {
            throw LLMFailure()
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func fmt(_ value: Double) -> String { String(format: "%.2f", value) }
}
