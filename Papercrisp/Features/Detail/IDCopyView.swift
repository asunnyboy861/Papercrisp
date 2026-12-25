import SwiftUI
import UIKit

struct IDCopyView: View {
    let document: Document
    @EnvironmentObject private var store: DocumentStore
    @Environment(\.dismiss) private var dismiss

    @State private var pages: [Page] = []
    @State private var frontIndex: Int = 0
    @State private var includeBack: Bool = true
    @State private var backIndex: Int = 1
    @State private var purpose: String = ""
    @State private var isGenerating = false
    @State private var generatedURL: URL?
    @State private var errorMessage: String?
    @State private var shareItem: ShareItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if pages.isEmpty {
                        Text("Scan or import both sides of the ID to make a one-page copy.")
                            .font(.subheadline)
                            .foregroundStyle(Color.crispInkSecondary)
                            .crispCard()
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Front side")
                                .font(.headline)
                                .foregroundStyle(Color.crispInk)
                            pageStrip(selected: $frontIndex)
                            if pages.count >= 2 {
                                Toggle(isOn: $includeBack) {
                                    Text("Add back side")
                                        .font(.headline)
                                        .foregroundStyle(Color.crispInk)
                                }
                                .tint(Color.crispCobalt)
                                if includeBack {
                                    pageStrip(selected: $backIndex)
                                }
                            } else {
                                Text("Only one page is available. Add a second page to include the back side.")
                                    .font(.caption)
                                    .foregroundStyle(Color.crispInkSecondary)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Watermark text")
                                    .font(.headline)
                                    .foregroundStyle(Color.crispInk)
                                TextField("For verification only", text: $purpose)
                                    .textInputAutocapitalization(.sentences)
                                    .padding(.horizontal, 14)
                                    .frame(minHeight: 48)
                                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
                                    .accessibilityLabel(Text("Watermark text"))
                                Text("Leave blank for a clean copy. A diagonal \"For … only\" watermark helps prevent misuse.")
                                    .font(.caption)
                                    .foregroundStyle(Color.crispInkSecondary)
                            }
                        }
                        .crispCard()
                        if let errorMessage {
                            CrispBanner(text: errorMessage, style: .error)
                        }
                        Button {
                            generate()
                        } label: {
                            HStack(spacing: 8) {
                                if isGenerating { ProgressView().tint(.white) }
                                Text(isGenerating ? String(localized: "Making ID copy…") : String(localized: "Make ID copy"))
                            }
                        }
                        .buttonStyle(CrispPrimaryButtonStyle())
                        .disabled(isGenerating)
                        .accessibilityLabel(Text("Make ID copy"))
                        if let generatedURL {
                            VStack(spacing: 10) {
                                CrispBanner(text: String(localized: "ID copy ready on one A4 page."), style: .success)
                                HStack(spacing: 10) {
                                    Button {
                                        shareItem = ShareItem(url: generatedURL)
                                    } label: {
                                        Label(String(localized: "Share"), systemImage: "square.and.arrow.up")
                                    }
                                    .buttonStyle(CrispPrimaryButtonStyle())
                                    .accessibilityLabel(Text("Share ID copy"))
                                    Button {
                                        if let data = try? Data(contentsOf: generatedURL) {
                                            PrintHelper.printPDF(data, jobName: document.title)
                                        }
                                    } label: {
                                        Label(String(localized: "Print"), systemImage: "printer")
                                    }
                                    .buttonStyle(CrispSecondaryButtonStyle())
                                    .accessibilityLabel(Text("Print ID copy"))
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.pageBackground.ignoresSafeArea())
            .navigationTitle(Text("ID Copy"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.url])
            }
            .task {
                pages = store.pages(for: document)
                frontIndex = 0
                backIndex = pages.count >= 2 ? 1 : 0
                includeBack = pages.count >= 2
            }
        }
    }

    private func pageStrip(selected: Binding<Int>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                    Button {
                        selected.wrappedValue = index
                    } label: {
                        AsyncThumbnail(docID: document.id, fileName: page.cleanFileName, maxDimension: 220, cornerRadius: 10)
                            .frame(width: 64, height: 84)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(selected.wrappedValue == index ? Color.crispCobalt : Color.crispHairline, lineWidth: selected.wrappedValue == index ? 3 : 1)
                            )
                            .overlay(alignment: .topLeading) {
                                Text("\(index + 1)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 20, height: 20)
                                    .background(Color.crispInk.opacity(0.75), in: Circle())
                                    .padding(4)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Page \(index + 1)"))
                    .accessibilityAddTraits(selected.wrappedValue == index ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func generate() {
        errorMessage = nil
        generatedURL = nil
        let safeFront = min(max(0, frontIndex), max(0, pages.count - 1))
        let safeBack: Int? = (includeBack && pages.count >= 2) ? min(max(0, backIndex), pages.count - 1) : nil
        isGenerating = true
        Task {
            do {
                let data = try await store.makeIDCopyPDF(for: document, purpose: purpose, frontIndex: safeFront, backIndex: safeBack)
                let url = try await FileVault.shared.writeTempExport(data, fileName: "ID Copy.pdf")
                await MainActor.run {
                    isGenerating = false
                    generatedURL = url
                }
            } catch {
                await MainActor.run {
                    isGenerating = false
                    errorMessage = String(localized: "Couldn't make the ID copy. Please try again.")
                }
            }
        }
    }
}
