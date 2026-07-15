import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query(sort: \Goal.rank) private var goals: [Goal]

    @State private var githubToken = ""
    @State private var llmKey = ""
    @AppStorage("llmModel") private var llmModel = "gpt-4o-mini"

    @State private var newGoalText = ""
    @State private var isSyncing = false
    @State private var syncMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                goalsSection
                githubSection
                aiSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        saveSecrets()
                        dismiss()
                    }
                }
            }
            .onAppear {
                githubToken = KeychainStore.get(KeychainStore.githubTokenKey) ?? ""
                llmKey = KeychainStore.get(KeychainStore.llmAPIKeyKey) ?? ""
            }
        }
    }

    private var goalsSection: some View {
        Section {
            ForEach(goals) { goal in
                Label("#\(goal.rank)  \(goal.text)", systemImage: "target")
            }
            .onDelete(perform: deleteGoals)
            .onMove(perform: moveGoals)

            HStack {
                TextField("e.g. Ship the App Store build first", text: $newGoalText)
                    .onSubmit(addGoal)
                Button(action: addGoal) {
                    Image(systemName: "plus.circle.fill")
                }
                .disabled(newGoalText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        } header: {
            Text("Goals (most important first)")
        } footer: {
            Text("Goals are the main priority signal. Link builds to goals from a build's detail screen. Drag to reorder.")
        }
    }

    private var githubSection: some View {
        Section {
            SecureField("Personal access token", text: $githubToken)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            Button {
                Task { await syncNow() }
            } label: {
                if isSyncing {
                    HStack {
                        ProgressView()
                        Text("Syncing…")
                    }
                } else {
                    Label("Sync GitHub now", systemImage: "arrow.triangle.2.circlepath")
                }
            }
            .disabled(isSyncing || githubToken.trimmingCharacters(in: .whitespaces).isEmpty)

            if let syncMessage {
                Text(syncMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("GitHub")
        } footer: {
            Text("Create a fine-grained token at github.com → Settings → Developer settings, with read-only access to Contents and Metadata on your repos. Stored in the iOS Keychain, never leaves the device except to call GitHub.")
        }
    }

    private var aiSection: some View {
        Section {
            SecureField("API key", text: $llmKey)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            TextField("Model", text: $llmModel)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } header: {
            Text("AI re-ranking (optional)")
        } footer: {
            Text("Works with any OpenAI-compatible chat API. Without a key — or offline — the app uses its built-in on-device ranking. Key is stored in the iOS Keychain.")
        }
    }

    private func saveSecrets() {
        KeychainStore.set(githubToken.trimmingCharacters(in: .whitespaces), for: KeychainStore.githubTokenKey)
        KeychainStore.set(llmKey.trimmingCharacters(in: .whitespaces), for: KeychainStore.llmAPIKeyKey)
    }

    private func addGoal() {
        let text = newGoalText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        let goal = Goal(text: text, rank: goals.count + 1)
        context.insert(goal)
        try? context.save()
        newGoalText = ""
    }

    private func deleteGoals(at offsets: IndexSet) {
        for index in offsets {
            context.delete(goals[index])
        }
        renumberGoals(Array(goals.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)))
    }

    private func moveGoals(from source: IndexSet, to destination: Int) {
        var reordered = goals
        reordered.move(fromOffsets: source, toOffset: destination)
        renumberGoals(reordered)
    }

    private func renumberGoals(_ ordered: [Goal]) {
        for (index, goal) in ordered.enumerated() {
            goal.rank = index + 1
        }
        try? context.save()
    }

    private func syncNow() async {
        saveSecrets()
        isSyncing = true
        defer { isSyncing = false }
        do {
            let result = try await GitHubSync.sync(token: githubToken.trimmingCharacters(in: .whitespaces), context: context)
            syncMessage = "Synced: \(result.added) added, \(result.updated) updated."
        } catch {
            syncMessage = error.localizedDescription
        }
    }
}
