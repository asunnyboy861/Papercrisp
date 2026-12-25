import SwiftUI
import SwiftData

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct LibraryView: View {
    var onOpenScanner: () -> Void = {}

    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @Query(sort: \Document.updatedAt, order: .reverse) private var allDocuments: [Document]

    @State private var searchText = ""
    @State private var selectedFolder: FolderKind?
    @State private var shareItem: ShareItem?
    @State private var errorMessage: String?
    @State private var mergeSource: Document?
    @State private var showMergePicker = false
    @State private var mergedDocument: Document?
    @State private var mergedDetailPresented = false

    private var documents: [Document] {
        allDocuments.filter { $0.deletedAt == nil }
    }

    private var filteredDocuments: [Document] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return documents.filter { document in
            if let selectedFolder, document.folder != selectedFolder { return false }
            if query.isEmpty { return true }
            if document.title.lowercased().contains(query) { return true }
            if document.ocrText.lowercased().contains(query) { return true }
            if document.tags.contains(where: { $0.lowercased().contains(query) }) { return true }
            if document.folder.displayName.lowercased().contains(query) { return true }
            if document.summary.lowercased().contains(query) { return true }
            return false
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pageBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    searchBar
                    folderChips
                    if documents.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                icon: "doc.viewfinder",
                                title: String(localized: "Your crisp pages live here"),
                                message: String(localized: "Scan with the camera or import photos and PDFs. Every page is cropped, cleaned, searchable, and named for you."),
                                primaryTitle: String(localized: "Open Scanner"),
                                primaryAction: onOpenScanner
                            )
                            .padding(20)
                            .frame(maxWidth: 620)
                            .frame(maxWidth: .infinity)
                        }
                    } else if filteredDocuments.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                icon: "magnifyingglass",
                                title: String(localized: "No matching documents"),
                                message: String(localized: "Try a different search term or folder."),
                                primaryTitle: String(localized: "Clear filters"),
                                primaryAction: {
                                    searchText = ""
                                    selectedFolder = nil
                                }
                            )
                            .padding(20)
                            .frame(maxWidth: 620)
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        documentList
                    }
                }
                if store.isBusy {
                    LoadingOverlay(text: store.busyStatus.isEmpty ? String(localized: "Working…") : store.busyStatus)
                }
            }
            .navigationTitle(Text("Library"))
            .navigationBarTitleDisplayMode(.large)
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.url])
            }
            .sheet(isPresented: $showMergePicker) {
                if let mergeSource {
                    MergePickerView(source: mergeSource, candidates: documents.filter { $0.id != mergeSource.id }) { target in
                        showMergePicker = false
                        Task {
                            if let merged = await store.merge([mergeSource, target]) {
                                mergedDocument = merged
                                mergedDetailPresented = true
                            }
                        }
                    }
                    .environmentObject(store)
                }
            }
            .navigationDestination(isPresented: $mergedDetailPresented) {
                if let mergedDocument {
                    DocumentDetailView(document: mergedDocument, initialPageIndex: 0)
                        .environmentObject(store)
                        .environmentObject(purchaseManager)
                }
            }
            .alert(Text("Couldn't export"), isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.crispInkSecondary)
            TextField("Search titles, text, tags", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityLabel(Text("Search documents"))
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.crispInkSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear search"))
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 46)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }

    private var folderChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    selectedFolder = nil
                } label: {
                    Text("All")
                        .crispChip(selected: selectedFolder == nil)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("All folders"))
                .accessibilityAddTraits(selectedFolder == nil ? .isSelected : [])
                ForEach(FolderKind.allCases.filter { $0 != .inbox && $0 != .other }) { folder in
                    Button {
                        selectedFolder = folder
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: folder.systemImage)
                                .font(.caption2)
                            Text(folder.displayName)
                        }
                        .crispChip(selected: selectedFolder == folder)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(folder.displayName))
                    .accessibilityAddTraits(selectedFolder == folder ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    private var documentList: some View {
        List {
            ForEach(filteredDocuments, id: \.id) { document in
                documentRow(document)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.softDelete(document)
                        } label: {
                            Label(String(localized: "Delete"), systemImage: "trash")
                        }
                        .accessibilityLabel(Text("Delete \(document.title)"))
                        Button {
                            sharePDF(document)
                        } label: {
                            Label(String(localized: "Share"), systemImage: "square.and.arrow.up")
                        }
                        .tint(Color.crispCobalt)
                    }
                    .contextMenu {
                        Button {
                            store.toggleFavorite(document)
                        } label: {
                            Label(document.isFavorite ? String(localized: "Unfavorite") : String(localized: "Favorite"), systemImage: document.isFavorite ? "star.slash" : "star")
                        }
                        Menu {
                            ForEach(FolderKind.allCases) { folder in
                                Button(folder.displayName) {
                                    store.move(document, to: folder)
                                }
                            }
                        } label: {
                            Label(String(localized: "Move to folder"), systemImage: "folder")
                        }
                        Button {
                            mergeSource = document
                            showMergePicker = true
                        } label: {
                            Label(String(localized: "Merge with…"), systemImage: "arrow.triangle.merge")
                        }
                        Button {
                            sharePDF(document)
                        } label: {
                            Label(String(localized: "Share PDF"), systemImage: "doc.richtext")
                        }
                        Divider()
                        Button(role: .destructive) {
                            store.softDelete(document)
                        } label: {
                            Label(String(localized: "Delete"), systemImage: "trash")
                        }
                    }
            }
            .onDelete { offsets in
                for index in offsets {
                    let document = filteredDocuments[index]
                    store.softDelete(document)
                }
            }
            Color.clear.frame(height: 12).listRowBackground(Color.clear).listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.clear)
    }

    private func documentRow(_ document: Document) -> some View {
        HStack(spacing: 12) {
            NavigationLink {
                DocumentDetailView(document: document, initialPageIndex: 0)
                    .environmentObject(store)
                    .environmentObject(purchaseManager)
            } label: {
                HStack(spacing: 12) {
                    AsyncThumbnail(docID: document.id, fileName: document.coverFileName, maxDimension: 320, cornerRadius: 12)
                        .frame(width: 66, height: 86)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(document.title.isEmpty ? String(localized: "Untitled scan") : document.title)
                            .font(.headline)
                            .foregroundStyle(Color.crispInk)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        HStack(spacing: 5) {
                            Image(systemName: document.folder.systemImage)
                                .font(.caption2)
                            Text(document.folder.displayName)
                            Text("·")
                            Text(document.updatedAt.formatted(date: .abbreviated, time: .omitted))
                        }
                        .font(.caption)
                        .foregroundStyle(Color.crispInkSecondary)
                        .lineLimit(1)
                        HStack(spacing: 6) {
                            Text(String(format: String(localized: "Pages: %lld"), document.pageCount))
                                .font(.caption2)
                                .foregroundStyle(Color.crispInkSecondary)
                            ForEach(document.tags.prefix(2), id: \.self) { tag in
                                Text(tag)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Color.crispCobalt)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.crispCobalt.opacity(0.1), in: Capsule())
                                    .lineLimit(1)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button {
                store.toggleFavorite(document)
            } label: {
                Image(systemName: document.isFavorite ? "star.fill" : "star")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(document.isFavorite ? Color.crispSignal : Color.crispInkSecondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(document.isFavorite ? "Remove from favorites" : "Add to favorites"))
        }
        .padding(12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
    }

    private func sharePDF(_ document: Document) {
        Task {
            do {
                let url = try await store.exportPDF(for: document, quality: .high, paper: .a4)
                shareItem = ShareItem(url: url)
            } catch {
                errorMessage = String(localized: "Something went wrong. Please try again.")
            }
        }
    }
}

struct MergePickerView: View {
    let source: Document
    let candidates: [Document]
    let onSelect: (Document) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        AsyncThumbnail(docID: source.id, fileName: source.coverFileName, maxDimension: 160, cornerRadius: 8)
                            .frame(width: 40, height: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(source.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.crispInk)
                            Text("Pages from this document come first")
                                .font(.caption)
                                .foregroundStyle(Color.crispInkSecondary)
                        }
                    }
                } header: {
                    Text("Merge")
                }
                Section {
                    if candidates.isEmpty {
                        Text("Scan or import another document to merge with this one.")
                            .font(.subheadline)
                            .foregroundStyle(Color.crispInkSecondary)
                    } else {
                        ForEach(candidates, id: \.id) { candidate in
                            Button {
                                onSelect(candidate)
                            } label: {
                                HStack(spacing: 12) {
                                    AsyncThumbnail(docID: candidate.id, fileName: candidate.coverFileName, maxDimension: 160, cornerRadius: 8)
                                        .frame(width: 40, height: 52)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(candidate.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Color.crispInk)
                                            .lineLimit(2)
                                        Text("\(candidate.folder.displayName) · Pages: \(candidate.pageCount)")
                                            .font(.caption)
                                            .foregroundStyle(Color.crispInkSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(Color.crispCobalt)
                                }
                                .frame(minHeight: 54)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Merge with \(candidate.title)"))
                        }
                    }
                } footer: {
                    Text("The merged document is created as a new copy. Both originals move to Recently Deleted for 30 days.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.pageBackground.ignoresSafeArea())
            .navigationTitle(Text("Merge with…"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
