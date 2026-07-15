import Foundation
import SwiftData

@Model
final class Goal {
    var id: UUID
    var text: String
    /// 1 = top goal. Drives the heuristic ranking.
    var rank: Int
    var createdAt: Date

    @Relationship(inverse: \Project.goal)
    var projects: [Project] = []

    init(text: String, rank: Int) {
        self.id = UUID()
        self.text = text
        self.rank = rank
        self.createdAt = .now
    }
}
