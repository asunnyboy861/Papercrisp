import Foundation
import SwiftUI

enum AppTab: Hashable {
    case scan, library, ask
}

@MainActor
final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .scan
    @Published var pendingAskDocumentID: UUID?

    func openAsk(for document: Document) {
        pendingAskDocumentID = document.id
        selectedTab = .ask
    }
}
