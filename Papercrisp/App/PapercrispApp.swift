import SwiftUI
import SwiftData

@main
struct PapercrispApp: App {
    private let container: ModelContainer
    @StateObject private var store: DocumentStore
    @StateObject private var purchaseManager = PurchaseManager.shared
    @StateObject private var settings = AppSettings.shared
    @StateObject private var router = AppRouter()

    init() {
        let container = DatabaseBootstrap.makeContainer()
        self.container = container
        _store = StateObject(wrappedValue: DocumentStore(container: container))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(purchaseManager)
                .environmentObject(settings)
                .environmentObject(router)
                .modelContainer(container)
        }
    }
}

enum DatabaseBootstrap {
    static func makeContainer() -> ModelContainer {
        let schema = Schema([Document.self, Page.self, ExtractedField.self, AIProvenance.self, ChatMessage.self, ExportRecord.self])
        let localConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [localConfig])
        } catch {
            let storeURL = URL.applicationSupportDirectory.appending(path: "default.store")
            try? FileManager.default.removeItem(at: storeURL)
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("shm"))
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("wal"))
            if let recovered = try? ModelContainer(for: schema, configurations: [localConfig]) {
                return recovered
            }
            let memoryConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            if let memory = try? ModelContainer(for: schema, configurations: [memoryConfig]) {
                return memory
            }
            preconditionFailure("Unable to initialize the local store")
        }
    }
}
