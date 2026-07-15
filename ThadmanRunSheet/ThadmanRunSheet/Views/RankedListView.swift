import SwiftUI
import SwiftData

/// Home screen: every build, ranked by what you should work on next.
struct RankedListView: View {
    @Environment(\.modelContext) private var context

    @Query(filter: #Predicate<Project> { !$0.isArchived }, sort: \Project.createdAt)
    private var projects: [Project]

    @Query(sort: \Goal.rank)
    private var goals: [Goal]

    @State private var showingAdd = false
    @State private var showingSettings = false
    @State private var parkTarget: Project?
    @State private var isWorking = false
    @State private var statusMessage: String?

    private var rankedProjects: [(project: Project, reason: String)] {
        let heuristic = PriorityEngine.rank(projects.map(\.snapshot))
        var heuristicOrder: [UUID: Int] = [:]
        var heuristicReason: [UUID: String] = [:]
        for (index, ranked) in heuristic.enumerated() {
            heuristicOrder[ranked.id] = index
            heuristicReason[ranked.id] = ranked.reason
        }

        let sorted = projects.sorted { a, b in
            switch (a.aiRank, b.aiRank) {
            case let (x?, y?):
                return x < y
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            case (.none, .none):
                return (heuristicOrder[a.id] ?? .max) < (heuristicOrder[b.id] ?? .max)
            }
        }
        return sorted.map { ($0, $0.aiReason ?? heuristicReason[$0.id] ?? "") }
    }

    private var hasAIOrder: Bool {
        projects.contains { $0.aiRank != nil }
    }

    var body: some View {
        NavigationStack {
            Group {
                if projects.isEmpty {
                    emptyState
                } else {
                    projectList
                }
            }
            .navigationTitle("Run Sheet")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await rerankWithAI() }
                    } label: {
                        if isWorking {
                            ProgressView()
                        } else {
                            Image(systemName: hasAIOrder ? "sparkles.rectangle.stack.fill" : "sparkles")
                        }
                    }
                    .disabled(isWorking || projects.isEmpty)

                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .refreshable { await syncGitHub() }
            .sheet(isPresented: $showingAdd) { AddProjectView() }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            .sheet(item: $parkTarget) { project in ParkSheet(project: project) }
            .overlay(alignment: .bottom) {
                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.default, value: statusMessage)
        }
    }

    private var projectList: some View {
        List {
            if !goals.isEmpty {
                Section {
                    ForEach(goals) { goal in
                        Label("#\(goal.rank)  \(goal.text)", systemImage: "target")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Goals driving this order")
                }
            }

            Section {
                ForEach(rankedProjects, id: \.project.id) { entry in
                    NavigationLink(value: entry.project.id) {
                        ProjectRow(project: entry.project, reason: entry.reason)
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            parkTarget = entry.project
                        } label: {
                            Label("Park", systemImage: "parkingsign.circle")
                        }
                        .tint(.orange)
                    }
                }
            } header: {
                Text(hasAIOrder ? "AI-ranked — tap sparkles to refresh" : "On-device ranking")
            }
        }
        .navigationDestination(for: UUID.self) { id in
            if let project = projects.first(where: { $0.id == id }) {
                ProjectDetailView(project: project)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "checklist")
                .font(.system(size: 54))
                .foregroundStyle(.secondary)

            RunningManView()
                .frame(height: 70)

            Text("No builds yet")
                .font(.title2.bold())

            Text("Add a build with +, or connect GitHub in Settings and pull down to sync.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("Add a build") { showingAdd = true }
                .buttonStyle(.borderedProminent)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func syncGitHub() async {
        guard let token = KeychainStore.get(KeychainStore.githubTokenKey), !token.isEmpty else {
            flash("Add a GitHub token in Settings to sync repos.")
            return
        }
        do {
            let result = try await GitHubSync.sync(token: token, context: context)
            flash("GitHub synced: \(result.added) added, \(result.updated) updated.")
        } catch {
            flash(error.localizedDescription)
        }
    }

    private func rerankWithAI() async {
        guard let key = KeychainStore.get(KeychainStore.llmAPIKeyKey), !key.isEmpty else {
            flash("Add an AI API key in Settings to enable AI ranking.")
            return
        }
        isWorking = true
        defer { isWorking = false }

        let model = UserDefaults.standard.string(forKey: "llmModel") ?? "gpt-4o-mini"
        let ranker = LLMReRanker(apiKey: key, model: model)
        do {
            let rankings = try await ranker.rerank(
                projects: projects.map(\.snapshot),
                goals: goals.map(\.text)
            )
            for project in projects {
                project.aiRank = nil
                project.aiReason = nil
            }
            for (index, ranking) in rankings.enumerated() {
                if let project = projects.first(where: { $0.id == ranking.id }) {
                    project.aiRank = index
                    project.aiReason = ranking.reason
                }
            }
            try? context.save()
            flash("AI re-ranked \(rankings.count) builds.")
        } catch {
            flash("AI unavailable — using on-device ranking. (\(error.localizedDescription))")
        }
    }

    private func flash(_ message: String) {
        statusMessage = message
        Task {
            try? await Task.sleep(for: .seconds(4))
            if statusMessage == message { statusMessage = nil }
        }
    }
}

private struct ProjectRow: View {
    let project: Project
    let reason: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(project.name)
                    .font(.headline)
                if project.kind == .github {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let last = project.lastActivityAt {
                    Text(last, format: .relative(presentation: .named))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            if let resume = resumeLine {
                Label(resume, systemImage: resumeIcon)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }

            if !reason.isEmpty {
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }

    private var resumeLine: String? {
        if let note = project.latestParkNote?.text, !note.isEmpty {
            return "Left off: \(note)"
        }
        if let commit = project.lastCommitMessage {
            let branch = project.lastCommitBranch.map { " (\($0))" } ?? ""
            return "Last commit: \(commit)\(branch)"
        }
        return nil
    }

    private var resumeIcon: String {
        if project.latestParkNote != nil { return "quote.opening" }
        return "arrow.triangle.branch"
    }
}
