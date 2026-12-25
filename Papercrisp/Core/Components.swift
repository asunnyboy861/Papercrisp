import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct CrispBanner: View {
    enum Style {
        case success, error, info

        var color: Color {
            switch self {
            case .success: return .crispSuccess
            case .error: return .crispDanger
            case .info: return .crispCobalt
            }
        }

        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            }
        }
    }

    let text: String
    let style: Style

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: style.icon)
                .foregroundStyle(style.color)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Color.crispInk)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(style.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(style.color.opacity(0.25), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

struct AsyncThumbnail: View {
    let docID: UUID
    let fileName: String
    var maxDimension: CGFloat = 320
    var cornerRadius: CGFloat = 12

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color.crispPaper)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else {
                Image(systemName: "doc.text.image")
                    .font(.title3)
                    .foregroundStyle(Color.crispInkSecondary.opacity(0.7))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        .task(id: "\(docID.uuidString)-\(fileName)-\(Int(maxDimension))") {
            image = nil
            guard !fileName.isEmpty else { return }
            image = await ImageCache.shared.image(docID: docID, name: fileName, maxDimension: maxDimension)
        }
    }
}

struct BeforeAfterSlider: View {
    let before: UIImage?
    let after: UIImage
    var showLabels: Bool = true

    @State private var position: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image(uiImage: after)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .accessibilityLabel(Text("Cleaned scan"))
                if let before {
                    Image(uiImage: before)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: max(0, geo.size.width * position))
                        }
                        .accessibilityLabel(Text("Original photo"))
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: 2)
                        .overlay(Circle().fill(Color.crispCobalt).frame(width: 28, height: 28).overlay(Image(systemName: "arrow.left.and.right").font(.caption.weight(.bold)).foregroundStyle(.white)).shadow(radius: 4))
                        .position(x: geo.size.width * position, y: geo.size.height / 2)
                        .allowsHitTesting(false)
                    if showLabels {
                        VStack {
                            HStack {
                                Text("Before").font(.caption2.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 4).background(.ultraThinMaterial, in: Capsule()).opacity(position > 0.18 ? 1 : 0.25)
                                Spacer()
                                Text("After").font(.caption2.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 4).background(.ultraThinMaterial, in: Capsule()).opacity(position < 0.82 ? 1 : 0.25)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .allowsHitTesting(false)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard before != nil else { return }
                        position = min(1, max(0, value.location.x / max(1, geo.size.width)))
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(before == nil ? "Cleaned scan" : "Before and after comparison"))
            .accessibilityValue(Text("\(Int(position * 100))% original"))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: position = min(1, position + 0.1)
                case .decrement: position = max(0, position - 0.1)
                @unknown default: break
                }
            }
        }
        .task(id: "\(before?.hashValue ?? 0)-\(after.hashValue)") {
            guard before != nil else { position = 1; return }
            if reduceMotion {
                position = 0.5
            } else {
                position = 1
                withAnimation(.easeInOut(duration: 0.45)) { position = 0.5 }
            }
        }
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var primaryTitle: String?
    var primaryAction: (() -> Void)?
    var secondaryTitle: String?
    var secondaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.crispCobalt)
                .padding(.bottom, 2)
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(Color.crispInk)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.crispInkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let primaryTitle, let primaryAction {
                Button(primaryTitle, action: primaryAction)
                    .buttonStyle(CrispPrimaryButtonStyle())
                    .frame(maxWidth: 320)
                    .padding(.top, 4)
            }
            if let secondaryTitle, let secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
                    .buttonStyle(CrispSecondaryButtonStyle())
                    .frame(maxWidth: 320)
            }
        }
        .padding(24)
        .crispCard(padding: 24)
        .frame(maxWidth: 520)
    }
}

struct LoadingOverlay: View {
    let text: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.22).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .controlSize(.large)
                    .tint(Color.crispCobalt)
                Text(text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .multilineTextAlignment(.center)
            }
            .padding(22)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(radius: 16, y: 6)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(text))
    }
}

struct GlassCircleButton: View {
    let systemName: String
    let label: String
    var active: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(active ? Color.crispCobalt : Color.white)
                .frame(width: 44, height: 44)
                .background(active ? AnyShapeStyle(Color.white.opacity(0.92)) : AnyShapeStyle(.ultraThinMaterial), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

struct IconTextButton: View {
    let title: String
    let systemImage: String
    var tint: Color = .crispCobalt
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 46, height: 46)
                    .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(title))
    }
}

@MainActor
enum PrintHelper {
    static func printImage(_ image: UIImage, jobName: String = "Papercrisp") {
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = jobName
        info.outputType = .photo
        controller.printInfo = info
        controller.printingItem = image
        if UIDevice.current.userInterfaceIdiom == .pad, let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first, let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
            let rect = CGRect(x: window.bounds.midX, y: window.bounds.midY, width: 1, height: 1)
            controller.present(from: rect, in: window, animated: true, completionHandler: nil)
        } else {
            controller.present(animated: true, completionHandler: nil)
        }
    }

    static func printPDF(_ data: Data, jobName: String = "Papercrisp") {
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = jobName
        info.outputType = .general
        controller.printInfo = info
        controller.printingItem = data
        if UIDevice.current.userInterfaceIdiom == .pad, let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first, let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
            let rect = CGRect(x: window.bounds.midX, y: window.bounds.midY, width: 1, height: 1)
            controller.present(from: rect, in: window, animated: true, completionHandler: nil)
        } else {
            controller.present(animated: true, completionHandler: nil)
        }
    }
}
