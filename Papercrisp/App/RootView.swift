import SwiftUI
import SwiftData

struct RootView: View {
    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var router: AppRouter
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $router.selectedTab) {
            ScannerView()
                .tabItem {
                    Label(String(localized: "Scan"), systemImage: "doc.viewfinder")
                }
                .tag(AppTab.scan)
            LibraryView(onOpenScanner: { router.selectedTab = .scan })
                .tabItem {
                    Label(String(localized: "Library"), systemImage: "square.stack.3d.up.fill")
                }
                .tag(AppTab.library)
            AskView()
                .tabItem {
                    Label(String(localized: "Ask"), systemImage: "sparkles")
                }
                .tag(AppTab.ask)
        }
        .tint(Color.crispCobalt)
        .preferredColorScheme(settings.colorScheme)
        .onReceive(NotificationCenter.default.publisher(for: .papercrispProvenanceNeeded)) { notification in
            handleProvenance(notification)
        }
        .task {
            await store.cleanupDeleted()
            await purchaseManager.refreshAll()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await purchaseManager.refreshAll() }
            }
        }
    }

    private func handleProvenance(_ notification: Notification) {
        guard let info = notification.userInfo,
              let task = info["task"] as? String,
              let engineRaw = info["engine"] as? String,
              let documentID = info["documentID"] as? UUID else { return }
        let engine = EngineTag(rawValue: engineRaw) ?? .glm
        store.logProvenance(
            documentID: documentID,
            task: task,
            engine: engine,
            model: info["model"] as? String ?? "",
            tokensIn: info["tokensIn"] as? Int ?? 0,
            tokensOut: info["tokensOut"] as? Int ?? 0,
            creditCost: info["cost"] as? Int ?? 0,
            status: info["status"] as? String ?? "ok",
            note: info["note"] as? String ?? ""
        )
    }
}
