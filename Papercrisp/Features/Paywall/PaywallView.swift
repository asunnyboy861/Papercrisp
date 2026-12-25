import SwiftUI

struct PaywallView: View {
    var contextTitle: String? = nil
    var contextSubtitle: String? = nil
    var highlightCredits: Bool = false

    @EnvironmentObject private var purchaseManager: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedKind: ProductKind = .yearly
    @State private var showCredits: Bool
    @State private var showManageSubscriptions = false

    init(contextTitle: String? = nil, contextSubtitle: String? = nil, highlightCredits: Bool = false) {
        self.contextTitle = contextTitle
        self.contextSubtitle = contextSubtitle
        self.highlightCredits = highlightCredits
        _showCredits = State(initialValue: highlightCredits)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    planCards
                    perksList
                    primaryButton
                    banners
                    legalSection
                    restoreAndManage
                    creditsSection
                    notNowButton
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.pageBackground.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.crispInkSecondary)
                            .frame(width: 32, height: 32)
                            .background(Color.crispSurface, in: Circle())
                            .overlay(Circle().strokeBorder(Color.crispHairline, lineWidth: 1))
                    }
                    .accessibilityLabel(Text("Close"))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await purchaseManager.loadProducts()
            }
            .manageSubscriptionsSheet(isPresented: $showManageSubscriptions)
        }
    }

    private var hero: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.crispCobalt.opacity(0.12))
                    .frame(width: 58, height: 58)
                Image(systemName: "sparkles")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.crispCobalt)
            }
            Text(contextTitle ?? String(localized: "Get more from every page."))
                .font(.title2.bold())
                .foregroundStyle(Color.crispInk)
                .multilineTextAlignment(.center)
            if let contextSubtitle {
                Text(contextSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.crispInkSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 2)
    }

    private var planCards: some View {
        VStack(spacing: 10) {
            planCard(.yearly, badge: String(localized: "BEST VALUE · SAVE 58%"))
            planCard(.monthly, badge: nil)
            planCard(.lifetime, badge: nil)
        }
    }

    private func planCard(_ kind: ProductKind, badge: String?) -> some View {
        let selected = selectedKind == kind
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) { selectedKind = kind }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                if let badge {
                    Text(badge)
                        .font(.caption2.bold())
                        .foregroundStyle(selected ? Color.white : Color.crispCobalt)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(selected ? Color.white.opacity(0.2) : Color.crispCobalt.opacity(0.1), in: Capsule())
                }
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(selected ? Color.white : Color.crispInkSecondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(kind.title)
                            .font(.headline)
                            .foregroundStyle(selected ? Color.white : Color.crispInk)
                        Text(planSubtitle(kind))
                            .font(.caption)
                            .foregroundStyle(selected ? Color.white.opacity(0.86) : Color.crispInkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(purchaseManager.displayPrice(for: kind))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(selected ? Color.white : Color.crispInk)
                        Text(kind.periodSuffix)
                            .font(.caption2)
                            .foregroundStyle(selected ? Color.white.opacity(0.82) : Color.crispInkSecondary)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? Color.crispCobalt : Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? Color.clear : Color.crispHairline, lineWidth: 1)
            )
            .shadow(color: selected ? Color.crispCobalt.opacity(0.22) : Color.black.opacity(0.03), radius: selected ? 12 : 6, x: 0, y: selected ? 8 : 3)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(kind.title), \(purchaseManager.displayPrice(for: kind)) \(kind.periodSuffix)"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func planSubtitle(_ kind: ProductKind) -> String {
        switch kind {
        case .yearly:
            let perMonth: String
            if let product = purchaseManager.product(for: .yearly) {
                perMonth = (product.price / 12).formatted(product.priceFormatStyle)
            } else {
                perMonth = "$1.67"
            }
            return String(format: String(localized: "%@ / month · 60 AI credits every month"), perMonth)
        case .monthly:
            return String(localized: "60 AI credits every month")
        case .lifetime:
            return String(localized: "One-time. On-device Pro + BYO; cloud credits sold separately.")
        default:
            return ""
        }
    }

    private var perksList: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(selectedKind.perks, id: \.self) { perk in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.crispCobalt)
                        .padding(.top, 2)
                    Text(perk)
                        .font(.subheadline)
                        .foregroundStyle(Color.crispInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var primaryButton: some View {
        if let product = purchaseManager.product(for: selectedKind) {
            Button {
                Task {
                    let bought = await purchaseManager.purchase(selectedKind)
                    if bought {
                        if selectedKind.isConsumable {
                            showCredits = true
                        } else {
                            try? await Task.sleep(nanoseconds: 450_000_000)
                            dismiss()
                        }
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if purchaseManager.isPurchasing {
                        ProgressView().tint(.white)
                    }
                    Text(selectedKind.isConsumable ? String(localized: "Buy Credits") : String(format: String(localized: "Continue · %@"), purchaseManager.displayPrice(for: selectedKind)))
                }
            }
            .buttonStyle(CrispPrimaryButtonStyle())
            .disabled(purchaseManager.isPurchasing)
            .accessibilityIdentifier("paywall_subscribe_button")
            .accessibilityLabel(Text(selectedKind.isConsumable ? "Buy Credits" : "Continue with \(selectedKind.title)"))
            .id(product.id)
        } else if purchaseManager.isLoading {
            Button {
            } label: {
                HStack(spacing: 8) {
                    ProgressView().tint(.white)
                    Text("Loading…")
                }
            }
            .buttonStyle(CrispPrimaryButtonStyle())
            .disabled(true)
        } else {
            VStack(spacing: 8) {
                Button {
                    Task { await purchaseManager.loadProducts() }
                } label: {
                    Text("Retry store")
                }
                .buttonStyle(CrispPrimaryButtonStyle())
                .accessibilityIdentifier("paywall_subscribe_button")
                Text("Store is unavailable right now. Please try again.")
                    .font(.caption)
                    .foregroundStyle(Color.crispInkSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    @ViewBuilder
    private var banners: some View {
        if let error = purchaseManager.purchaseError {
            CrispBanner(text: error, style: .error)
        }
        if let message = purchaseManager.purchaseMessage {
            CrispBanner(text: message, style: .success)
        }
        if let loadError = purchaseManager.loadError, purchaseManager.products.isEmpty {
            CrispBanner(text: loadError, style: .info)
        }
    }

    private var legalSection: some View {
        VStack(spacing: 6) {
            HStack(spacing: 18) {
                Link(destination: LegalLinks.privacy) {
                    Text("Privacy Policy")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.crispCobalt)
                }
                .accessibilityIdentifier("paywall_Privacy Policy_link")
                .accessibilityLabel(Text("Privacy Policy"))
                Link(destination: LegalLinks.terms) {
                    Text("Terms of Use")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.crispCobalt)
                }
                .accessibilityIdentifier("paywall_Terms of Use_link")
                .accessibilityLabel(Text("Terms of Use"))
            }
            Text("Subscriptions automatically renew unless canceled at least 24 hours before the end of the current period. Payment is charged to your Apple ID. Manage or cancel anytime in Settings or your App Store account. Lifetime unlocks on-device Pro tools and BYO; cloud AI credits are sold separately.")
                .font(.caption2)
                .foregroundStyle(Color.crispInkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("paywall_auto_renewal_disclosure")
            Text("No ads. No watermark. Cancel anytime in Settings. Billed through your Apple ID.")
                .font(.caption2)
                .foregroundStyle(Color.crispInkSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 0)
    }

    private var restoreAndManage: some View {
        HStack(spacing: 16) {
            Button {
                Task { await purchaseManager.restorePurchases() }
            } label: {
                Text("Restore Purchases")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
                    .frame(minHeight: 44)
            }
            .disabled(purchaseManager.isPurchasing)
            .accessibilityLabel(Text("Restore Purchases"))
            if purchaseManager.isPro {
                Button {
                    showManageSubscriptions = true
                } label: {
                    Text("Manage Subscription")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.crispCobalt)
                        .frame(minHeight: 44)
                }
                .accessibilityLabel(Text("Manage Subscription"))
            }
        }
    }

    private var creditsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showCredits.toggle() }
            } label: {
                HStack {
                    Image(systemName: "bolt.circle.fill")
                        .foregroundStyle(Color.crispCobalt)
                    Text("Need more AI credits?")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.crispInk)
                    Spacer()
                    Image(systemName: showCredits ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.crispInkSecondary)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Need more AI credits?"))
            .accessibilityValue(Text(showCredits ? "Expanded" : "Collapsed"))
            if showCredits {
                VStack(spacing: 8) {
                    ForEach(ProductCatalog.packKinds) { kind in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.crispInk)
                                Text("One-time purchase. Credits never expire.")
                                    .font(.caption2)
                                    .foregroundStyle(Color.crispInkSecondary)
                            }
                            Spacer()
                            if let product = purchaseManager.product(for: kind) {
                                Button {
                                    Task { _ = await purchaseManager.purchase(kind) }
                                } label: {
                                    Text(product.displayPrice)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 14)
                                        .frame(minHeight: 38)
                                        .background(Color.crispCobalt, in: Capsule())
                                }
                                .buttonStyle(.plain)
                                .disabled(purchaseManager.isPurchasing)
                                .accessibilityLabel(Text("Buy \(kind.title) for \(product.displayPrice)"))
                            } else {
                                Text(purchaseManager.displayPrice(for: kind))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Color.crispInkSecondary)
                                    .padding(.horizontal, 14)
                                    .frame(minHeight: 38)
                                    .background(Color.crispHairline, in: Capsule())
                                    .accessibilityLabel(Text("\(kind.title) is unavailable"))
                            }
                        }
                        .padding(12)
                        .background(Color.crispPaper, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    Text("Lifetime does not include monthly cloud AI credits. Credit packs are sold separately and never expire.")
                        .font(.caption2)
                        .foregroundStyle(Color.crispInkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
    }

    private var notNowButton: some View {
        Button {
            dismiss()
        } label: {
            Text("Not now")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.crispInkSecondary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Not now"))
    }
}
