import SwiftUI
import SwiftData

/// The tri-sensory check-in (idea #1): guided photos, then look / smell / feel,
/// then a quick signal questionnaire, then generate the report.
struct CheckInFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query(sort: \CheckIn.createdAt, order: .reverse) private var priorCheckIns: [CheckIn]

    @State private var step = 0
    @State private var capturedPhotos: [UIImage] = []
    @State private var showCamera = false

    // Tri-sensory summary sliders (0 = great, 1 = lots of attention)
    @State private var lookScore = 0.2
    @State private var smellScore = 0.2
    @State private var feelScore = 0.2

    // Per-signal severities
    @State private var severities: [OralSignal: Double] = [:]

    @State private var isGenerating = false
    @State private var generatedCheckIn: CheckIn?

    private let steps = ["Photos", "Look", "Smell", "Feel", "Details"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: Double(step + 1), total: Double(steps.count))
                    .padding(.horizontal)
                    .padding(.top, 8)

                TabView(selection: $step) {
                    photosStep.tag(0)
                    lookStep.tag(1)
                    smellStep.tag(2)
                    feelStep.tag(3)
                    detailsStep.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                controls
            }
            .navigationTitle(steps[step])
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in
                    if let image { capturedPhotos.append(image) }
                }
                .ignoresSafeArea()
            }
            .navigationDestination(item: $generatedCheckIn) { checkIn in
                ReportView(checkIn: checkIn, isFreshResult: true)
            }
        }
    }

    // MARK: - Steps

    private var photosStep: some View {
        ScrollView {
            VStack(spacing: 16) {
                CaptureGuideCard(
                    icon: "camera.viewfinder",
                    title: "Guided photos",
                    message: "Take a few well-lit photos: a smile, then lift your top lip and pull down the bottom lip to show the gumline. Front and both sides if you can."
                )

                if !capturedPhotos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(Array(capturedPhotos.enumerated()), id: \.offset) { _, image in
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 96, height: 96)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                }

                Button {
                    showCamera = true
                } label: {
                    Label(capturedPhotos.isEmpty ? "Take a photo" : "Add another", systemImage: "camera.fill")
                }
                .buttonStyle(.bordered)

                Text("Photos stay on your device. They're never uploaded unless you choose to share them.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Text("Photos are optional — you can check in with the sliders alone.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding()
        }
    }

    private var lookStep: some View {
        SenseStep(
            icon: "eye",
            title: "How does it look?",
            prompt: "Overall, how do your gums and teeth look today? Any redness, swelling, or bleeding?",
            score: $lookScore,
            lowLabel: "Healthy & pink",
            highLabel: "Red / bleeding"
        )
    }

    private var smellStep: some View {
        SenseStep(
            icon: "wind",
            title: "How does it smell?",
            prompt: "Breath check. Lick the back of your wrist, let it dry a moment, and smell — or cup your hand and exhale.",
            score: $smellScore,
            lowLabel: "Fresh",
            highLabel: "Strong odor"
        )
    }

    private var feelStep: some View {
        SenseStep(
            icon: "hand.tap",
            title: "How does it feel?",
            prompt: "Dryness, sensitivity, soreness, or any change in taste?",
            score: $feelScore,
            lowLabel: "Comfortable",
            highLabel: "Uncomfortable"
        )
    }

    private var detailsStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tap anything you notice today. Drag to say how strong it is.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ForEach(OralSignal.allCases, id: \.self) { signal in
                    SignalSlider(
                        signal: signal,
                        value: Binding(
                            get: { severities[signal] ?? 0 },
                            set: { severities[signal] = $0 }
                        )
                    )
                }
            }
            .padding()
        }
    }

    // MARK: - Controls

    private var controls: some View {
        HStack {
            if step > 0 {
                Button("Back") { withAnimation { step -= 1 } }
                    .buttonStyle(.bordered)
            }
            Spacer()
            if step < steps.count - 1 {
                Button("Next") { withAnimation { step += 1 } }
                    .buttonStyle(.borderedProminent)
            } else {
                Button {
                    Task { await generate() }
                } label: {
                    if isGenerating {
                        ProgressView()
                    } else {
                        Label("See my story", systemImage: "sparkles")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isGenerating)
            }
        }
        .padding()
    }

    // MARK: - Generate

    private func generate() async {
        isGenerating = true
        defer { isGenerating = false }

        var readings = severities
            .filter { $0.value > 0.01 }
            .map { SignalReading(signal: $0.key, severity: $0.value) }
        // Fold the tri-sensory sliders into gentle baseline readings so the
        // engine still has something to reason about without the detail step.
        if lookScore > 0.3 { readings.append(SignalReading(signal: .gumRedness, severity: lookScore * 0.6)) }
        if smellScore > 0.3 { readings.append(SignalReading(signal: .halitosisVSC, severity: smellScore)) }
        if feelScore > 0.3 { readings.append(SignalReading(signal: .dryMouth, severity: feelScore * 0.6)) }

        let photoNames = capturedPhotos.compactMap { PhotoStore.save($0) }

        let inputs = AIAssessment.Inputs(
            readings: readings,
            lookScore: lookScore,
            smellScore: smellScore,
            feelScore: feelScore,
            priorVitalsIndex: priorCheckIns.first?.vitalsIndex,
            restingHeartRate: nil,
            hrv: nil,
            sleepHours: nil
        )

        let key = KeychainStore.get(KeychainStore.llmAPIKeyKey)
        let model = UserDefaults.standard.string(forKey: "fasolatiModel") ?? "gpt-4o-mini"
        let result = await AIAssessment().assess(inputs, apiKey: key, model: model)

        let checkIn = CheckIn(
            lookScore: lookScore,
            smellScore: smellScore,
            feelScore: feelScore,
            readings: readings,
            photoFileNames: photoNames
        )
        checkIn.narrative = result.narrative
        checkIn.narrativeIsAI = result.isAI
        checkIn.systemScores = result.systems.map {
            StoredSystemScore(systemRaw: $0.system.rawValue, score: $0.score, topRationale: $0.rationales.first)
        }
        context.insert(checkIn)
        for suggestion in result.carePlan {
            let item = CarePlanItem(text: suggestion.text, targetSignal: suggestion.targetSignal)
            item.checkIn = checkIn
            context.insert(item)
        }
        try? context.save()
        generatedCheckIn = checkIn
    }
}

// MARK: - Reusable step pieces

private struct SenseStep: View {
    let icon: String
    let title: String
    let prompt: String
    @Binding var score: Double
    let lowLabel: String
    let highLabel: String

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 52))
                .foregroundStyle(.tint)
            Text(prompt)
                .font(.title3)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            VStack(spacing: 6) {
                Slider(value: $score, in: 0...1)
                    .padding(.horizontal, 28)
                HStack {
                    Text(lowLabel)
                    Spacer()
                    Text(highLabel)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 28)
            }
            Spacer()
            Spacer()
        }
    }
}

private struct SignalSlider: View {
    let signal: OralSignal
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(signal.label)
                    .font(.subheadline)
                Spacer()
                Text(value < 0.01 ? "—" : value < 0.4 ? "mild" : value < 0.7 ? "moderate" : "marked")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Slider(value: $value, in: 0...1)
        }
        .padding(.vertical, 4)
    }
}

private struct CaptureGuideCard: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(message).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}
