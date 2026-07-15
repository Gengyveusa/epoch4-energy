import Foundation
import SwiftData

/// An adaptive daily care action proposed for a check-in. Each item is a small
/// n-of-1 experiment: it targets a signal, and the next check-in judges whether
/// the targeted signal improved.
@Model
final class CarePlanItem {
    var id: UUID
    var text: String
    var targetSignalRaw: String?
    var isDone: Bool
    var createdAt: Date

    var checkIn: CheckIn?

    init(text: String, targetSignal: OralSignal? = nil) {
        self.id = UUID()
        self.text = text
        self.targetSignalRaw = targetSignal?.rawValue
        self.isDone = false
        self.createdAt = .now
    }

    var targetSignal: OralSignal? {
        targetSignalRaw.flatMap(OralSignal.init(rawValue:))
    }
}
