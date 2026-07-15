import Foundation

/// A plain-data view of a project. The engine works only on these so the
/// ranking logic stays platform-independent and unit-testable off-device.
struct ProjectSnapshot: Identifiable, Codable, Sendable {
    var id: UUID
    var name: String
    var detail: String
    var goalText: String?
    var goalRank: Int?
    var lastActivityAt: Date?
    var openTodoCount: Int
    var latestParkNote: String?
}

struct RankedProject: Identifiable, Sendable {
    var id: UUID
    var score: Double
    var reason: String
}

/// Goal-driven heuristic ranking. Always available, fully offline.
///
/// Scoring model:
/// - Stated goals dominate: a project linked to goal #1 scores 100, #2 scores 80,
///   and so on (floor of 10). Unlinked projects score 0 from goals.
/// - Staleness is a tiebreaker only: up to 9.9 points (0.5/day), so it can
///   reorder projects within the same goal tier but never jump a tier.
/// - A parked note adds 2 points: it is the easiest project to resume.
enum PriorityEngine {
    static func rank(_ projects: [ProjectSnapshot], now: Date = Date()) -> [RankedProject] {
        projects
            .map { score($0, now: now) }
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    static func score(_ project: ProjectSnapshot, now: Date) -> RankedProject {
        var total = 0.0
        var reasons: [String] = []

        if let rank = project.goalRank {
            total += max(10.0, 100.0 - Double(rank - 1) * 20.0)
            if let text = project.goalText, !text.isEmpty {
                reasons.append("supports goal #\(rank): \(text)")
            } else {
                reasons.append("supports goal #\(rank)")
            }
        } else {
            reasons.append("no goal linked")
        }

        if let last = project.lastActivityAt {
            let days = max(0.0, now.timeIntervalSince(last) / 86_400.0)
            total += min(9.9, days * 0.5)
            if days >= 7 {
                reasons.append("untouched for \(Int(days)) days")
            }
        }

        if let note = project.latestParkNote, !note.isEmpty {
            total += 2.0
            reasons.append("has a parked note to resume from")
        }

        if project.openTodoCount > 0 {
            reasons.append("\(project.openTodoCount) open todo\(project.openTodoCount == 1 ? "" : "s")")
        }

        return RankedProject(id: project.id, score: total, reason: reasons.joined(separator: " · "))
    }
}
