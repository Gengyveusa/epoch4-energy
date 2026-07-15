import Foundation
import SwiftData

@Model
final class ParkNote {
    var id: UUID
    var text: String
    var createdAt: Date
    var wasVoiceCaptured: Bool

    var project: Project?

    init(text: String, wasVoiceCaptured: Bool = false) {
        self.id = UUID()
        self.text = text
        self.createdAt = .now
        self.wasVoiceCaptured = wasVoiceCaptured
    }
}
