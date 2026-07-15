import SwiftUI
import SwiftData

/// The "here's your story" report: narrative chapter, systemic radar, per-system
/// detail with citations (trust-building, idea from Q24), and the adaptive care
/// plan (idea #9). A share button produces the dentist handoff (idea #7).
struct ReportView: View {
    @Bindable var checkIn: CheckIn
    var isFreshResult = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var showShare = false

    private var engine = ScienceEngine.default

    init(checkIn: CheckIn, isFreshResult: Bool = false) {
        self.checkIn = checkIn
        self.isFreshResult = isFreshResult
    }

    private var assessments: [SystemAssessment] {
        engine.assess(checkIn.readings)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                narrativeCard
                radarCard
                systemsDetail
                carePlanCard
                disclaimer
            }
            .padding()
        }
        .navigationTitle(isFreshResult ? "Your story" : "Chapter")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showShare = true } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
            if isFreshResult {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showShare) {
            if let text = handoffText() {
                ShareSheet(items: [text])
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(checkIn.createdAt, format: .dateTime.weekday(.wide).month().day())
                    .font(.headline)
                Text(checkIn.narrativeIsAI ? "AI-written narrative" : "On-device reading")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VitalsBadge(index: checkIn.vitalsIndex)
        }
    }

    private var narrativeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array((checkIn.narrative ?? "").components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, para in
                if !para.isEmpty {
                    Text(para).font(.body)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var radarCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Where your mouth reaches")
                .font(.headline)
            SystemRadarView(scores: assessments.map { ($0.system.label, $0.score) })
        }
    }

    private var systemsDetail: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The signals behind it")
                .font(.headline)
            ForEach(assessments) { assessment in
                if assessment.score > 0.05 {
                    SystemDetailRow(assessment: assessment)
                }
            }
            if assessments.allSatisfy({ $0.score <= 0.05 }) {
                Text("No meaningful systemic signals today — a calm reading.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var carePlanCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your adaptive care plan")
                .font(.headline)
            Text("Small experiments. Your next check-in measures whether they helped.")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(checkIn.carePlan.sorted { $0.createdAt < $1.createdAt }) { item in
                Button {
                    item.isDone.toggle()
                    try? context.save()
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isDone ? Color.accentColor : Color.secondary)
                        Text(item.text)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var disclaimer: some View {
        Text("Fasolati is an educational wellness tool, not a medical device, and does not diagnose disease. Share anything that concerns you with your dentist or physician.")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
    }

    private func handoffText() -> String? {
        var lines = ["Fasolati check-in — \(checkIn.createdAt.formatted(date: .abbreviated, time: .shortened))"]
        lines.append("Oral vitals: \(Int((1 - checkIn.vitalsIndex) * 100))/100 (look \(pct(checkIn.lookScore)), smell \(pct(checkIn.smellScore)), feel \(pct(checkIn.feelScore)))")
        lines.append("")
        for a in assessments where a.score > 0.05 {
            lines.append("• \(a.system.label): \(a.band.rawValue) (\(Int(a.score * 100))%)")
            if let why = a.rationales.first { lines.append("  \(why)") }
        }
        lines.append("")
        lines.append("Educational self-tracking from Fasolati — not a diagnosis.")
        return lines.joined(separator: "\n")
    }

    private func pct(_ v: Double) -> String { "\(Int(v * 100))%" }
}

private struct SystemDetailRow: View {
    let assessment: SystemAssessment
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation { expanded.toggle() }
            } label: {
                HStack {
                    Text(assessment.system.label).font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(assessment.band.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            ProgressView(value: assessment.score)
                .tint(bandColor)

            if expanded {
                ForEach(Array(assessment.rationales.enumerated()), id: \.offset) { idx, rationale in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rationale).font(.footnote)
                        if idx < assessment.citations.count {
                            Text(assessment.citations[idx])
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var bandColor: Color {
        switch assessment.band {
        case .calm: return .green
        case .watch: return .yellow
        case .attention: return .orange
        }
    }
}
