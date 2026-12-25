import SwiftUI
import SwiftData

struct PageOrganizerView: View {
    let document: Document
    @EnvironmentObject private var store: DocumentStore
    @Environment(\.dismiss) private var dismiss

    @State private var pages: [Page] = []
    @State private var deleteCandidate: Page?
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            Theme.pageBackground.ignoresSafeArea()
            if pages.isEmpty {
                EmptyStateView(icon: "doc.text", title: String(localized: "No pages left"), message: String(localized: "Scan or import pages to organize this document."))
                    .padding(20)
            } else {
                List {
                    Section {
                        ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                            row(page, index: index)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                        }
                    } footer: {
                        Text("Move pages up or down, rotate sideways scans, or remove pages you don't need. Changes save automatically.")
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            if store.isBusy {
                LoadingOverlay(text: store.busyStatus.isEmpty ? String(localized: "Working…") : store.busyStatus)
            }
        }
        .navigationTitle(Text("Organize pages"))
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
        .onChange(of: store.revision) { _, _ in load() }
        .confirmationDialog(Text("Delete this page?"), isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            if let deleteCandidate {
                Button("Delete page", role: .destructive) {
                    let target = deleteCandidate
                    self.deleteCandidate = nil
                    Task {
                        await store.deletePage(target, from: document)
                        load()
                        if pages.isEmpty { dismiss() }
                    }
                }
            }
            Button("Cancel", role: .cancel) { deleteCandidate = nil }
        } message: {
            Text("This removes the page from this document.")
        }
    }

    private func row(_ page: Page, index: Int) -> some View {
        HStack(spacing: 12) {
            AsyncThumbnail(docID: document.id, fileName: page.cleanFileName, maxDimension: 220, cornerRadius: 10)
                .frame(width: 54, height: 70)
            VStack(alignment: .leading, spacing: 3) {
                Text(String(format: String(localized: "Page %lld"), index + 1))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                Text(page.preset.displayName)
                    .font(.caption)
                    .foregroundStyle(Color.crispInkSecondary)
                if page.rotation != 0 {
                    Text(String(format: String(localized: "Rotated: %lld°"), (page.rotation % 4) * 90))
                        .font(.caption2)
                        .foregroundStyle(Color.crispInkSecondary)
                }
            }
            Spacer(minLength: 4)
            HStack(spacing: 2) {
                IconOnlyButton(systemName: "arrow.up", label: String(localized: "Move page up"), enabled: index > 0) {
                    move(index: index, offset: -1)
                }
                IconOnlyButton(systemName: "arrow.down", label: String(localized: "Move page down"), enabled: index < pages.count - 1) {
                    move(index: index, offset: 1)
                }
                IconOnlyButton(systemName: "rotate.right", label: String(localized: "Rotate page"), enabled: true) {
                    Task { await store.rotatePage(page, in: document); load() }
                }
                IconOnlyButton(systemName: "trash", label: String(localized: "Delete page"), enabled: true, tint: .crispDanger) {
                    deleteCandidate = page
                    showDeleteConfirm = true
                }
            }
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
    }

    private func load() {
        pages = store.pages(for: document)
    }

    private func move(index: Int, offset: Int) {
        let target = index + offset
        guard target >= 0, target < pages.count else { return }
        var updated = pages
        updated.swapAt(index, target)
        pages = updated
        store.reorderPages(document, pages: updated)
    }
}

struct IconOnlyButton: View {
    let systemName: String
    let label: String
    var enabled: Bool = true
    var tint: Color = .crispCobalt
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(enabled ? tint : Color.crispInkSecondary.opacity(0.35))
                .frame(width: 34, height: 34)
                .background((enabled ? tint : Color.crispInkSecondary).opacity(0.08), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(Text(label))
    }
}
