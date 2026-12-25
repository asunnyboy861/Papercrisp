import SwiftUI

struct AIProvidersView: View {
    @EnvironmentObject private var purchaseManager: PurchaseManager

    @State private var provider: BYOProvider = .glm
    @State private var baseURL: String = BYOProvider.glm.defaultConfig.baseURL
    @State private var model: String = BYOProvider.glm.defaultConfig.model
    @State private var supportsVision: Bool = true
    @State private var apiKey: String = ""
    @State private var hasSavedKey: Bool = false
    @State private var alwaysUseMyKey: Bool = true
    @State private var isTesting: Bool = false
    @State private var isSaving: Bool = false
    @State private var bannerText: String?
    @State private var bannerStyle: CrispBanner.Style = .info
    @State private var showPaywall = false

    var body: some View {
        Group {
            if purchaseManager.isPro {
                formContent
            } else {
                lockedContent
            }
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .navigationTitle(Text("AI Providers"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) {
            PaywallView(contextTitle: String(localized: "Bring your own API key with Pro"), contextSubtitle: String(localized: "Use GLM, OpenAI, Claude, Gemini, DeepSeek, or any compatible endpoint. Unlimited AI tasks with your own key."))
                .environmentObject(purchaseManager)
        }
        .onAppear(perform: loadSettings)
    }

    private var lockedContent: some View {
        ScrollView {
            VStack(spacing: 18) {
                EmptyStateView(
                    icon: "key.horizontal.fill",
                    title: String(localized: "Bring your own API key with Pro"),
                    message: String(localized: "Configure GLM, OpenAI, Claude, Gemini, DeepSeek, or a custom OpenAI-compatible endpoint. With Pro or Lifetime, your own key unlocks unlimited cloud AI tasks."),
                    primaryTitle: String(localized: "See Pro plans"),
                    primaryAction: { showPaywall = true }
                )
                Text("Your API key stays in Keychain on this device only.")
                    .font(.footnote)
                    .foregroundStyle(Color.crispInkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(20)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
    }

    private var formContent: some View {
        Form {
            Section {
                Picker(selection: Binding(get: { provider }, set: { switchProvider($0) })) {
                    ForEach(BYOProvider.allCases) { item in
                        Text(item.displayName).tag(item)
                    }
                } label: {
                    Label {
                        Text("Provider")
                    } icon: {
                        Image(systemName: "building.2.fill").foregroundStyle(Color.crispCobalt)
                    }
                }
                Button {
                    applyDefaults(for: provider)
                } label: {
                    Label {
                        Text("Reset defaults")
                    } icon: {
                        Image(systemName: "arrow.counterclockwise").foregroundStyle(Color.crispCobalt)
                    }
                }
            } header: {
                Text("Provider")
            } footer: {
                Text("Pick a provider, or choose Custom for any OpenAI-compatible endpoint. You can edit the Base URL and model name.")
            }

            Section {
                TextField("https://api.example.com/v1", text: $baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .accessibilityLabel(Text("Base URL"))
                TextField("Model name", text: $model)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityLabel(Text("Model"))
                if provider == .glm || provider == .openai || provider == .anthropic || provider == .gemini || provider == .custom {
                    Toggle(isOn: $supportsVision) {
                        Text("Supports image input")
                    }
                }
            } header: {
                Text("Endpoint")
            } footer: {
                Text("Use the provider's API base URL, for example https://api.openai.com/v1 or https://api.z.ai/api/paas/v4.")
            }

            Section {
                SecureField(hasSavedKey ? String(localized: "Leave blank to keep saved key") : String(localized: "Paste your API key"), text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityLabel(Text("API key"))
                if hasSavedKey {
                    HStack {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(Color.crispSuccess)
                        Text("Saved key: \(BYOConfigStore.maskedKey)")
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                        Spacer()
                    }
                }
            } header: {
                Text("API Key")
            } footer: {
                Text("The key is stored in Keychain on this device only and is sent only to the Base URL above.")
            }

            Section {
                Toggle(isOn: $alwaysUseMyKey) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Always use my key")
                        Text("Send cloud AI tasks to your provider instead of GLM credits.")
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                    }
                }
                .onChange(of: alwaysUseMyKey) { _, newValue in
                    BYOConfigStore.alwaysUseMyKey = newValue
                }
            } header: {
                Text("Routing")
            }

            Section {
                if let bannerText {
                    CrispBanner(text: bannerText, style: bannerStyle)
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .listRowBackground(Color.clear)
                }
                Button {
                    saveSettings()
                } label: {
                    HStack {
                        Spacer()
                        if isSaving { ProgressView().tint(.white) }
                        Text(isSaving ? "Saving…" : "Save")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .frame(minHeight: 46)
                    .background(Color.crispCobalt, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isSaving)
                .accessibilityLabel(Text("Save AI provider"))
                Button {
                    testConnection()
                } label: {
                    HStack {
                        Spacer()
                        if isTesting { ProgressView().controlSize(.small) }
                        Text(isTesting ? "Testing…" : "Test connection")
                            .font(.headline)
                            .foregroundStyle(Color.crispCobalt)
                        Spacer()
                    }
                    .frame(minHeight: 46)
                    .background(Color.crispSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.crispCobalt.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(isTesting)
                .accessibilityLabel(Text("Test connection"))
                if hasSavedKey {
                    Button(role: .destructive) {
                        removeKey()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Remove key")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                        }
                        .frame(minHeight: 40)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove key"))
                }
            } header: {
                Text("Connection")
            } footer: {
                Text("Save first, then test. Test sends a tiny \"Reply OK\" request. If a test fails, your previously saved key is kept. Every cloud request appears in the Privacy Dashboard.")
            }
        }
        .scrollContentBackground(.hidden)
    }

    private func loadSettings() {
        if let config = BYOConfigStore.config {
            provider = config.provider
            baseURL = config.baseURL
            model = config.model
            supportsVision = config.supportsVision
        } else {
            let defaults = provider.defaultConfig
            baseURL = defaults.baseURL
            model = defaults.model
            supportsVision = defaults.supportsVision
        }
        alwaysUseMyKey = BYOConfigStore.alwaysUseMyKey
        hasSavedKey = BYOConfigStore.apiKey(for: provider) != nil
        apiKey = ""
    }

    private func switchProvider(_ newValue: BYOProvider) {
        provider = newValue
        let defaults = newValue.defaultConfig
        baseURL = defaults.baseURL
        model = defaults.model
        supportsVision = defaults.supportsVision
        apiKey = ""
        hasSavedKey = BYOConfigStore.apiKey(for: newValue) != nil
        bannerText = nil
    }

    private func applyDefaults(for provider: BYOProvider) {
        let defaults = provider.defaultConfig
        baseURL = defaults.baseURL
        model = defaults.model
        supportsVision = defaults.supportsVision
        bannerStyle = .info
        bannerText = String(localized: "Defaults restored. Adjust the model if your account uses a different one.")
    }

    private var trimmedBaseURL: String { baseURL.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedModel: String { model.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedKey: String { apiKey.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func currentConfig() -> BYOConfig? {
        guard !trimmedBaseURL.isEmpty, !trimmedModel.isEmpty, let url = URL(string: trimmedBaseURL), url.scheme != nil, url.host != nil else {
            return nil
        }
        return BYOConfig(provider: provider, baseURL: trimmedBaseURL, model: trimmedModel, supportsVision: supportsVision)
    }

    private func saveSettings() {
        bannerStyle = .error
        guard let config = currentConfig() else {
            bannerText = String(localized: "Enter a valid Base URL and model name.")
            return
        }
        if trimmedKey.isEmpty && !hasSavedKey {
            bannerText = String(localized: "Enter your API key.")
            return
        }
        isSaving = true
        BYOConfigStore.config = config
        if !trimmedKey.isEmpty {
            BYOConfigStore.saveKey(trimmedKey, for: provider)
            hasSavedKey = true
        }
        BYOConfigStore.alwaysUseMyKey = alwaysUseMyKey
        apiKey = ""
        isSaving = false
        bannerStyle = .success
        bannerText = String(localized: "Saved. Your key is stored in Keychain.")
    }

    private func testConnection() {
        bannerText = nil
        guard let config = currentConfig() else {
            bannerStyle = .error
            bannerText = String(localized: "Enter a valid Base URL and model name.")
            return
        }
        let key = trimmedKey.isEmpty ? (BYOConfigStore.apiKey(for: provider) ?? "") : trimmedKey
        guard !key.isEmpty else {
            bannerStyle = .error
            bannerText = String(localized: "Enter your API key first.")
            return
        }
        isTesting = true
        Task {
            do {
                let reply = try await BYOClient().testConnection(config: config, key: key)
                await MainActor.run {
                    isTesting = false
                    bannerStyle = .success
                    let shown = reply.isEmpty ? "OK" : String(reply.prefix(40))
                    bannerText = String(format: String(localized: "Connection works. Reply: %@"), shown)
                }
            } catch {
                await MainActor.run {
                    isTesting = false
                    bannerStyle = .error
                    bannerText = (error as? LocalizedError)?.errorDescription ?? String(localized: "Connection failed. Check your key, Base URL, and model.")
                }
            }
        }
    }

    private func removeKey() {
        BYOConfigStore.deleteKey(for: provider)
        BYOConfigStore.config = nil
        BYOConfigStore.alwaysUseMyKey = false
        alwaysUseMyKey = false
        hasSavedKey = false
        apiKey = ""
        bannerStyle = .info
        bannerText = String(localized: "Key removed from Keychain.")
    }
}
