import SwiftUI

struct RecentlyDeletedView: View {
    @EnvironmentObject private var store: DocumentStore
    @State private var documents: [Document] = []
    @State private var pendingDelete: Document?
    @State private var showDeleteConfirm = false

    var body: some View {
        List {
            if documents.isEmpty {
                Section {
                    VStack(spacing: 10) {
                        Image(systemName: "trash.slash.fill")
                            .font(.largeTitle)
                            .foregroundStyle(Color.crispInkSecondary)
                        Text("No recently deleted documents")
                            .font(.headline)
                            .foregroundStyle(Color.crispInk)
                        Text("Documents you delete appear here for 30 days before they are permanently removed.")
                            .font(.subheadline)
                            .foregroundStyle(Color.crispInkSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            } else {
                Section {
                    ForEach(documents, id: \.id) { document in
                        row(document)
                    }
                } footer: {
                    Text("Deleted documents are permanently removed after 30 days. Restore any document to bring it back to your library.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.pageBackground.ignoresSafeArea())
        .navigationTitle(Text("Recently Deleted"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await store.cleanupDeleted()
            load()
        }
        .onChange(of: store.revision) { _, _ in load() }
        .confirmationDialog(Text("Delete this document permanently?"), isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            if let pendingDelete {
                Button("Delete Permanently", role: .destructive) {
                    Task {
                        await store.permanentlyDelete(pendingDelete)
                        self.pendingDelete = nil
                        load()
                    }
                }
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: {
            Text("This cannot be undone.")
        }
    }

    private func row(_ document: Document) -> some View {
        HStack(spacing: 12) {
            AsyncThumbnail(docID: document.id, fileName: document.coverFileName, maxDimension: 200, cornerRadius: 10)
                .frame(width: 48, height: 62)
            VStack(alignment: .leading, spacing: 3) {
                Text(document.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .lineLimit(2)
                if let deletedAt = document.deletedAt {
                    Text(String(format: String(localized: "Deleted %@"), deletedAt.formatted(date: .abbreviated, time: .omitted)))
                        .font(.caption)
                        .foregroundStyle(Color.crispInkSecondary)
                }
                HStack(spacing: 8) {
                    Button {
                        store.restore(document)
                        load()
                    } label: {
                        Text("Restore")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.crispCobalt)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 32)
                            .background(Color.crispCobalt.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Restore \(document.title)"))
                    Button(role: .destructive) {
                        pendingDelete = document
                        showDeleteConfirm = true
                    } label: {
                        Text("Delete Permanently")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.crispDanger)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 32)
                            .background(Color.crispDanger.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Delete \(document.title) permanently"))
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }

    private func load() {
        documents = store.deletedDocuments()
    }
}
