import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct ScannerView: View {
    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var router: AppRouter
    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var capture = CaptureController()
    @StateObject private var viewModel = ScanViewModel()

    @State private var showSettings = false
    @State private var showPhotoPicker = false
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var showHint = true

    private var cameraLive: Bool {
        capture.cameraAvailable && capture.isAuthorized
    }

    var body: some View {
        ZStack {
            (cameraLive ? Color.black : Theme.pageBackground).ignoresSafeArea()
            if cameraLive {
                CameraPreview(session: capture.session)
                    .ignoresSafeArea()
                quadOverlay
                    .ignoresSafeArea()
                LinearGradient(colors: [Color.black.opacity(0.5), Color.clear, Color.black.opacity(0.72)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            } else {
                fallbackContent
            }
            VStack(spacing: 0) {
                topBar
                if cameraLive {
                    Spacer()
                    if showHint {
                        Text("Point at any page. We never upload.")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.48), in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                            .transition(.opacity)
                    }
                    stabilityIndicator
                    Spacer()
                    bottomPanel
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            if viewModel.isProcessing {
                VStack {
                    processingPill
                    Spacer()
                }
                .padding(.top, 68)
                .allowsHitTesting(false)
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotos, maxSelectionCount: 20, matching: .images)
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.pdf, .image], allowsMultipleSelection: true) { result in
            handleFileImport(result)
        }
        .onChange(of: selectedPhotos) { _, items in
            loadSelectedPhotos(items)
        }
        .onChange(of: capture.isAuthorized) { _, authorized in
            if authorized { capture.start() } else { capture.stop() }
        }
        .onChange(of: settings.autoShutter) { _, enabled in
            capture.setAutoShutter(enabled)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await capture.requestAccessAndConfigure() }
            } else if phase == .background {
                capture.stop()
            }
        }
        .task {
            DocumentStoreProvider.shared = store
            capture.setAutoShutter(settings.autoShutter)
            capture.onCapture = { image in
                Task { @MainActor in
                    viewModel.handleCaptured(image)
                }
            }
            await capture.requestAccessAndConfigure()
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            withAnimation(.easeOut(duration: 0.3)) { showHint = false }
        }
        .onDisappear {
            capture.stop()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(purchaseManager)
                .environmentObject(store)
                .environmentObject(settings)
        }
        .sheet(item: $viewModel.shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .fullScreenCover(item: $viewModel.presentedDetail, onDismiss: {
            viewModel.handleDetailDismiss()
        }) { presented in
            if let document = store.document(id: presented.id) {
                NavigationStack {
                    DocumentDetailView(document: document, initialPageIndex: 0, isModal: true)
                        .environmentObject(store)
                        .environmentObject(purchaseManager)
                        .environmentObject(router)
                        .environmentObject(settings)
                }
            }
        }
        .fullScreenCover(item: $viewModel.presentedReceipt, onDismiss: {
            viewModel.handleReceiptDismiss()
        }) { presented in
            if let document = store.document(id: presented.id) {
                NavigationStack {
                    ReceiptReviewView(document: document, isModal: true)
                        .environmentObject(store)
                        .environmentObject(purchaseManager)
                        .environmentObject(settings)
                }
            }
        }
        .alert(Text("Something went wrong"), isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(Text("Already scanned?"), isPresented: Binding(get: {
            store.duplicateNotice != nil && viewModel.presentedDetail == nil && viewModel.presentedReceipt == nil
        }, set: { if !$0 { store.duplicateNotice = nil } })) {
            Button("OK") { store.duplicateNotice = nil }
        } message: {
            Text(store.duplicateNotice ?? "")
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            ScannerCircleButton(systemName: "gearshape.fill", label: String(localized: "Settings")) {
                showSettings = true
            }
            Spacer()
            if cameraLive {
                ScannerCircleButton(systemName: capture.flashOn ? "bolt.fill" : "bolt.slash.fill", label: capture.flashOn ? String(localized: "Turn flash off") : String(localized: "Turn flash on"), active: capture.flashOn) {
                    capture.toggleTorch()
                }
                ScannerCircleButton(systemName: "photo.on.rectangle", label: String(localized: "Import from Photos")) {
                    showPhotoPicker = true
                }
                ScannerCircleButton(systemName: "doc.badge.plus", label: String(localized: "Import PDF")) {
                    showFileImporter = true
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var quadOverlay: some View {
        GeometryReader { geo in
            if capture.quad.count == 4 {
                let points = capture.quad.map { CGPoint(x: $0.x * geo.size.width, y: (1 - $0.y) * geo.size.height) }
                ZStack {
                    Path { path in
                        path.move(to: points[0])
                        path.addLine(to: points[1])
                        path.addLine(to: points[2])
                        path.addLine(to: points[3])
                        path.closeSubpath()
                    }
                    .fill(Color.white.opacity(0.06))
                    Path { path in
                        path.move(to: points[0])
                        path.addLine(to: points[1])
                        path.addLine(to: points[2])
                        path.addLine(to: points[3])
                        path.closeSubpath()
                    }
                    .stroke(capture.isStable ? Color.crispSuccess : Color.crispCobalt, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(capture.isStable ? Color.crispSuccess : Color.crispCobalt)
                            .frame(width: 10, height: 10)
                            .position(points[index])
                    }
                }
                .animation(.easeOut(duration: 0.12), value: capture.isStable)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var stabilityIndicator: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.25), lineWidth: 3)
                    .frame(width: 26, height: 26)
                Circle()
                    .trim(from: 0, to: max(0.02, capture.stability))
                    .stroke(capture.isStable ? Color.crispSuccess : Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 26, height: 26)
                    .rotationEffect(.degrees(-90))
                Circle()
                    .fill(capture.isStable ? Color.crispSuccess : Color.white)
                    .frame(width: 8, height: 8)
            }
            Text(capture.isStable ? String(localized: "Ready") : String(localized: "Hold steady"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.42), in: Capsule())
        .opacity(capture.quad.isEmpty ? 0 : 1)
        .animation(.easeOut(duration: 0.2), value: capture.quad.isEmpty)
        .accessibilityLabel(Text(capture.isStable ? "Ready to capture" : "Hold steady"))
    }

    private var bottomPanel: some View {
        VStack(spacing: 10) {
            if let draftID = viewModel.draftID {
                draftBar(draftID: draftID)
            }
            modePicker
            controlsRow
            togglesRow
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func draftBar(draftID: UUID) -> some View {
        HStack(spacing: 10) {
            AsyncThumbnail(docID: draftID, fileName: viewModel.draftCoverFileName, maxDimension: 160, cornerRadius: 8)
                .frame(width: 40, height: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.draftTitle.isEmpty ? String(localized: "Scanning…") : viewModel.draftTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .lineLimit(1)
                Text(String(format: String(localized: "Pages: %lld · Filed under %@"), viewModel.draftPageCount, viewModel.draftFolder.displayName))
                    .font(.caption2)
                    .foregroundStyle(Color.crispInkSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Button {
                viewModel.openDraft()
            } label: {
                Text("Open")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 34)
                    .background(Color.crispCobalt.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Open scanned document"))
            Button {
                viewModel.shareDraftPDF()
            } label: {
                Text("PDF")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 34)
                    .background(Color.crispCobalt.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Share PDF"))
        }
        .padding(10)
        .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.4), lineWidth: 1))
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.easeOut(duration: 0.25), value: viewModel.draftID)
    }

    private var modePicker: some View {
        HStack(spacing: 0) {
            ForEach(ScanMode.allCases) { item in
                Button {
                    viewModel.setMode(item)
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(viewModel.mode == item ? Color.white : Color.crispInk)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(viewModel.mode == item ? Color.crispCobalt : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(item.title))
                .accessibilityAddTraits(viewModel.mode == item ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.92), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
    }

    private var controlsRow: some View {
        HStack {
            ScannerRoundControl(systemName: "photo.on.rectangle", label: String(localized: "Import from Photos")) {
                showPhotoPicker = true
            }
            Spacer()
            Button {
                capture.captureNow()
            } label: {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.95), lineWidth: 4)
                        .frame(width: 78, height: 78)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 64, height: 64)
                    Circle()
                        .fill(Color.crispCobalt)
                        .frame(width: 54, height: 54)
                    Image(systemName: capture.isStable ? "camera.fill" : "camera")
                        .font(.title3)
                        .foregroundStyle(.white)
                }
                .scaleEffect(capture.isCapturing ? 0.94 : 1)
                .animation(.easeOut(duration: 0.12), value: capture.isCapturing)
            }
            .buttonStyle(.plain)
            .disabled(capture.isCapturing)
            .accessibilityLabel(Text(capture.autoShutter ? "Scan page. Auto shutter is on." : "Scan page"))
            .accessibilityHint(Text("Captures the page in view"))
            Spacer()
            ScannerRoundControl(systemName: viewModel.draftPageCount > 0 ? "checkmark" : "checkmark", label: String(localized: "Done"), enabled: viewModel.draftPageCount > 0) {
                viewModel.finishDraft()
            }
        }
        .padding(.horizontal, 8)
    }

    private var togglesRow: some View {
        HStack(spacing: 10) {
            ScannerTogglePill(title: String(localized: "Auto shutter"), isOn: Binding(get: { capture.autoShutter }, set: { newValue in
                capture.setAutoShutter(newValue)
                settings.autoShutter = newValue
            }))
            ScannerTogglePill(title: String(localized: "Continuous"), isOn: $settings.continuousScan)
        }
    }

    private var processingPill: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
                .tint(.white)
            Text(viewModel.processingCount > 1 ? String(format: String(localized: "Crisping pages: %lld"), viewModel.processingCount) : String(localized: "Crisping page…"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(Color.black.opacity(0.68), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(viewModel.processingCount > 1 ? String(format: String(localized: "Crisping pages: %lld"), viewModel.processingCount) : String(localized: "Crisping page…")))
    }

    private var fallbackContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                Spacer(minLength: 54)
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.crispCobalt.opacity(0.12))
                            .frame(width: 92, height: 92)
                        Image(systemName: capture.permissionDenied ? "camera.badge.ellipsis" : "doc.viewfinder")
                            .font(.system(size: 42, weight: .semibold))
                            .foregroundStyle(Color.crispCobalt)
                    }
                    Text(capture.permissionDenied ? String(localized: "Camera is off") : String(localized: "Import a page to get started"))
                        .font(.title2.bold())
                        .foregroundStyle(Color.crispInk)
                        .multilineTextAlignment(.center)
                    Text(capture.permissionDenied ? String(localized: "Camera is off. Turn it on in Settings, or import from Photos.") : String(localized: "Point at any page. We never upload. On this device, import photos or a PDF and Papercrisp will crop, clean, and read it."))
                        .font(.subheadline)
                        .foregroundStyle(Color.crispInkSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    modePicker
                        .padding(.top, 4)
                    VStack(spacing: 10) {
                        Button {
                            showPhotoPicker = true
                        } label: {
                            Label(String(localized: "Import Photos"), systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(CrispPrimaryButtonStyle())
                        .accessibilityLabel(Text("Import Photos"))
                        Button {
                            showFileImporter = true
                        } label: {
                            Label(String(localized: "Import PDF"), systemImage: "doc.badge.plus")
                        }
                        .buttonStyle(CrispSecondaryButtonStyle())
                        .accessibilityLabel(Text("Import PDF"))
                        if capture.permissionDenied {
                            Button {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Text("Open Settings")
                            }
                            .buttonStyle(CrispSecondaryButtonStyle())
                            .accessibilityLabel(Text("Open Settings"))
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 460)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.05), radius: 18, x: 0, y: 8)
                .padding(.horizontal, 20)
                if let draftID = viewModel.draftID {
                    draftBar(draftID: draftID)
                        .frame(maxWidth: 460)
                        .padding(.horizontal, 20)
                }
                Text("No watermark. No ads. No account.")
                    .font(.caption)
                    .foregroundStyle(Color.crispInkSecondary)
                Spacer(minLength: 24)
            }
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func loadSelectedPhotos(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        Task {
            var images: [UIImage] = []
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    images.append(image)
                }
            }
            selectedPhotos = []
            if !images.isEmpty {
                await viewModel.importImages(images, source: .photo)
            }
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard !urls.isEmpty else { return }
            Task {
                var images: [UIImage] = []
                for url in urls {
                    let didStart = url.startAccessingSecurityScopedResource()
                    defer { if didStart { url.stopAccessingSecurityScopedResource() } }
                    if url.pathExtension.lowercased() == "pdf" {
                        let rendered = await Task.detached(priority: .userInitiated) { PDFPageRenderer.render(url: url) }.value
                        images.append(contentsOf: rendered)
                    } else if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
                        images.append(image)
                    }
                }
                if images.isEmpty {
                    viewModel.errorMessage = String(localized: "Couldn't open that file. Try another one.")
                } else {
                    await viewModel.importImages(images, source: .photo)
                }
            }
        case .failure:
            viewModel.errorMessage = String(localized: "Couldn't open that file. Try another one.")
        }
    }
}

struct ScannerCircleButton: View {
    let systemName: String
    let label: String
    var active: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(active ? Color.white : Color.crispInk)
                .frame(width: 44, height: 44)
                .background(active ? Color.crispCobalt : Color.white.opacity(0.92), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.16), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

struct ScannerRoundControl: View {
    let systemName: String
    let label: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(enabled ? Color.crispInk : Color.crispInkSecondary.opacity(0.6))
                .frame(width: 48, height: 48)
                .background(Color.white.opacity(enabled ? 0.94 : 0.55), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(Text(label))
    }
}

struct ScannerTogglePill: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.caption)
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(isOn ? Color.white : Color.white.opacity(0.78))
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(isOn ? Color.crispCobalt.opacity(0.95) : Color.black.opacity(0.38), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(isOn ? "On" : "Off"))
    }
}
