import SwiftUI
import SwiftData

/// The resume card: everything you need to pick a build back up —
/// last commit and branch, your latest parked note, and open TODOs.
struct ProjectDetailView: View {
    @Bindable var project: Project
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Goal.rank) private var goals: [Goal]

    @State private var newTodoText = ""
    @State private var showingPark = false

    var body: some View {
        List {
            resumeCard

            Section("Open TODOs") {
                ForEach(project.openTodos) { todo in
                    Button {
                        todo.isDone = true
                        try? context.save()
                    } label: {
                        Label(todo.text, systemImage: "circle")
                            .foregroundStyle(.primary)
                    }
                }
                HStack {
                    TextField("Add a todo", text: $newTodoText)
                        .onSubmit(addTodo)
                    Button(action: addTodo) {
                        Image(systemName: "plus.circle.fill")
                    }
                    .disabled(newTodoText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            Section("Goal") {
                Picker("Linked goal", selection: goalSelection) {
                    Text("None").tag(UUID?.none)
                    ForEach(goals) { goal in
                        Text("#\(goal.rank)  \(goal.text)").tag(UUID?.some(goal.id))
                    }
                }
                if goals.isEmpty {
                    Text("Add goals in Settings — they drive the ranking.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            if !project.parkNotes.isEmpty {
                Section("Park history") {
                    ForEach(project.parkNotes.sorted { $0.createdAt > $1.createdAt }) { note in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(note.text)
                            HStack(spacing: 4) {
                                if note.wasVoiceCaptured {
                                    Image(systemName: "mic.fill").font(.caption2)
                                }
                                Text(note.createdAt, format: .relative(presentation: .named))
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    project.isArchived = true
                    try? context.save()
                    dismiss()
                } label: {
                    Label("Archive build", systemImage: "archivebox")
                }
            }
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingPark = true
                } label: {
                    Label("Park", systemImage: "parkingsign.circle.fill")
                }
            }
        }
        .sheet(isPresented: $showingPark) {
            ParkSheet(project: project)
        }
    }

    private var resumeCard: some View {
        Section("Where you left off") {
            if let note = project.latestParkNote {
                VStack(alignment: .leading, spacing: 4) {
                    Label(note.text, systemImage: "quote.opening")
                    Text(note.createdAt, format: .relative(presentation: .named))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let commit = project.lastCommitMessage {
                VStack(alignment: .leading, spacing: 4) {
                    Label(commit, systemImage: "arrow.triangle.branch")
                    if let branch = project.lastCommitBranch {
                        Text("on \(branch)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if project.kind == .github, project.openIssueCount > 0 {
                Label("\(project.openIssueCount) open issue\(project.openIssueCount == 1 ? "" : "s") on GitHub", systemImage: "exclamationmark.circle")
            }

            if !project.detail.isEmpty {
                Text(project.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if project.latestParkNote == nil && project.lastCommitMessage == nil {
                Text("No breadcrumbs yet. Tap Park when you step away and future-you will thank you.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var goalSelection: Binding<UUID?> {
        Binding(
            get: { project.goal?.id },
            set: { newValue in
                project.goal = goals.first { $0.id == newValue }
                try? context.save()
            }
        )
    }

    private func addTodo() {
        let text = newTodoText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        let todo = TodoItem(text: text)
        todo.project = project
        context.insert(todo)
        try? context.save()
        newTodoText = ""
    }
}
