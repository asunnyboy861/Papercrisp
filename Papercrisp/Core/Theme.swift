import SwiftUI
import UIKit

extension Color {
    static let crispInk = Color("Ink")
    static let crispInkSecondary = Color("InkSecondary")
    static let crispPaper = Color("Paper")
    static let crispSurface = Color("Surface")
    static let crispCobalt = Color("Cobalt")
    static let crispCobaltPressed = Color("CobaltPressed")
    static let crispSignal = Color("Signal")
    static let crispSuccess = Color("Success")
    static let crispDanger = Color("Danger")
    static let crispHairline = Color("Hairline")
}

enum Theme {
    static let cardRadius: CGFloat = 20
    static let buttonRadius: CGFloat = 14
    static let pagePadding: CGFloat = 20
    static let controlHeight: CGFloat = 50
    static let pageBackground = Color.crispPaper
    static let surface = Color.crispSurface
    static let accent = Color.crispCobalt
}

struct CrispCardModifier: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .strokeBorder(Color.crispHairline, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func crispCard(padding: CGFloat = 16) -> some View {
        modifier(CrispCardModifier(padding: padding))
    }

    func crispPageBackground() -> some View {
        background(Theme.pageBackground.ignoresSafeArea())
    }
}

struct CrispPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: Theme.controlHeight)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
                    .fill(configuration.isPressed ? Color.crispCobaltPressed : Color.crispCobalt)
                    .opacity(isEnabled ? 1 : 0.45)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct CrispSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.crispInk)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.buttonRadius - 2, style: .continuous)
                    .fill(Color.crispSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.buttonRadius - 2, style: .continuous)
                    .strokeBorder(Color.crispHairline, lineWidth: 1)
            )
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct CrispChipStyle: ViewModifier {
    var selected: Bool = false
    func body(content: Content) -> some View {
        content
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? Color.white : Color.crispInk)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(selected ? Color.crispCobalt : Color.crispSurface)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(selected ? Color.clear : Color.crispHairline, lineWidth: 1)
            )
    }
}

extension View {
    func crispChip(selected: Bool = false) -> some View {
        modifier(CrispChipStyle(selected: selected))
    }
}

struct UIScreenMetrics {
    static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
}
