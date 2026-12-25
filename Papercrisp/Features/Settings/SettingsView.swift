import SwiftUI
import StoreKit

struct SettingsView: View {
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview

    @State private var showPaywall = false
    @State private var showCredits = false
    @State private var showManageSubscriptions = false

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return String(format: String(localized: "Version %@ (%@)"), version, build)
    }

    var body: some View {
        NavigationStack {
            List {
                subscriptionSection
                creditsSection
                aiSection
                privacySection
                defaultsSection
                librarySection
                supportSection
                legalSection
                aboutSection
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.pageBackground.ignoresSafeArea())
            .navigationTitle(Text("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityLabel(Text("Done"))
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .environmentObject(purchaseManager)
            }
            .sheet(isPresented: $showCredits) {
                PaywallView(contextTitle: String(localized: "Top up your AI credits"), contextSubtitle: String(localized: "Credits power Ask, contract checks, and translation. They never expire."), highlightCredits: true)
                    .environmentObject(purchaseManager)
            }
            .manageSubscriptionsSheet(isPresented: $showManageSubscriptions)
            .onAppear {
                Task { await purchaseManager.refreshAll() }
            }
        }
    }

    private var subscriptionSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: purchaseManager.isPro ? "crown.fill" : "sparkles")
                        .font(.title3)
                        .foregroundStyle(Color.crispCobalt)
                        .frame(width: 42, height: 42)
                        .background(Color.crispCobalt.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(purchaseManager.tier.displayName)
                            .font(.headline)
                            .foregroundStyle(Color.crispInk)
                        Text(subscriptionSubtitle)
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                if purchaseManager.isPro {
                    Button {
                        showManageSubscriptions = true
                    } label: {
                        Text("Manage Subscription")
                    }
                    .buttonStyle(CrispSecondaryButtonStyle())
                    .accessibilityLabel(Text("Manage Subscription"))
                } else {
                    Button {
                        showPaywall = true
                    } label: {
                        Text("Upgrade to Pro")
                    }
                    .buttonStyle(CrispPrimaryButtonStyle())
                    .accessibilityIdentifier("settings_upgrade_button")
                }
                Button {
                    Task { await purchaseManager.restorePurchases() }
                } label: {
                    HStack {
                        Spacer()
                        if purchaseManager.isPurchasing {
                            ProgressView().controlSize(.small)
                        }
                        Text("Restore Purchases")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.crispCobalt)
                        Spacer()
                    }
                    .frame(minHeight: 40)
                }
                .buttonStyle(.plain)
                if let message = purchaseManager.purchaseMessage {
                    CrispBanner(text: message, style: .success)
                }
                if let error = purchaseManager.purchaseError {
                    CrispBanner(text: error, style: .error)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Subscription")
        } footer: {
            Text("Plans renew automatically unless canceled at least 24 hours before the period ends. Manage or cancel anytime in Settings or your App Store account. Lifetime does not include monthly cloud AI credits.")
        }
    }

    private var subscriptionSubtitle: String {
        switch purchaseManager.tier {
        case .free:
            return String(localized: "Unlimited scan, OCR, and PDF export are free forever. Pro adds unlimited Print Again, receipts, and AI credits.")
        case .proMonthly, .proYearly:
            return String(localized: "60 AI credits are added each month. Unlimited Print Again, receipts, and BYO API keys are unlocked.")
        case .lifetime:
            return String(localized: "All on-device Pro tools and BYO API keys are unlocked forever. Cloud AI credits are sold separately.")
        }
    }

    private var creditsSection: some View {
        Section {
            Button {
                showCredits = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bolt.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.crispCobalt)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("AI Credits")
                            .font(.body)
                            .foregroundStyle(Color.crispInk)
                        Text("20 trial credits included. Pro adds 60 monthly.")
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                    }
                    Spacer()
                    Text(String(format: String(localized: "%lld left"), purchaseManager.credits))
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(purchaseManager.credits > 0 ? Color.crispInk : Color.crispDanger)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.crispInkSecondary)
                }
                .contentShape(Rectangle())
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("AI Credits, \(purchaseManager.credits) left"))
        }
    }

    private var aiSection: some View {
        Section {
            NavigationLink {
                AIProvidersView()
                    .environmentObject(purchaseManager)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "key.fill")
                        .foregroundStyle(Color.crispCobalt)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("AI Providers (BYO)")
                            .foregroundStyle(Color.crispInk)
                        Text(byoStatusText)
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                    }
                    Spacer()
                    if !purchaseManager.isPro {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                    }
                }
                .frame(minHeight: 44)
            }
        } header: {
            Text("AI")
        } footer: {
            Text("Bring your own API key for GLM, OpenAI, Claude, Gemini, DeepSeek, or a custom endpoint. Keys stay in Keychain on this device.")
        }
    }

    private var byoStatusText: String {
        if let config = BYOConfigStore.config, BYOConfigStore.hasUsableConfiguration {
            return "\(config.provider.displayName) · \(config.model)"
        }
        return String(localized: "Not set")
    }

    private var privacySection: some View {
        Section {
            NavigationLink {
                PrivacyDashboardView()
                    .environmentObject(store)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "hand.raised.fill")
                        .foregroundStyle(Color.crispSuccess)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Privacy Dashboard")
                            .foregroundStyle(Color.crispInk)
                        Text(String(format: String(localized: "%lld cloud requests in the last 30 days"), store.cloudUploadCount()))
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                    }
                    Spacer()
                }
                .frame(minHeight: 44)
            }
        } header: {
            Text("Privacy")
        } footer: {
            Text("Scanning, enhancement, OCR, and local answers stay on this device. Nothing is uploaded unless you run a cloud AI action.")
        }
    }

    private var defaultsSection: some View {
        Section {
            Toggle(isOn: $settings.autoShutter) {
                Label {
                    Text("Auto shutter")
                } icon: {
                    Image(systemName: "camera.aperture").foregroundStyle(Color.crispCobalt)
                }
            }
            Toggle(isOn: $settings.continuousScan) {
                Label {
                    Text("Continuous multi-page")
                } icon: {
                    Image(systemName: "square.stack.3d.up").foregroundStyle(Color.crispCobalt)
                }
            }
            Toggle(isOn: $settings.hapticsEnabled) {
                Label {
                    Text("Haptics")
                } icon: {
                    Image(systemName: "iphone.radiowaves.left.and.right").foregroundStyle(Color.crispCobalt)
                }
            }
            Picker(selection: $settings.appearance) {
                Text("System").tag("system")
                Text("Light").tag("light")
                Text("Dark").tag("dark")
            } label: {
                Label {
                    Text("Appearance")
                } icon: {
                    Image(systemName: "circle.lefthalf.filled").foregroundStyle(Color.crispCobalt)
                }
            }
        } header: {
            Text("Scan Defaults")
        }
    }

    private var librarySection: some View {
        Section {
            NavigationLink {
                RecentlyDeletedView()
                    .environmentObject(store)
            } label: {
                Label {
                    Text("Recently Deleted")
                } icon: {
                    Image(systemName: "trash").foregroundStyle(Color.crispCobalt)
                }
            }
        } header: {
            Text("Library")
        }
    }

    private var supportSection: some View {
        Section {
            NavigationLink {
                ContactSupportView()
            } label: {
                Label {
                    Text("Contact Support")
                } icon: {
                    Image(systemName: "bubble.left.and.bubble.right.fill").foregroundStyle(Color.crispCobalt)
                }
            }
            .accessibilityIdentifier("settings_contact_support")
            Link(destination: LegalLinks.support) {
                Label {
                    Text("Support Page")
                } icon: {
                    Image(systemName: "questionmark.circle").foregroundStyle(Color.crispCobalt)
                }
            }
            Button {
                requestReview()
            } label: {
                Label {
                    Text("Rate Papercrisp")
                } icon: {
                    Image(systemName: "star.fill").foregroundStyle(Color.crispCobalt)
                }
            }
        } header: {
            Text("Support")
        }
    }

    private var legalSection: some View {
        Section {
            Link(destination: LegalLinks.privacy) {
                Label {
                    Text("Privacy Policy")
                } icon: {
                    Image(systemName: "doc.text").foregroundStyle(Color.crispCobalt)
                }
            }
            Link(destination: LegalLinks.terms) {
                Label {
                    Text("Terms of Use")
                } icon: {
                    Image(systemName: "doc.plaintext").foregroundStyle(Color.crispCobalt)
                }
            }
        } header: {
            Text("Legal")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Label {
                    Text("Version")
                } icon: {
                    Image(systemName: "info.circle").foregroundStyle(Color.crispCobalt)
                }
                Spacer()
                Text(appVersion)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Color.crispInkSecondary)
            }
            Link(destination: LegalLinks.website) {
                Label {
                    Text("Papercrisp website")
                } icon: {
                    Image(systemName: "globe").foregroundStyle(Color.crispCobalt)
                }
            }
        } header: {
            Text("About")
        } footer: {
            Text("Papercrisp is built with Apple frameworks. No third-party SDKs, no ads, no tracking. Snap it. Crisp it. Done.")
        }
    }
}
