import UIKit
import CoreGraphics

enum PaperSize: String, CaseIterable, Identifiable, Sendable {
    case a4, letter, original
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .a4: return "A4"
        case .letter: return String(localized: "Letter")
        case .original: return String(localized: "Original")
        }
    }
}

enum PDFQuality: String, CaseIterable, Identifiable, Sendable {
    case high, standard, email
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .high: return String(localized: "High quality")
        case .standard: return String(localized: "Standard")
        case .email: return String(localized: "Small file")
        }
    }

    var maxDimension: CGFloat {
        switch self {
        case .high: return 2400
        case .standard: return 1800
        case .email: return 1300
        }
    }

    var jpegQuality: CGFloat {
        switch self {
        case .high: return 0.86
        case .standard: return 0.74
        case .email: return 0.58
        }
    }
}

enum PDFExporter {
    struct PageInput: Sendable {
        let image: UIImage
        let ocr: OCRDocument?
    }

    static func makeSearchablePDF(pages: [PageInput], paper: PaperSize = .a4, quality: PDFQuality = .high) throws -> Data {
        guard !pages.isEmpty else { throw CocoaError(.fileNoSuchFile) }
        let prepared = pages.map { page -> PageInput in
            let resized = ImageCodec.resized(ImageCodec.normalized(page.image), maxDimension: quality.maxDimension)
            let compressed: UIImage
            if let data = resized.jpegData(compressionQuality: quality.jpegQuality), let decoded = UIImage(data: data) {
                compressed = decoded
            } else {
                compressed = resized
            }
            return PageInput(image: compressed, ocr: page.ocr)
        }
        let firstSize = prepared[0].image.size
        let pageSize: CGSize
        switch paper {
        case .a4: pageSize = CGSize(width: 595.2, height: 841.8)
        case .letter: pageSize = CGSize(width: 612, height: 792)
        case .original:
            let maxSide: CGFloat = 900
            let scale = min(1, maxSide / max(firstSize.width, firstSize.height))
            pageSize = CGSize(width: max(200, floor(firstSize.width * scale)), height: max(200, floor(firstSize.height * scale)))
        }
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextCreator as String: "Papercrisp",
            kCGPDFContextTitle as String: String(localized: "Crisped with Papercrisp")
        ]
        let bounds = CGRect(origin: .zero, size: pageSize)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)
        return renderer.pdfData { context in
            for page in prepared {
                context.beginPage()
                if let cg = context.cgContext as CGContext? {
                    cg.setFillColor(UIColor.white.cgColor)
                    cg.fill(bounds)
                }
                let imageRect = aspectFit(page.image.size, in: bounds.insetBy(dx: 0, dy: 0))
                page.image.draw(in: imageRect)
                drawInvisibleText(ocr: page.ocr, imageRect: imageRect, in: context)
            }
        }
    }

    private static func drawInvisibleText(ocr: OCRDocument?, imageRect: CGRect, in context: UIGraphicsPDFRendererContext) {
        guard let ocr, !ocr.paragraphs.isEmpty else { return }
        let cg = context.cgContext
        cg.saveGState()
        cg.setTextDrawingMode(.invisible)
        for paragraph in ocr.paragraphs where !paragraph.text.isEmpty && paragraph.box.width > 0 && paragraph.box.height > 0 {
            let rect = CGRect(
                x: imageRect.minX + paragraph.box.minX * imageRect.width,
                y: imageRect.minY + paragraph.box.minY * imageRect.height,
                width: max(4, paragraph.box.width * imageRect.width),
                height: max(6, paragraph.box.height * imageRect.height)
            )
            let fontSize = max(4, min(18, rect.height * 0.82))
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: fontSize),
                .foregroundColor: UIColor.clear
            ]
            (paragraph.text as NSString).draw(with: rect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: attributes, context: nil)
        }
        cg.restoreGState()
    }

    static func makeIDCopyPDF(front: UIImage, back: UIImage?, purpose: String) throws -> Data {
        let pageSize = CGSize(width: 595.2, height: 841.8)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextCreator as String: "Papercrisp",
            kCGPDFContextTitle as String: String(localized: "ID Copy")
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize), format: format)
        return renderer.pdfData { context in
            context.beginPage()
            let cg = context.cgContext
            cg.setFillColor(UIColor.white.cgColor)
            cg.fill(CGRect(origin: .zero, size: pageSize))
            let watermark = purpose.trimmingCharacters(in: .whitespacesAndNewlines)
            if !watermark.isEmpty {
                drawWatermark(text: String(format: String(localized: "For %@ only"), watermark), in: cg, pageSize: pageSize)
            }
            let cardSize = CGSize(width: 242.7, height: 153.1)
            let centerX = (pageSize.width - cardSize.width) / 2
            let images = [front, back].compactMap { $0 }
            var top: CGFloat = back == nil ? 300 : 252
            for image in images {
                let cardRect = CGRect(x: centerX, y: top, width: cardSize.width, height: cardSize.height)
                let inner = aspectFit(image.size, in: cardRect.insetBy(dx: 2, dy: 2))
                image.draw(in: inner)
                cg.setStrokeColor(UIColor(white: 0.82, alpha: 1).cgColor)
                cg.setLineWidth(1)
                cg.stroke(cardRect)
                top += cardSize.height + 36
            }
        }
    }

    private static func drawWatermark(text: String, in cg: CGContext, pageSize: CGSize) {
        cg.saveGState()
        cg.translateBy(x: pageSize.width / 2, y: pageSize.height / 2)
        cg.rotate(by: -.pi / 5)
        let font = UIFont.systemFont(ofSize: 24, weight: .bold)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 0.13)
        ]
        let size = (text as NSString).size(withAttributes: attributes)
        var y: CGFloat = -pageSize.height / 2
        while y < pageSize.height / 2 {
            var x = -pageSize.width / 2 - size.width
            while x < pageSize.width / 2 {
                (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: attributes)
                x += size.width + 70
            }
            y += 86
        }
        cg.restoreGState()
    }

    private static func aspectFit(_ size: CGSize, in rect: CGRect) -> CGRect {
        guard size.width > 0, size.height > 0 else { return rect }
        let scale = min(rect.width / size.width, rect.height / size.height)
        let width = size.width * scale
        let height = size.height * scale
        return CGRect(x: rect.midX - width / 2, y: rect.midY - height / 2, width: width, height: height)
    }
}
