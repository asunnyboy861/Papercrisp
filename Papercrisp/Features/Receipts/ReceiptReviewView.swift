import SwiftUI
import UIKit

struct ReceiptReviewView: View {
    let document: Document
    var isModal: Bool = false

    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    @State private var rows: [ReceiptRow] = []
    @State private var isLoading = true
    @State private var showPaywall = false
    @State private var shareItem: ShareItem?
    @State private var errorMessage: String?
    @State private var exportFormat: String = "csv"

    private var totalSum: Double {
        rows.compactMap { Double($0.total.replacingOccurrences(of: "$", with: "").replacingOccurrences(of: ",", with: "")) }.reduce(0, +)
    }

    private var freeExportAllowed: Bool {
        rows.count <= 1 && CreditLedger.receiptUsedToday() == 0
    }

    var body: some View {
        ZStack {
            Theme.pageBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    headerCard
                    if isLoading {
                        VStack(spacing: 10) {
                            ProgressView().tint(Color.crispCobalt)
                            Text("Reading receipts…")
                                .font(.subheadline)
                                .foregroundStyle(Color.crispInkSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(28)
                        .crispCard()
                    } else if rows.isEmpty {
                        EmptyStateView(icon: "receipt", title: String(localized: "No receipts found"), message: String(localized: "Scan or import receipt pages to extract merchant, date, total, tax, and category."))
                    } else {
                        ForEach($rows) { $row in
                            receiptCard(row: $row)
                        }
                    }
                    if let errorMessage {
                        CrispBanner(text: errorMessage, style: .error)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            if store.isBusy {
                LoadingOverlay(text: store.busyStatus.isEmpty ? String(localized: "Working…") : store.busyStatus)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !isLoading && !rows.isEmpty {
                bottomExportBar
            }
        }
        .navigationTitle(Text("Receipts"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isModal {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .accessibilityLabel(Text("Close"))
                }
            }
        }
        .task {
            isLoading = true
            rows = await store.parseReceipts(for: document)
            isLoading = false
        }
        .onDisappear {
            if !rows.isEmpty {
                store.saveReceiptRows(rows, for: document)
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(contextTitle: String(localized: "Receipts to spreadsheet with Pro"), contextSubtitle: String(localized: "Free includes one receipt per day as CSV. Pro exports unlimited receipts, batches up to 25, and XLSX."))
                .environmentObject(purchaseManager)
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "tablecells.fill")
                    .font(.title3)
                    .foregroundStyle(Color.crispCobalt)
                    .frame(width: 42, height: 42)
                    .background(Color.crispCobalt.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(document.title)
                        .font(.headline)
                        .foregroundStyle(Color.crispInk)
                        .lineLimit(2)
                    Text(String(format: String(localized: "Receipts found: %lld"), rows.count))
                        .font(.caption)
                        .foregroundStyle(Color.crispInkSecondary)
                }
                Spacer(minLength: 0)
                if totalSum > 0 {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(String(format: "$%.2f", totalSum))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(Color.crispInk)
                        Text("Total")
                            .font(.caption2)
                            .foregroundStyle(Color.crispInkSecondary)
                    }
                }
            }
            Text("Check each field, tap a value to fix it, then export. Edits are saved to this document.")
                .font(.caption)
                .foregroundStyle(Color.crispInkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .crispCard()
    }

    private func receiptCard(row: Binding<ReceiptRow>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(format: String(localized: "Receipt %lld"), row.wrappedValue.pageIndex))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                Spacer()
                Text(String(format: String(localized: "Page %lld"), row.wrappedValue.pageIndex))
                    .font(.caption)
                    .foregroundStyle(Color.crispInkSecondary)
            }
            labeledField(label: String(localized: "Merchant"), placeholder: String(localized: "Store or business name")) {
                TextField("Store or business name", text: row.merchant)
                    .textInputAutocapitalization(.words)
                    .accessibilityLabel(Text("Merchant"))
            }
            HStack(spacing: 10) {
                labeledField(label: String(localized: "Date"), placeholder: "YYYY-MM-DD") {
                    TextField("YYYY-MM-DD", text: row.date)
                        .keyboardType(.numbersAndPunctuation)
                        .accessibilityLabel(Text("Date"))
                }
                labeledField(label: String(localized: "Category"), placeholder: "") {
                    Picker(selection: row.category) {
                        ForEach(ReceiptCategory.allCases) { category in
                            Text(category.displayName).tag(category.rawValue)
                        }
                    } label: {
                        Text(ReceiptCategory(rawValue: row.wrappedValue.category)?.displayName ?? row.wrappedValue.category)
                            .foregroundStyle(Color.crispInk)
                    }
                    .pickerStyle(.menu)
                    .accessibilityLabel(Text("Category"))
                }
            }
            HStack(spacing: 10) {
                labeledField(label: String(localized: "Total"), placeholder: "0.00") {
                    TextField("0.00", text: row.total)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.leading)
                        .accessibilityLabel(Text("Total"))
                }
                labeledField(label: String(localized: "Tax"), placeholder: "0.00") {
                    TextField("0.00", text: row.tax)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.leading)
                        .accessibilityLabel(Text("Tax"))
                }
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
    }

    private func labeledField<Content: View>(label: String, placeholder: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.crispInkSecondary)
            content()
                .font(.subheadline)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .background(Color.crispPaper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        }
    }

    private var bottomExportBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    export("csv")
                } label: {
                    Label(String(localized: "Export CSV"), systemImage: "tablecells")
                }
                .buttonStyle(CrispPrimaryButtonStyle())
                .accessibilityIdentifier("receipts_export_csv")
                .accessibilityLabel(Text("Export CSV"))
                Button {
                    export("xlsx")
                } label: {
                    Label(String(localized: "Export XLSX"), systemImage: "doc.richtext")
                }
                .buttonStyle(CrispSecondaryButtonStyle())
                .accessibilityIdentifier("receipts_export_xlsx")
                .accessibilityLabel(Text("Export XLSX"))
            }
            if !purchaseManager.isPro {
                Button {
                    if !freeExportAllowed { showPaywall = true }
                } label: {
                    Text(freeExportAllowed ? String(localized: "Free: 1 receipt per day as CSV. Pro adds unlimited receipts, batches up to 25, and XLSX.") : String(localized: "This export needs Pro: free includes one receipt per day as CSV."))
                        .font(.caption2)
                        .foregroundStyle(Color.crispInkSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(.plain)
                .disabled(freeExportAllowed)
                .accessibilityLabel(Text(freeExportAllowed ? "Free plan: one receipt per day as CSV" : "See Pro plans"))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.crispHairline).frame(height: 1)
        }
    }

    private func export(_ format: String) {
        errorMessage = nil
        exportFormat = format
        if !purchaseManager.isPro {
            if format == "xlsx" || rows.count > 1 || CreditLedger.receiptUsedToday() >= 1 {
                showPaywall = true
                return
            }
            CreditLedger.incrementReceipt()
        }
        store.saveReceiptRows(rows, for: document)
        Task {
            do {
                let url = try await store.exportReceipts(rows: rows, format: format)
                shareItem = ShareItem(url: url)
            } catch {
                errorMessage = String(localized: "Couldn't export receipts. Please try again.")
            }
        }
    }
}
