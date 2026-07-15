import SwiftUI
import SwiftData

@main
struct ThadmanRunSheetApp: App {
    var body: some Scene {
        WindowGroup {
            RankedListView()
        }
        .modelContainer(for: [Project.self, Goal.self, ParkNote.self, TodoItem.self])
    }
}
