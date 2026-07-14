import SwiftUI
import SwiftData
import UIKit

/// The "I'm getting sidetracked" capture. Tap the mic, say where you left
/// off, and the on-device transcription lands in the run sheet. You can
/// edit the text before saving, or skip voice and just type.
struct ParkSheet: View {
    let project: Project

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @StateObject private var transcriber = SpeechTranscriber()

    @State private var text = ""
    @State private var usedVoice = false
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Where are you leaving off on \(project.name)?")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)

                TextEditor(text: $text)
                    .frame(minHeight: 120)
                    .padding(8)
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text(transcriber.isRecording ? "Listening…" : "e.g. \"Stopped at wiring the auth flow, next step is the token refresh\"")
                                .foregroundStyle(.tertiary)
                                .padding(16)
                                .allowsHitTesting(false)
                        }
                    }

                Button {
                    Task { await toggleRecording() }
                } label: {
                    Image(systemName: transcriber.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 64))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(transcriber.isRecording ? Color.red : Color.accentColor)
                }
                .accessibilityLabel(transcriber.isRecording ? "Stop recording" : "Start voice note")

                if transcriber.isRecording {
                    Text("Recording — tap stop when you're done.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if permissionDenied {
                    Text("Microphone or speech permission was denied. Enable both in iOS Settings, or just type your note.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                if let error = transcriber.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Park it")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        transcriber.stop()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onChange(of: transcriber.transcript) { _, newValue in
                if !newValue.isEmpty {
                    text = newValue
                    usedVoice = true
                }
            }
            .onDisappear {
                transcriber.stop()
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func toggleRecording() async {
        if transcriber.isRecording {
            transcriber.stop()
            return
        }
        permissionDenied = false
        let allowed = await transcriber.requestPermissions()
        guard allowed else {
            permissionDenied = true
            return
        }
        transcriber.start()
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        transcriber.stop()

        let note = ParkNote(text: trimmed, wasVoiceCaptured: usedVoice)
        note.project = project
        context.insert(note)
        project.lastActivityAt = .now
        try? context.save()
        dismiss()
    }
}
