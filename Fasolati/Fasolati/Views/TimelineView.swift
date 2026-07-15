import SwiftUI
import SwiftData

/// Home: your check-ins as a running story, newest first. Each check-in is a
/// chapter in your body's story (idea #2).
struct TimelineView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \CheckIn.createdAt, order: .reverse)
    private var checkIns: [CheckIn]

    @State private var showingCheckIn = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if checkIns.isEmpty {
                    emptyState
                } else {
                    timelineList
                }
            }
            .navigationTitle("Fasolati")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingCheckIn = true } label: {
                        Label("New check-in", systemImage: "plus.circle.fill")
                    }
                }
            }
            .fullScreenCover(isPresented: $showingCheckIn) {
                CheckInFlowView()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var timelineList: some View {
        List {
            Section {
                if let latest = checkIns.first {
                    NavigationLink {
                        ReportView(checkIn: latest)
                    } label: {
                        LatestChapterCard(checkIn: latest)
                    }
                }
            } header: {
                Text("Latest chapter")
            }

            if checkIns.count > 1 {
                Section("Earlier") {
                    ForEach(checkIns.dropFirst()) { checkIn in
                        NavigationLink {
                            ReportView(checkIn: checkIn)
                        } label: {
                            ChapterRow(checkIn: checkIn)
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "mouth")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Your mouth has a story")
                .font(.title2.bold())
            Text("A 30-second check-in — look, smell, feel — starts the first chapter and connects it to your whole-body health.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            Button {
                showingCheckIn = true
            } label: {
                Label("Start your first check-in", systemImage: "sparkles")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func delete(at offsets: IndexSet) {
        let earlier = Array(checkIns.dropFirst())
        for index in offsets {
            let checkIn = earlier[index]
            checkIn.photoFileNames.forEach(PhotoStore.delete)
            context.delete(checkIn)
        }
        try? context.save()
    }
}

private struct LatestChapterCard: View {
    let checkIn: CheckIn

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(checkIn.createdAt, format: .dateTime.month().day().year())
                    .font(.subheadline.weight(.semibold))
                Spacer()
                VitalsBadge(index: checkIn.vitalsIndex)
            }
            if let top = checkIn.systemScores.first, let system = top.system {
                Label("Most attention: \(system.label)", systemImage: "target")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let narrative = checkIn.narrative {
                Text(narrative)
                    .font(.subheadline)
                    .lineLimit(3)
                    .foregroundStyle(.primary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ChapterRow: View {
    let checkIn: CheckIn

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(checkIn.createdAt, format: .dateTime.month().day())
                    .font(.subheadline.weight(.medium))
                if let top = checkIn.systemScores.first, let system = top.system {
                    Text(system.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            VitalsBadge(index: checkIn.vitalsIndex)
        }
    }
}

struct VitalsBadge: View {
    let index: Double

    private var tint: Color {
        switch index {
        case ..<0.25: return .green
        case ..<0.55: return .yellow
        default: return .orange
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(tint).frame(width: 8, height: 8)
            Text("Vitals \(Int((1 - index) * 100))")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .accessibilityLabel("Oral vitals score \(Int((1 - index) * 100)) out of 100")
    }
}
