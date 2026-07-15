import SwiftUI
import SwiftData

/// Manual entry for builds that don't live on GitHub — workshop projects,
/// hardware, 3D prints, anything.
struct AddProjectView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query(sort: \Goal.rank) private var goals: [Goal]

    @State private var name = ""
    @State private var detail = ""
    @State private var selectedGoalID: UUID?

    var body: some View {
        NavigationStack {
            Form {
                Section("Build") {
                    TextField("Name", text: $name)
                    TextField("What is it? (optional)", text: $detail, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Goal") {
                    Picker("Linked goal", selection: $selectedGoalID) {
                        Text("None").tag(UUID?.none)
                        ForEach(goals) { goal in
                            Text("#\(goal.rank)  \(goal.text)").tag(UUID?.some(goal.id))
                        }
                    }
                }
            }
            .navigationTitle("New build")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let project = Project(
            name: name.trimmingCharacters(in: .whitespaces),
            detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: .manual
        )
        project.lastActivityAt = .now
        project.goal = goals.first { $0.id == selectedGoalID }
        context.insert(project)
        try? context.save()
        dismiss()
    }
}
