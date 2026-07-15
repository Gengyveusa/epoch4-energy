import Foundation
import SwiftData

@Model
final class TodoItem {
    var id: UUID
    var text: String
    var isDone: Bool
    var createdAt: Date

    var project: Project?

    init(text: String) {
        self.id = UUID()
        self.text = text
        self.isDone = false
        self.createdAt = .now
    }
}
