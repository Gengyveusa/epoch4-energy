import Foundation
import SwiftData

/// One tri-sensory check-in: what the mouth looked like, smelled like, and
/// felt like at a moment in time, plus the AI's narrative reading of it.
@Model
final class CheckIn {
    var id: UUID
    var createdAt: Date

    /// Tri-sensory self-scores, 0...1.
    var lookScore: Double
    var smellScore: Double
    var feelScore: Double

    /// Raw signal readings captured this session (JSON-encoded [SignalReading]).
    var readingsData: Data

    /// Guided photo file names stored in the app's on-device documents dir.
    var photoFileNames: [String]

    /// Optional wearable snapshot at check-in time.
    var restingHeartRate: Double?
    var hrv: Double?
    var sleepHours: Double?

    /// AI (or offline) narrative report.
    var narrative: String?
    var narrativeIsAI: Bool

    /// System assessment snapshot (JSON-encoded [StoredSystemScore]).
    var systemScoresData: Data

    @Relationship(deleteRule: .cascade, inverse: \CarePlanItem.checkIn)
    var carePlan: [CarePlanItem] = []

    init(
        lookScore: Double,
        smellScore: Double,
        feelScore: Double,
        readings: [SignalReading],
        photoFileNames: [String] = []
    ) {
        self.id = UUID()
        self.createdAt = .now
        self.lookScore = lookScore
        self.smellScore = smellScore
        self.feelScore = feelScore
        self.readingsData = (try? JSONEncoder().encode(readings)) ?? Data()
        self.photoFileNames = photoFileNames
        self.narrativeIsAI = false
        self.systemScoresData = Data()
    }

    var readings: [SignalReading] {
        (try? JSONDecoder().decode([SignalReading].self, from: readingsData)) ?? []
    }

    var systemScores: [StoredSystemScore] {
        get { (try? JSONDecoder().decode([StoredSystemScore].self, from: systemScoresData)) ?? [] }
        set { systemScoresData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    /// Composite 0...1 "oral vitals" index, higher = more attention signals.
    var vitalsIndex: Double {
        (lookScore + smellScore + feelScore) / 3.0
    }
}

/// A lightweight, storable snapshot of a SystemAssessment.
struct StoredSystemScore: Codable, Identifiable, Sendable {
    var systemRaw: String
    var score: Double
    var topRationale: String?
    var id: String { systemRaw }

    var system: BodySystem? { BodySystem(rawValue: systemRaw) }
}
