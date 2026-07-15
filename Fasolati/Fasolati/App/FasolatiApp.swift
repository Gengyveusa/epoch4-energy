import SwiftUI
import SwiftData

@main
struct FasolatiApp: App {
    var body: some Scene {
        WindowGroup {
            TimelineView()
        }
        .modelContainer(for: [CheckIn.self, CarePlanItem.self])
    }
}
