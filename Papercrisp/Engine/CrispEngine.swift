import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision
import UIKit

actor CrispEngine {
    struct Output: Sendable {
        let rectified: CGImage
        let clean: CGImage
        let preset: PresetKind
        let quality: Double
        let dHash: String
        let contentHash: String
    }

    struct QualityStats: Sendable {
        let mean: Double
        let contrast: Double
        let saturation: Double
        let sharpness: Double
        let quality: Double
    }

    private let ciContext = CIContext(options: [.cacheIntermediates: false, .useSoftwareRenderer: false])

    func process(raw: CGImage, rawData: Data, requested: PresetKind = .auto) -> Output {
        let contentHash = ImageCodec.sha256(rawData)
        let dHash = perceptualHash(raw)
        let (rectified, detected) = detectAndRectify(raw)
        let stats = analyze(rectified)
        let resolved = resolvePreset(requested: requested, stats: stats, image: rectified, detected: detected)
        let clean = (try? applyPreset(resolved, to: rectified)) ?? rectified
        return Output(rectified: rectified, clean: clean, preset: resolved, quality: stats.quality, dHash: dHash, contentHash: contentHash)
    }

    func applyPreset(_ preset: PresetKind, to image: CGImage) throws -> CGImage {
        if preset == .original { return image }
        var img = CIImage(cgImage: image)
        func run(_ name: String, _ configure: (CIFilter) -> Void) {
            guard let filter = CIFilter(name: name) else { return }
            filter.setValue(img, forKey: kCIInputImageKey)
            configure(filter)
            if let output = filter.outputImage { img = output }
        }
        switch preset {
        case .auto, .enhance:
            run("CIExposureAdjust") { $0.setValue(0.22, forKey: kCIInputEVKey) }
            run("CIHighlightShadowAdjust") {
                $0.setValue(0.42, forKey: "inputShadowAmount")
                $0.setValue(0.92, forKey: "inputHighlightAmount")
            }
            run("CIColorControls") {
                $0.setValue(1.12, forKey: kCIInputContrastKey)
                $0.setValue(0.0, forKey: kCIInputSaturationKey)
                $0.setValue(0.025, forKey: kCIInputBrightnessKey)
            }
            run("CIUnsharpMask") {
                $0.setValue(0.55, forKey: kCIInputRadiusKey)
                $0.setValue(0.75, forKey: kCIInputIntensityKey)
            }
        case .blackWhite:
            run("CIExposureAdjust") { $0.setValue(0.18, forKey: kCIInputEVKey) }
            run("CIColorControls") {
                $0.setValue(0.0, forKey: kCIInputSaturationKey)
                $0.setValue(1.24, forKey: kCIInputContrastKey)
                $0.setValue(0.02, forKey: kCIInputBrightnessKey)
            }
            run("CIUnsharpMask") {
                $0.setValue(0.5, forKey: kCIInputRadiusKey)
                $0.setValue(0.6, forKey: kCIInputIntensityKey)
            }
            run("CIHighlightShadowAdjust") {
                $0.setValue(0.35, forKey: "inputShadowAmount")
                $0.setValue(0.96, forKey: "inputHighlightAmount")
            }
        case .grayscale:
            run("CIColorControls") {
                $0.setValue(0.0, forKey: kCIInputSaturationKey)
                $0.setValue(1.12, forKey: kCIInputContrastKey)
            }
        case .screen:
            run("CINoiseReduction") {
                $0.setValue(0.02, forKey: "inputNoiseLevel")
                $0.setValue(0.35, forKey: "inputSharpness")
            }
            run("CIColorControls") {
                $0.setValue(1.16, forKey: kCIInputContrastKey)
                $0.setValue(0.0, forKey: kCIInputSaturationKey)
            }
            run("CIExposureAdjust") { $0.setValue(0.2, forKey: kCIInputEVKey) }
        case .idCard:
            run("CIExposureAdjust") { $0.setValue(0.28, forKey: kCIInputEVKey) }
            run("CIColorControls") {
                $0.setValue(1.06, forKey: kCIInputContrastKey)
                $0.setValue(1.08, forKey: kCIInputSaturationKey)
            }
            run("CIVibrance") { $0.setValue(0.12, forKey: "inputAmount") }
            run("CIUnsharpMask") {
                $0.setValue(0.5, forKey: kCIInputRadiusKey)
                $0.setValue(0.5, forKey: kCIInputIntensityKey)
            }
        case .book:
            run("CIHighlightShadowAdjust") {
                $0.setValue(0.6, forKey: "inputShadowAmount")
                $0.setValue(0.95, forKey: "inputHighlightAmount")
            }
            run("CIColorControls") {
                $0.setValue(1.2, forKey: kCIInputContrastKey)
                $0.setValue(0.0, forKey: kCIInputSaturationKey)
            }
            run("CIExposureAdjust") { $0.setValue(0.15, forKey: kCIInputEVKey) }
        case .original:
            return image
        }
        let rect = img.extent.integral
        guard rect.width > 1, rect.height > 1, rect.width.isFinite, rect.height.isFinite,
              let output = ciContext.createCGImage(img.cropped(to: rect), from: rect) else {
            return image
        }
        return output
    }

    private func resolvePreset(requested: PresetKind, stats: QualityStats, image: CGImage, detected: Bool) -> PresetKind {
        guard requested == .auto else { return requested }
        let aspect = Double(image.width) / Double(max(1, image.height))
        if aspect > 1.35 && aspect < 1.75 && stats.saturation > 0.16 && detected {
            return .idCard
        }
        if stats.saturation < 0.09 {
            return .blackWhite
        }
        return .enhance
    }

    private func detectAndRectify(_ image: CGImage) -> (CGImage, Bool) {
        let request = VNDetectDocumentSegmentationRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return (image, false)
        }
        guard let observation = request.results?.first else { return (image, false) }
        let quad = [observation.topLeft, observation.topRight, observation.bottomRight, observation.bottomLeft]
        guard isValidQuad(quad), abs(polygonArea(quad)) > 0.34 else { return (image, false) }
        let w = CGFloat(image.width)
        let h = CGFloat(image.height)
        func pixelPoint(_ p: CGPoint) -> CGPoint {
            CGPoint(x: p.x * w, y: p.y * h)
        }
        let filter = CIFilter.perspectiveCorrection()
        filter.inputImage = CIImage(cgImage: image)
        filter.topLeft = pixelPoint(quad[0])
        filter.topRight = pixelPoint(quad[1])
        filter.bottomRight = pixelPoint(quad[2])
        filter.bottomLeft = pixelPoint(quad[3])
        guard let output = filter.outputImage else { return (image, false) }
        let rect = output.extent.integral
        guard rect.width > 64, rect.height > 64, rect.width.isFinite, rect.height.isFinite else {
            return (image, false)
        }
        let detectedAspect = rect.width / max(1, rect.height)
        guard detectedAspect > 0.22, detectedAspect < 2.4 else { return (image, false) }
        guard let cg = ciContext.createCGImage(output.cropped(to: rect), from: rect) else {
            return (image, false)
        }
        return (cg, true)
    }

    private func isValidQuad(_ points: [CGPoint]) -> Bool {
        guard points.count == 4 else { return false }
        return points.allSatisfy { $0.x.isFinite && $0.y.isFinite && $0.x >= -0.05 && $0.x <= 1.05 && $0.y >= -0.05 && $0.y <= 1.05 }
    }

    private func polygonArea(_ pts: [CGPoint]) -> Double {
        guard pts.count >= 3 else { return 0 }
        var area = 0.0
        for index in pts.indices {
            let next = (index + 1) % pts.count
            area += Double(pts[index].x * pts[next].y - pts[next].x * pts[index].y)
        }
        return abs(area) / 2
    }

    private func analyze(_ image: CGImage) -> QualityStats {
        let w = 128
        let h = 128
        guard let gray = ImageCodec.grayscalePixels(image, width: w, height: h) else {
            return QualityStats(mean: 0.7, contrast: 0.3, saturation: 0.1, sharpness: 0.1, quality: 0.7)
        }
        var sum = 0.0
        var sumSq = 0.0
        var clipped = 0
        for value in gray {
            let v = Double(value) / 255.0
            sum += v
            sumSq += v * v
            if value <= 8 || value >= 247 { clipped += 1 }
        }
        let count = Double(gray.count)
        let mean = sum / count
        let variance = max(0, sumSq / count - mean * mean)
        let contrast = sqrt(variance)
        var gradSum = 0.0
        var gradCount = 0
        for y in 1..<(h - 1) {
            for x in 1..<(w - 1) {
                let idx = y * w + x
                let gx = abs(Double(gray[idx + 1]) - Double(gray[idx - 1]))
                let gy = abs(Double(gray[idx + w]) - Double(gray[idx - w]))
                gradSum += gx + gy
                gradCount += 1
            }
        }
        let sharpness = gradSum / Double(max(1, gradCount)) / 255.0
        let saturation = colorSaturation(image)
        let clippedRatio = Double(clipped) / count
        let rawQuality = 0.35 + contrast * 1.4 + sharpness * 6.0 - clippedRatio * 0.35
        let quality = max(0.05, min(1.0, rawQuality))
        return QualityStats(mean: mean, contrast: contrast, saturation: saturation, sharpness: sharpness, quality: quality)
    }

    private func colorSaturation(_ image: CGImage) -> Double {
        let w = 32
        let h = 32
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let ok = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .low
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard ok else { return 0.1 }
        var total = 0.0
        var count = 0
        var idx = 0
        while idx + 3 < bytes.count {
            let r = Double(bytes[idx]) / 255.0
            let g = Double(bytes[idx + 1]) / 255.0
            let b = Double(bytes[idx + 2]) / 255.0
            let maxC = max(r, g, b)
            let minC = min(r, g, b)
            if maxC > 0.08 {
                total += (maxC - minC) / maxC
                count += 1
            }
            idx += 4
        }
        return count > 0 ? total / Double(count) : 0
    }

    private func perceptualHash(_ image: CGImage) -> String {
        var bytes = [UInt8](repeating: 0, count: 9 * 8)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let ok = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: 9, height: 8, bitsPerComponent: 8, bytesPerRow: 9, space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: 9, height: 8))
            return true
        }
        guard ok else { return "" }
        var bits: UInt64 = 0
        var bit = 0
        for y in 0..<8 {
            for x in 0..<8 {
                if bytes[y * 9 + x] > bytes[y * 9 + x + 1] {
                    bits |= (1 << UInt64(bit))
                }
                bit += 1
            }
        }
        return String(format: "%016llx", bits)
    }
}

func hammingDistance(_ a: String, _ b: String) -> Int {
    guard let av = UInt64(a, radix: 16), let bv = UInt64(b, radix: 16) else { return 64 }
    return (av ^ bv).nonzeroBitCount
}
