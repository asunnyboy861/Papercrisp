import Foundation
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    private let defaults = UserDefaults.standard

    @Published var autoShutter: Bool {
        didSet { defaults.set(autoShutter, forKey: "settings.autoShutter") }
    }

    @Published var continuousScan: Bool {
        didSet { defaults.set(continuousScan, forKey: "settings.continuousScan") }
    }

    @Published var appearance: String {
        didSet { defaults.set(appearance, forKey: "settings.appearance") }
    }

    @Published var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: "settings.haptics") }
    }

    private init() {
        if defaults.object(forKey: "settings.autoShutter") == nil {
            defaults.set(true, forKey: "settings.autoShutter")
        }
        if defaults.object(forKey: "settings.continuousScan") == nil {
            defaults.set(true, forKey: "settings.continuousScan")
        }
        if defaults.object(forKey: "settings.haptics") == nil {
            defaults.set(true, forKey: "settings.haptics")
        }
        autoShutter = defaults.bool(forKey: "settings.autoShutter")
        continuousScan = defaults.bool(forKey: "settings.continuousScan")
        appearance = defaults.string(forKey: "settings.appearance") ?? "system"
        hapticsEnabled = defaults.bool(forKey: "settings.haptics")
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}

enum LegalLinks {
    static let base = "https://asunnyboy861.github.io/Papercrisp"
    static let support = URL(string: "\(base)/support.html")!
    static let privacy = URL(string: "\(base)/privacy.html")!
    static let terms = URL(string: "\(base)/terms.html")!
    static let website = URL(string: "\(base)/")!
    static let feedbackPrimary = URL(string: "https://msg.calcs.top")!
    static let feedbackBackup = URL(string: "https://feedback-board.iocompile67692.workers.dev")!
}
