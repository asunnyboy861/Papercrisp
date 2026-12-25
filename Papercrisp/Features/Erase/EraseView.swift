import SwiftUI
import UIKit

struct EraseView: View {
    let document: Document
    let page: Page

    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    @State private var originalImage: UIImage?
    @State private var erasedImage: UIImage?
    @State private var ocrDocument: OCRDocument?
    @State private var strength: Double = 0.5
    @State private var isProcessing = true
    @State private var errorMessage: String?
    @State private var quotaExceeded = false
    @State private var hasLoaded = false
    @State private var hasConsumedQuota = false
    @State private var showPaywall = false
    @State private var shareItem: ShareItem?
    @State private var savedDocument: Document?
    @State private var showSavedDocument = false
    @State private var toastText: String?
    @State private var eraseStats: EraseResult?

    private let freeMonthlyLimit = 3

    var body: some View {
        ZStack {
            Theme.pageBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    if quotaExceeded {
                        lockedCard
                    } else {
                        previewCard
                        if let errorMessage {
                            CrispBanner(text: errorMessage, style: .error)
                        }
                        actionButtons
                        if let eraseStats {
                            statsRow(eraseStats)
                        }
                        strengthCard
                        footerNote
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            if let toastText {
                VStack {
                    CrispBanner(text: toastText, style: .success)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                    Spacer()
                }
            }
        }
        .navigationTitle(Text("Print Again"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if !hasLoaded {
                hasLoaded = true
                await prepare()
            }
        }
        .onChange(of: purchaseManager.isPro) { _, isPro in
            if isPro && quotaExceeded {
                quotaExceeded = false
                Task { await runErase() }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(contextTitle: String(localized: "Print Again is a Pro feature"), contextSubtitle: String(localized: "You've erased 3 of 3 free pages this month. Keep going with Pro."))
                .environmentObject(purchaseManager)
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .navigationDestination(isPresented: $showSavedDocument) {
            if let savedDocument {
                DocumentDetailView(document: savedDocument, initialPageIndex: 0, isModal: false)
                    .environmentObject(store)
                    .environmentObject(purchaseManager)
            }
        }
    }

    private var lockedCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Color.crispCobalt.opacity(0.12)).frame(width: 78, height: 78)
                Image(systemName: "eraser.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.crispCobalt)
            }
            Text("Print Again is a Pro feature")
                .font(.title3.bold())
                .foregroundStyle(Color.crispInk)
                .multilineTextAlignment(.center)
            Text(String(format: String(localized: "You've erased %lld of %lld free pages this month. Keep going with Pro."), CreditLedger.eraseUsedThisMonth(), freeMonthlyLimit))
                .font(.subheadline)
                .foregroundStyle(Color.crispInkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showPaywall = true
            } label: {
                Text("See Pro plans")
            }
            .buttonStyle(CrispPrimaryButtonStyle())
            .accessibilityLabel(Text("See Pro plans"))
            Button {
                showPaywall = true
            } label: {
                Text("Buy credits or go Lifetime")
            }
            .buttonStyle(CrispSecondaryButtonStyle())
            .accessibilityLabel(Text("Buy credits or go Lifetime"))
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
    }

    private var previewCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
            if let originalImage, let erasedImage {
                BeforeAfterSlider(before: originalImage, after: erasedImage, showLabels: true)
                    .aspectRatio(max(0.52, erasedImage.size.width / max(1, erasedImage.size.height)), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else if let originalImage {
                Image(uiImage: originalImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            if isProcessing {
                VStack(spacing: 10) {
                    ProgressView().controlSize(.large).tint(Color.crispCobalt)
                    Text("Erasing handwriting…")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.crispInk)
                }
                .padding(20)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
    }

    private var strengthCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("More clean")
                    .font(.headline)
                    .foregroundStyle(Color.crispInk)
                Spacer()
                Text("\(Int((strength * 100).rounded()))%")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
            }
            Slider(value: $strength, in: 0.25...1.0, step: 0.05) { editing in
                if !editing {
                    Task { await runErase() }
                }
            }
            .tint(Color.crispCobalt)
            .disabled(isProcessing)
            .accessibilityLabel(Text("More clean"))
            .accessibilityValue(Text("\(Int((strength * 100).rounded()))%"))
            Text("Drag right if faint strokes remain. Drag left to keep more of the page. Printed words and straight rules are protected.")
                .font(.caption)
                .foregroundStyle(Color.crispInkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .crispCard()
    }

    private func statsRow(_ stats: EraseResult) -> some View {
        HStack(spacing: 10) {
            statPill(title: String(localized: "Handwriting removed"), value: "\(Int((stats.erasedRatio * 100).rounded()))%")
            statPill(title: String(localized: "Printed kept"), value: "\(Int((stats.printedKeptRatio * 100).rounded()))%")
        }
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(Color.crispCobalt)
            Text(title)
                .font(.caption2)
                .foregroundStyle(Color.crispInkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                saveBlankCopy()
            } label: {
                HStack(spacing: 8) {
                    if store.isBusy { ProgressView().tint(.white) }
                    Text(store.isBusy ? String(localized: "Saving blank copy…") : String(localized: "Save as blank copy"))
                }
            }
            .buttonStyle(CrispPrimaryButtonStyle())
            .disabled(isProcessing || erasedImage == nil || store.isBusy)
            .accessibilityIdentifier("erase_save_button")
            .accessibilityLabel(Text("Save as blank copy"))
            HStack(spacing: 10) {
                Button {
                    printBlankCopy()
                } label: {
                    Label(String(localized: "Print blank copy"), systemImage: "printer")
                }
                .buttonStyle(CrispSecondaryButtonStyle())
                .disabled(isProcessing || erasedImage == nil)
                .accessibilityLabel(Text("Print blank copy"))
                Button {
                    shareBlankCopy()
                } label: {
                    Label(String(localized: "Share"), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(CrispSecondaryButtonStyle())
                .disabled(isProcessing || erasedImage == nil)
                .accessibilityLabel(Text("Share erased page"))
            }
            if !purchaseManager.isPro {
                Text(String(format: String(localized: "Free Print Again: %lld of %lld pages left this month."), max(0, freeMonthlyLimit - CreditLedger.eraseUsedThisMonth()), freeMonthlyLimit))
                    .font(.caption)
                    .foregroundStyle(Color.crispInkSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var footerNote: some View {
        Text("Your original document is never changed. Saving creates a new blank document you can print or reuse.")
            .font(.caption)
            .foregroundStyle(Color.crispInkSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 8)
    }

    private func prepare() async {
        isProcessing = true
        errorMessage = nil
        let cleanURL = VaultPaths.fileURL(docID: document.id, name: page.cleanFileName)
        let rectURL = VaultPaths.fileURL(docID: document.id, name: page.rectFileName)
        let sourceURL: URL
        if !page.rectFileName.isEmpty && FileManager.default.fileExists(atPath: rectURL.path) {
            sourceURL = rectURL
        } else {
            sourceURL = cleanURL
        }
        guard let data = try? Data(contentsOf: sourceURL), let image = UIImage(data: data), let cg = ImageCodec.cgImage(from: image) else {
            isProcessing = false
            errorMessage = String(localized: "Couldn't load this page. Please try again.")
            return
        }
        originalImage = image
        if let json = try? await FileVault.shared.read(docID: document.id, name: VaultPaths.ocrName(page.id)),
           let decoded = try? JSONDecoder().decode(OCRDocument.self, from: json), !decoded.words.isEmpty {
            ocrDocument = decoded
        } else {
            let recognized = try? await CrispOCR().recognize(cg)
            ocrDocument = recognized
        }
        if !purchaseManager.isPro && CreditLedger.eraseUsedThisMonth() >= freeMonthlyLimit {
            quotaExceeded = true
            isProcessing = false
            return
        }
        await runErase()
    }

    private func runErase() async {
        guard !quotaExceeded, let originalImage, let cg = ImageCodec.cgImage(from: originalImage) else { return }
        isProcessing = true
        errorMessage = nil
        let ocrDoc = ocrDocument ?? OCRDocument.empty
        let strengthValue = Float(strength)
        do {
            let result = try await Task.detached(priority: .userInitiated) {
                try HandwritingEraser.erase(image: cg, ocr: ocrDoc, strength: strengthValue)
            }.value
            erasedImage = UIImage(cgImage: result.erased)
            eraseStats = result
            isProcessing = false
        } catch {
            isProcessing = false
            errorMessage = String(localized: "Couldn't erase this page. Please try again.")
        }
    }

    private func consumeQuotaIfNeeded() -> Bool {
        if purchaseManager.isPro { return true }
        if hasConsumedQuota { return true }
        let used = CreditLedger.eraseUsedThisMonth()
        guard used < freeMonthlyLimit else {
            quotaExceeded = true
            return false
        }
        CreditLedger.incrementErase()
        hasConsumedQuota = true
        return true
    }

    private func saveBlankCopy() {
        guard let erasedImage, let cg = ImageCodec.cgImage(from: erasedImage) else { return }
        guard consumeQuotaIfNeeded() else {
            showPaywall = true
            return
        }
        Task {
            if let saved = await store.saveErasedCopy(from: document, page: page, erased: cg) {
                savedDocument = saved
                showSavedDocument = true
            } else {
                errorMessage = String(localized: "Couldn't save the blank copy. Please try again.")
            }
        }
    }

    private func printBlankCopy() {
        guard let erasedImage else { return }
        guard consumeQuotaIfNeeded() else {
            showPaywall = true
            return
        }
        PrintHelper.printImage(erasedImage, jobName: "\(document.title) Blank")
    }

    private func shareBlankCopy() {
        guard let erasedImage, let cg = ImageCodec.cgImage(from: erasedImage), let png = ImageCodec.pngData(cg) else { return }
        guard consumeQuotaIfNeeded() else {
            showPaywall = true
            return
        }
        Task {
            do {
                let url = try await FileVault.shared.writeTempExport(png, fileName: "\(sanitized(document.title)) Blank.png")
                shareItem = ShareItem(url: url)
            } catch {
                errorMessage = String(localized: "Couldn't prepare that page. Please try again.")
            }
        }
    }

    private func sanitized(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        let cleaned = name.components(separatedBy: invalid).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return String((cleaned.isEmpty ? "Papercrisp" : cleaned).prefix(60))
    }
}
