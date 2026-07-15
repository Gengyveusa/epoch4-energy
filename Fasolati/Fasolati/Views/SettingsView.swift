import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var llmKey = ""
    @AppStorage("fasolatiModel") private var model = "gpt-4o-mini"
    @AppStorage("fasolatiSyncEnabled") private var syncEnabled = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Your check-ins and photos live on this device. Nothing is uploaded unless you turn on sync or share a report yourself.", systemImage: "lock.shield")
                        .font(.footnote)
                } header: {
                    Text("Privacy")
                }

                Section {
                    SecureField("API key", text: $llmKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Model", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("AI narrative (optional)")
                } footer: {
                    Text("With an OpenAI-compatible key, Fasolati writes a richer, personal narrative on top of its on-device science engine. Without a key, the science engine writes the narrative itself — the app is fully usable offline. Key is stored in the iOS Keychain.")
                }

                Section {
                    Toggle("Enable cloud sync", isOn: $syncEnabled)
                        .disabled(true)
                } header: {
                    Text("Sync")
                } footer: {
                    Text("Opt-in cross-device sync is coming in a later version. For now everything stays on-device.")
                }

                Section {
                    Label("Fasolati is an educational wellness tool, not a medical device. It does not diagnose, treat, or prevent disease.", systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        KeychainStore.set(llmKey.trimmingCharacters(in: .whitespaces), for: KeychainStore.llmAPIKeyKey)
                        dismiss()
                    }
                }
            }
            .onAppear {
                llmKey = KeychainStore.get(KeychainStore.llmAPIKeyKey) ?? ""
            }
        }
    }
}
