import XCTest
import UIKit
import SwiftUI
import SwiftData
import PDFKit
@testable import Papercrisp

final class PapercrispCoreTests: XCTestCase {
    func testReceiptParserExtractsFields() {
        let text = """
        CVS Pharmacy
        123 Main Street
        Dec 18, 2026 14:32
        SUBTOTAL 53.28
        TAX 4.26
        TOTAL $57.54
        VISA **** 1234
        Thank you for shopping!
        """
        let data = ReceiptParser.parse(text: text)
        XCTAssertEqual(data.merchant, "CVS Pharmacy")
        XCTAssertEqual(data.date, "2026-12-18")
        XCTAssertEqual(data.total, "57.54")
        XCTAssertEqual(data.tax, "4.26")
        XCTAssertEqual(data.category, ReceiptCategory.health.rawValue)
    }

    func testReceiptParserHandlesNumericDatesAndNoTax() {
        let text = """
        Blue Bottle Coffee
        01/05/2026
        Latte 5.50
        Total 5.50
        """
        let data = ReceiptParser.parse(text: text)
        XCTAssertEqual(data.date, "2026-01-05")
        XCTAssertEqual(data.total, "5.50")
        XCTAssertEqual(data.tax, "")
        XCTAssertEqual(data.category, ReceiptCategory.dining.rawValue)
    }

    func testTextExtractionMoneyAndDate() {
        XCTAssertEqual(TextExtraction.total(from: "SUBTOTAL $10.00\nTAX $0.80\nTOTAL $10.80"), "10.80")
        XCTAssertEqual(TextExtraction.dateString(from: "Date: December 18, 2026"), "2026-12-18")
        XCTAssertEqual(TextExtraction.dateString(from: "2026-12-18"), "2026-12-18")
        XCTAssertEqual(TextExtraction.dateString(from: "18 Dec 2026"), "2026-12-18")
    }

    func testMetadataSuggesterFoldersAndTitles() {
        let receipt = MetadataSuggester.suggest(text: "CVS Pharmacy\nDec 18, 2026\nSUBTOTAL 39.80\nTAX 2.37\nTOTAL $42.17", pageCount: 1)
        XCTAssertEqual(receipt.folder, .receipts)
        XCTAssertTrue(receipt.title.contains("CVS Pharmacy"))
        XCTAssertTrue(receipt.title.contains("$42.17"))
        XCTAssertTrue(receipt.title.contains("2026-12-18"))

        let worksheet = MetadataSuggester.suggest(text: "Fractions Practice\nName: ____\nShow your work.\n1/2 + 1/4 = ___", pageCount: 1)
        XCTAssertEqual(worksheet.folder, .school)
        XCTAssertTrue(worksheet.title.contains("Fractions Practice"))

        let contract = MetadataSuggester.suggest(text: "RESIDENTIAL LEASE AGREEMENT\nThis agreement is made between landlord and tenant. Tenant hereby agrees to pay rent.", pageCount: 4)
        XCTAssertEqual(contract.folder, .contracts)

        let passport = MetadataSuggester.suggest(text: "PASSPORT\nDate of birth: 01/01/1990\nPassport No. 123456789", pageCount: 1)
        XCTAssertEqual(passport.folder, .ids)

        let forced = MetadataSuggester.suggest(text: "Some random page of notes", pageCount: 1, hint: .receipts)
        XCTAssertEqual(forced.folder, .receipts)
    }

    func testCSVExporterEscapesQuotes() {
        let data = OfficeExporter.makeCSV(rows: [["Merchant", "Total"], ["Joe's \"Best\" Cafe", "12.50"]])
        let text = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(text.contains("\"Joe's \"\"Best\"\" Cafe\""))
        XCTAssertTrue(text.hasPrefix("\u{FEFF}"))
    }

    func testXLSXPackageContainsRequiredParts() {
        let data = OfficeExporter.makeXLSX(sheetName: "Receipts", rows: [["Merchant", "Total"], ["CVS", "42.17"]], numericColumns: [1])
        XCTAssertEqual(data.prefix(2), Data([0x50, 0x4B]))
        let text = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(text.contains("[Content_Types].xml"))
        XCTAssertTrue(text.contains("xl/workbook.xml"))
        XCTAssertTrue(text.contains("xl/worksheets/sheet1.xml"))
        XCTAssertTrue(text.contains("Receipts"))
        XCTAssertTrue(text.contains("<v>42.17</v>"))
    }

    func testPDFExporterWritesSearchableText() throws {
        let size = CGSize(width: 600, height: 800)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.black.setFill()
            context.fill(CGRect(x: 80, y: 120, width: 420, height: 36))
        }
        let ocr = OCRDocument(fullText: "Hello Papercrisp PDF", paragraphs: [OCRDocument.Paragraph(text: "Hello Papercrisp PDF", box: CGRect(x: 0.1, y: 0.1, width: 0.75, height: 0.08))], tables: [], words: [], detectedLanguage: "en")
        let data = try PDFExporter.makeSearchablePDF(pages: [.init(image: image, ocr: ocr), .init(image: image, ocr: ocr)], paper: .a4, quality: .standard)
        let pdf = try XCTUnwrap(PDFDocument(data: data))
        XCTAssertEqual(pdf.pageCount, 2)
        let extracted = pdf.string ?? ""
        XCTAssertTrue(extracted.contains("Hello Papercrisp PDF"), "Extracted: \(extracted)")
    }

    func testIDCopyPDFIsSingleA4Page() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 250)).image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 250))
        }
        let data = try PDFExporter.makeIDCopyPDF(front: image, back: image, purpose: "Verification")
        let pdf = try XCTUnwrap(PDFDocument(data: data))
        XCTAssertEqual(pdf.pageCount, 1)
        XCTAssertGreaterThan(data.count, 1000)
    }

    func testHandwritingEraserRemovesBlueInkAndKeepsPrintedText() throws {
        let w = 400
        let h = 400
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        func fill(x0: Int, y0: Int, x1: Int, y1: Int, r: UInt8, g: UInt8, b: UInt8) {
            for y in y0..<y1 {
                for x in x0..<x1 {
                    let offset = (y * w + x) * 4
                    bytes[offset] = r
                    bytes[offset + 1] = g
                    bytes[offset + 2] = b
                    bytes[offset + 3] = 255
                }
            }
        }
        fill(x0: 0, y0: 0, x1: w, y1: h, r: 250, g: 250, b: 247)
        fill(x0: 40, y0: 40, x1: 180, y1: 78, r: 20, g: 22, b: 25)
        for line in 0..<8 {
            fill(x0: 220, y0: 220 + line * 6, x1: 292, y1: 222 + line * 6, r: 25, g: 70, b: 200)
        }
        let image = try XCTUnwrap(HandwritingEraser.makeCGImage(from: bytes, width: w, height: h))
        let ocr = OCRDocument(
            fullText: "PRINTED",
            paragraphs: [],
            tables: [],
            words: [OCRDocument.Word(text: "PRINTED", confidence: 0.95, box: CGRect(x: 0.09, y: 0.09, width: 0.37, height: 0.11))],
            detectedLanguage: "en"
        )
        let result = try HandwritingEraser.erase(image: image, ocr: ocr, strength: 0.5)
        let output = try XCTUnwrap(HandwritingEraser.rgbaBytes(of: result.erased, width: result.width, height: result.height))
        let scaleX = CGFloat(w) / CGFloat(result.width)
        let scaleY = CGFloat(h) / CGFloat(result.height)
        func pixel(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let sx = min(result.width - 1, Int(CGFloat(x) / scaleX))
            let sy = min(result.height - 1, Int(CGFloat(y) / scaleY))
            let offset = (sy * result.width + sx) * 4
            return (Int(output[offset]), Int(output[offset + 1]), Int(output[offset + 2]))
        }
        let inkPixel = pixel(245, 221)
        XCTAssertGreaterThan(inkPixel.0, 220, "Blue ink should be erased, got \(inkPixel)")
        XCTAssertGreaterThan(inkPixel.2, 220, "Blue ink should be erased, got \(inkPixel)")
        let printedPixel = pixel(100, 58)
        XCTAssertLessThan(printedPixel.0, 90, "Printed text should remain, got \(printedPixel)")
        XCTAssertGreaterThan(result.erasedRatio, 0.05)
        XCTAssertGreaterThan(result.printedKeptRatio, 0.9)
    }

    func testCrispEngineProducesCleanImageAndStableHash() async throws {
        let size = CGSize(width: 640, height: 840)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let ui = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(white: 0.35, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor(white: 0.96, alpha: 1).setFill()
            context.fill(CGRect(x: 70, y: 90, width: 500, height: 660))
            UIColor.black.setFill()
            for line in 0..<8 {
                context.fill(CGRect(x: 120, y: 160 + line * 62, width: 380 - line * 18, height: 16))
            }
        }
        let cg = try XCTUnwrap(ImageCodec.cgImage(from: ui))
        let data = try XCTUnwrap(ui.jpegData(compressionQuality: 0.9))
        let engine = CrispEngine()
        let output = await engine.process(raw: cg, rawData: data, requested: .auto)
        XCTAssertGreaterThan(output.clean.width, 50)
        XCTAssertGreaterThan(output.clean.height, 50)
        XCTAssertFalse(output.dHash.isEmpty)
        XCTAssertEqual(output.contentHash, ImageCodec.sha256(data))
        XCTAssertGreaterThan(output.quality, 0.0)
        let second = await engine.process(raw: cg, rawData: data, requested: output.preset)
        XCTAssertEqual(output.dHash, second.dHash)
        XCTAssertEqual(output.preset, second.preset)
    }

    @MainActor
    func testLocalAskFindsReceiptTotalWithCitation() {
        let docID = UUID()
        let scope = AIScopeDocument(id: docID, title: "CVS Receipt", pages: [
            AIScopePage(index: 1, text: "CVS Pharmacy\n123 Main Street\nSUBTOTAL 53.28\nTAX 4.26\nTOTAL $57.54\nVISA **** 1234")
        ])
        let answer = AIService.shared.localAnswer(question: "How much did I spend at CVS?", scope: [scope])
        XCTAssertTrue(answer.text.contains("57.54"), "Answer: \(answer.text)")
        XCTAssertTrue(answer.citations.contains("\(docID.uuidString)#1"))
        XCTAssertEqual(answer.engine, .local)
        XCTAssertEqual(answer.creditsSpent, 0)
    }

    func testCrispOCRReadsRenderedText() async throws {
        let image = renderDocumentImage(lines: ["CVS Pharmacy", "Dec 18, 2026", "SUBTOTAL 39.80", "TAX 2.37", "TOTAL $42.17"])
        let cg = try XCTUnwrap(ImageCodec.cgImage(from: image))
        do {
            let recognized = try await CrispOCR().recognize(cg)
            XCTAssertFalse(recognized.fullText.isEmpty, "OCR returned no text; words: \(recognized.words.count)")
            XCTAssertTrue(recognized.fullText.contains("CVS"), "OCR text: \(recognized.fullText)")
        } catch {
            XCTFail("OCR threw: \(error)")
        }
    }

    func testEngineOutputIsReadable() async throws {
        let image = renderDocumentImage(lines: ["CVS Pharmacy", "Dec 18, 2026", "SUBTOTAL 39.80", "TAX 2.37", "TOTAL $42.17"])
        let cg = try XCTUnwrap(ImageCodec.cgImage(from: image))
        let data = try XCTUnwrap(image.jpegData(compressionQuality: 0.92))
        let output = await CrispEngine().process(raw: cg, rawData: data, requested: .auto)
        let recognized = try await CrispOCR().recognize(output.clean)
        XCTAssertFalse(recognized.fullText.isEmpty, "Preset \(output.preset), clean \(output.clean.width)x\(output.clean.height), quality \(output.quality), OCR empty")
        XCTAssertTrue(recognized.fullText.contains("CVS"))
    }

    func testWorksheetEraserRemovesRealHandwritingColors() async throws {
        let bundle = Bundle(for: PapercrispCoreTests.self)
        let url = try XCTUnwrap(bundle.url(forResource: "worksheet", withExtension: "png"), "worksheet fixture missing")
        let data = try Data(contentsOf: url)
        let ui = try XCTUnwrap(UIImage(data: data))
        let rawCG = try XCTUnwrap(ImageCodec.cgImage(from: ui))
        let rawData = try XCTUnwrap(ui.jpegData(compressionQuality: 0.92))
        let output = await CrispEngine().process(raw: rawCG, rawData: rawData, requested: .auto)
        let recognized = try await CrispOCR().recognize(output.clean)
        let result = try HandwritingEraser.erase(image: output.rectified, ocr: recognized, strength: 0.5)
        let src = try XCTUnwrap(HandwritingEraser.rgbaBytes(of: output.rectified, width: result.width, height: result.height))
        let dst = try XCTUnwrap(HandwritingEraser.rgbaBytes(of: result.erased, width: result.width, height: result.height))
        let w = result.width
        let h = result.height
        func rgb(_ bytes: [UInt8], _ x: Int, _ y: Int) -> (Int, Int, Int) {
            let offset = (y * w + x) * 4
            return (Int(bytes[offset]), Int(bytes[offset + 1]), Int(bytes[offset + 2]))
        }
        let handParagraphs = recognized.paragraphs.filter { $0.text.contains("3/4") || $0.text.contains("2/5") || $0.text.contains("6/12") || $0.text.contains("2/4") }
        XCTAssertFalse(handParagraphs.isEmpty, "Handwritten answers not recognized; text: \(recognized.fullText)")
        var coloredSamples = 0
        var erasedSamples = 0
        for paragraph in handParagraphs {
            let rect = CGRect(x: paragraph.box.minX * CGFloat(w), y: paragraph.box.minY * CGFloat(h), width: paragraph.box.width * CGFloat(w), height: paragraph.box.height * CGFloat(h))
            var found = false
            for y in Int(rect.minY)..<Int(rect.maxY) where y >= 0 && y < h && !found {
                for x in Int(rect.minX)..<Int(rect.maxX) where x >= 0 && x < w {
                    let source = rgb(src, x, y)
                    let saturation = Double(max(source.0, max(source.1, source.2)) - min(source.0, min(source.1, source.2))) / Double(max(1, max(source.0, max(source.1, source.2))))
                    let lum = 0.299 * Double(source.0) + 0.587 * Double(source.1) + 0.114 * Double(source.2)
                    if saturation > 0.25 && lum < 200 {
                        coloredSamples += 1
                        found = true
                        let after = rgb(dst, x, y)
                        let afterLum = 0.299 * Double(after.0) + 0.587 * Double(after.1) + 0.114 * Double(after.2)
                        let afterSat = Double(max(after.0, max(after.1, after.2)) - min(after.0, min(after.1, after.2))) / Double(max(1, max(after.0, max(after.1, after.2))))
                        if afterLum > 205 && afterSat < 0.15 { erasedSamples += 1 }
                        break
                    }
                }
            }
        }
        XCTAssertGreaterThan(coloredSamples, 0, "No colored handwriting sample pixels found")
        XCTAssertEqual(erasedSamples, coloredSamples, "Colored handwriting not fully erased: \(erasedSamples)/\(coloredSamples)")
        XCTAssertGreaterThan(result.erasedRatio, 0.10, "Erased ratio too low: \(result.erasedRatio)")
        if let printed = recognized.paragraphs.first(where: { $0.text.contains("Fractions Practice") }) {
            let rect = CGRect(x: printed.box.minX * CGFloat(w), y: printed.box.minY * CGFloat(h), width: printed.box.width * CGFloat(w), height: printed.box.height * CGFloat(h))
            var beforeDark = 0
            var afterDark = 0
            for y in Int(rect.minY)..<Int(rect.maxY) where y >= 0 && y < h {
                for x in Int(rect.minX)..<Int(rect.maxX) where x >= 0 && x < w {
                    let srcPixel = rgb(src, x, y)
                    let srcLum = 0.299 * Double(srcPixel.0) + 0.587 * Double(srcPixel.1) + 0.114 * Double(srcPixel.2)
                    if srcLum < 100 {
                        beforeDark += 1
                        let dstPixel = rgb(dst, x, y)
                        let dstLum = 0.299 * Double(dstPixel.0) + 0.587 * Double(dstPixel.1) + 0.114 * Double(dstPixel.2)
                        if dstLum < 110 { afterDark += 1 }
                    }
                }
            }
            XCTAssertGreaterThan(beforeDark, 50, "Printed title pixels not found")
            let kept = Double(afterDark) / Double(beforeDark)
            XCTAssertGreaterThan(kept, 0.80, "Printed title kept ratio too low: \(kept) (\(afterDark)/\(beforeDark))")
        }
    }

    @MainActor
    func testBeforeAfterSliderLayoutRendersBothSides() throws {
        struct Probe: View {
            let before: UIImage
            let after: UIImage
            let position: CGFloat = 0.5
            var body: some View {
                GeometryReader { geo in
                    ZStack {
                        Image(uiImage: after)
                            .resizable()
                            .scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                        Image(uiImage: before)
                            .resizable()
                            .scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .mask(alignment: .leading) {
                                Rectangle().frame(width: geo.size.width * position)
                            }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
            }
        }
        let size = CGSize(width: 100, height: 100)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let red = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.red.setFill(); context.fill(CGRect(origin: .zero, size: size))
        }
        let blue = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.blue.setFill(); context.fill(CGRect(origin: .zero, size: size))
        }
        let renderer = ImageRenderer(content: Probe(before: red, after: blue).frame(width: 100, height: 100))
        renderer.scale = 1
        let rendered = try XCTUnwrap(renderer.uiImage)
        let cg = try XCTUnwrap(rendered.cgImage)
        let bytes = try XCTUnwrap(HandwritingEraser.rgbaBytes(of: cg, width: cg.width, height: cg.height))
        func pixel(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let offset = (y * cg.width + x) * 4
            return (Int(bytes[offset]), Int(bytes[offset + 1]), Int(bytes[offset + 2]))
        }
        let left = pixel(20, 50)
        let right = pixel(80, 50)
        XCTAssertGreaterThan(left.0, 150, "Left should be red, got \(left)")
        XCTAssertLessThan(left.2, 120, "Left should be red, got \(left)")
        XCTAssertGreaterThan(right.2, 150, "Right should be blue, got \(right)")
        XCTAssertLessThan(right.0, 120, "Right should be blue, got \(right)")
    }

    @MainActor
    func testDocumentStorePipelineRenameAndDelete() async throws {
        let schema = Schema([Document.self, Page.self, ExtractedField.self, AIProvenance.self, ChatMessage.self, ExportRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let store = DocumentStore(container: container)
        let image = renderDocumentImage(lines: ["CVS Pharmacy", "Dec 18, 2026", "SUBTOTAL 39.80", "TAX 2.37", "TOTAL $42.17"])
        let created = await store.createDocument(from: [image], source: .photo, hint: nil)
        let document = try XCTUnwrap(created)
        XCTAssertEqual(document.pageCount, 1)
        let pages = store.pages(for: document)
        XCTAssertEqual(pages.count, 1)
        XCTAssertFalse(document.coverFileName.isEmpty)
        let coverURL = VaultPaths.fileURL(docID: document.id, name: document.coverFileName)
        XCTAssertTrue(FileManager.default.fileExists(atPath: coverURL.path))
        XCTAssertEqual(pages[0].stage, .ready, "Stage \(pages[0].stageRaw), preset \(pages[0].presetRaw), quality \(pages[0].qualityScore), ocr \(pages[0].ocrText.prefix(80))")
        XCTAssertEqual(document.folder, .receipts)
        XCTAssertTrue(document.title.contains("Receipt"), "Title: \(document.title), OCR: \(pages[0].ocrText.prefix(120))")

        let pdfURL = try await store.exportPDF(for: document, quality: .standard, paper: .a4)
        let pdfData = try Data(contentsOf: pdfURL)
        XCTAssertGreaterThan(pdfData.count, 1000)
        let pdf = PDFDocument(data: pdfData)
        XCTAssertEqual(pdf?.pageCount, 1)

        let rows = await store.parseReceipts(for: document)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].pageIndex, 1)
        XCTAssertTrue(rows[0].total.contains("42"), "Parsed total: \(rows[0].total), OCR: \(pages[0].ocrText)")

        store.rename(document, title: "My Custom Receipt")
        XCTAssertTrue(document.userRenamed)
        await store.reRunOCR(for: document)
        XCTAssertEqual(document.title, "My Custom Receipt")

        store.softDelete(document)
        XCTAssertEqual(store.allDocuments().count, 0)
        XCTAssertEqual(store.deletedDocuments().count, 1)
        store.restore(document)
        XCTAssertEqual(store.allDocuments().count, 1)

        await store.permanentlyDelete(document)
        XCTAssertEqual(store.allDocuments(includeDeleted: true).count, 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: VaultPaths.documentDir(document.id).path))
    }

    private func renderDocumentImage(lines: [String]) -> UIImage {
        let size = CGSize(width: 900, height: 1250)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let titleFont = UIFont.systemFont(ofSize: 58, weight: .bold)
            let bodyFont = UIFont.systemFont(ofSize: 44, weight: .regular)
            var y: CGFloat = 110
            for (index, line) in lines.enumerated() {
                let attributes: [NSAttributedString.Key: Any] = [.font: index == 0 ? titleFont : bodyFont, .foregroundColor: UIColor.black]
                (line as NSString).draw(at: CGPoint(x: 90, y: y), withAttributes: attributes)
                y += index == 0 ? 130 : 92
            }
        }
    }
}
