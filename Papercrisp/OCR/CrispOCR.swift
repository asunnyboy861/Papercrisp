import Foundation
import Vision
import NaturalLanguage
import CoreGraphics

actor CrispOCR {
    func recognize(_ image: CGImage) async throws -> OCRDocument {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        request.recognitionLanguages = ["en-US", "fr-FR", "de-DE", "es-ES", "pt-BR", "ja-JP", "ko-KR", "zh-Hans"]
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([request])
        let observations = request.results ?? []
        var lines: [String] = []
        var paragraphs: [OCRDocument.Paragraph] = []
        var words: [OCRDocument.Word] = []
        for observation in observations {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let rawString = candidate.string
            let lineText = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !lineText.isEmpty else { continue }
            let box = topLeftBox(observation.boundingBox)
            lines.append(lineText)
            paragraphs.append(.init(text: lineText, box: box))
            let tokens = lineText.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            let totalChars = max(1, lineText.count)
            var searchStart = rawString.startIndex
            var cursor = 0
            for token in tokens {
                var wordBox: CGRect?
                if let range = rawString.range(of: token, range: searchStart..<rawString.endIndex) {
                    if let wordObservation = try? candidate.boundingBox(for: range) {
                        wordBox = topLeftBox(wordObservation.boundingBox)
                    }
                    searchStart = range.upperBound
                }
                if wordBox == nil || (wordBox?.width ?? 0) <= 0 {
                    let leadingOffset = min(cursor, lineText.count)
                    let width = box.width * CGFloat(token.count) / CGFloat(totalChars)
                    let x = box.minX + box.width * CGFloat(leadingOffset) / CGFloat(totalChars)
                    wordBox = CGRect(x: x, y: box.minY, width: max(0.004, width), height: box.height)
                }
                if let wordBox {
                    words.append(.init(text: token, confidence: candidate.confidence, box: wordBox))
                }
                cursor += token.count + 1
            }
        }
        let fullText = lines.joined(separator: "\n")
        return OCRDocument(fullText: fullText, paragraphs: paragraphs, tables: [], words: words, detectedLanguage: detectLanguage(fullText))
    }

    private func topLeftBox(_ box: CGRect) -> CGRect {
        CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
    }

    private func detectLanguage(_ text: String) -> String {
        guard !text.isEmpty else { return "en" }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(500)))
        return recognizer.dominantLanguage?.rawValue ?? "en"
    }
}
