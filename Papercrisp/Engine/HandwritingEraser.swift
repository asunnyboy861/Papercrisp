import Foundation
import CoreGraphics
import UIKit

struct EraseResult: Sendable {
    let erased: CGImage
    let erasedRatio: Double
    let printedKeptRatio: Double
    let residualEstimate: Double
    let width: Int
    let height: Int
}

enum HandwritingEraser {
    static func erase(image: CGImage, ocr: OCRDocument, strength: Float = 0.5) throws -> EraseResult {
        let clamped = max(0.15, min(1.0, strength))
        let maxDimension: CGFloat = 2200
        let scale = min(1.0, maxDimension / max(CGFloat(image.width), CGFloat(image.height)))
        let w = max(1, Int(CGFloat(image.width) * scale))
        let h = max(1, Int(CGFloat(image.height) * scale))
        guard var bytes = rgbaBytes(of: image, width: w, height: h) else {
            throw CocoaError(.featureUnsupported)
        }
        let pixelCount = w * h
        var lum = [Float](repeating: 1, count: pixelCount)
        var sat = [Float](repeating: 0, count: pixelCount)
        var histogram = [Int](repeating: 0, count: 256)
        var index = 0
        while index < pixelCount {
            let offset = index * 4
            let r = Float(bytes[offset]) / 255
            let g = Float(bytes[offset + 1]) / 255
            let b = Float(bytes[offset + 2]) / 255
            let l = 0.299 * r + 0.587 * g + 0.114 * b
            let maxC = max(r, g, b)
            let minC = min(r, g, b)
            let s = maxC > 0.01 ? (maxC - minC) / maxC : 0
            lum[index] = l
            sat[index] = s
            histogram[min(255, max(0, Int(l * 255)))] += 1
            index += 1
        }
        let paperLum = percentile(histogram: histogram, total: pixelCount, fraction: 0.88) / 255
        let inkThreshold = max(0.45, paperLum * (0.70 + 0.14 * clamped))
        let colorThreshold: Float = 0.24
        let colorLumLimit: Float = 0.88

        let cellSize = 24
        let gridCols = (w + cellSize - 1) / cellSize
        let gridRows = (h + cellSize - 1) / cellSize
        var colored = [Bool](repeating: false, count: pixelCount)
        var cellColorCounts = [Int](repeating: 0, count: gridCols * gridRows)
        var ink = [Bool](repeating: false, count: pixelCount)
        var printed = [Bool](repeating: false, count: pixelCount)
        index = 0
        while index < pixelCount {
            let l = lum[index]
            let s = sat[index]
            if l < inkThreshold || (s > colorThreshold && l < colorLumLimit) {
                ink[index] = true
            }
            if s > 0.26 && l < 0.9 {
                colored[index] = true
                let cx = (index % w) / cellSize
                let cy = (index / w) / cellSize
                cellColorCounts[cy * gridCols + cx] += 1
            }
            index += 1
        }
        let denseThreshold = Int(Double(cellSize * cellSize) * 0.55)
        var denseCell = [Bool](repeating: false, count: gridCols * gridRows)
        for cellIndex in 0..<(gridCols * gridRows) {
            denseCell[cellIndex] = cellColorCounts[cellIndex] >= denseThreshold
        }
        let confidenceThreshold = Float(0.10)
        let padding = max(2, Int(Float(max(w, h)) * 0.0025))
        for word in ocr.words where word.confidence >= confidenceThreshold {
            let rect = CGRect(
                x: CGFloat(word.box.minX) * CGFloat(w) - CGFloat(padding),
                y: CGFloat(word.box.minY) * CGFloat(h) - CGFloat(padding),
                width: CGFloat(word.box.width) * CGFloat(w) + CGFloat(padding * 2),
                height: CGFloat(word.box.height) * CGFloat(h) + CGFloat(padding * 2)
            )
            fillMask(&printed, width: w, height: h, rect: rect)
        }
        protectStraightLines(&printed, ink: ink, width: w, height: h, bytes: bytes)

        var printedCore = [Bool](repeating: false, count: pixelCount)
        index = 0
        while index < pixelCount {
            if printed[index] && ink[index] && sat[index] < 0.45 && lum[index] < 0.36 {
                printedCore[index] = true
            }
            index += 1
        }
        let coreRadius = max(2, Int(Float(max(w, h)) * 0.0018))
        let protected = dilate(printedCore, width: w, height: h, radius: coreRadius)

        var candidate = [Bool](repeating: false, count: pixelCount)
        var inkCount = 0
        var printedInkCount = 0
        index = 0
        while index < pixelCount {
            if ink[index] {
                inkCount += 1
                if printed[index] {
                    printedInkCount += 1
                }
                let cx = (index % w) / cellSize
                let cy = (index / w) / cellSize
                let isDenseGraphic = colored[index] && denseCell[cy * gridCols + cx]
                let isColoredVivid = sat[index] > 0.50
                if !isDenseGraphic && !protected[index] {
                    if printed[index] {
                        if isColoredVivid || !protected[index] {
                            candidate[index] = true
                        }
                    } else {
                        candidate[index] = true
                    }
                }
            }
            index += 1
        }

        let dilateRadius = clamped > 0.65 ? 2 : 1
        var dilated = dilate(candidate, width: w, height: h, radius: dilateRadius)
        index = 0
        while index < pixelCount {
            if protected[index] {
                dilated[index] = false
            }
            index += 1
        }
        var cleanPaperMask = [Bool](repeating: false, count: pixelCount)
        index = 0
        while index < pixelCount {
            cleanPaperMask[index] = !ink[index] && !dilated[index]
            index += 1
        }
        let paperRGB = medianPaperColor(bytes: bytes, cleanMask: cleanPaperMask, pixelCount: pixelCount)
        var filled = 0
        var erasedPrinted = 0
        var row = 0
        while row < h {
            let start = row * w
            var leftClean = [Int](repeating: -1, count: w)
            var last = -1
            var col = 0
            while col < w {
                let idx = start + col
                if cleanPaperMask[idx] { last = col }
                leftClean[col] = last
                col += 1
            }
            var rightClean = [Int](repeating: -1, count: w)
            var next = -1
            col = w - 1
            while col >= 0 {
                let idx = start + col
                if cleanPaperMask[idx] { next = col }
                rightClean[col] = next
                col -= 1
            }
            col = 0
            while col < w {
                let idx = start + col
                if dilated[idx] {
                    let li = leftClean[col]
                    let ri = rightClean[col]
                    var outR: Float
                    var outG: Float
                    var outB: Float
                    if li >= 0 && ri >= 0 {
                        let lOffset = (start + li) * 4
                        let rOffset = (start + ri) * 4
                        let span = Float(ri - li)
                        let t = span > 0 ? Float(col - li) / span : 0
                        outR = Float(bytes[lOffset]) * (1 - t) + Float(bytes[rOffset]) * t
                        outG = Float(bytes[lOffset + 1]) * (1 - t) + Float(bytes[rOffset + 1]) * t
                        outB = Float(bytes[lOffset + 2]) * (1 - t) + Float(bytes[rOffset + 2]) * t
                    } else if li >= 0 {
                        let lOffset = (start + li) * 4
                        outR = Float(bytes[lOffset]); outG = Float(bytes[lOffset + 1]); outB = Float(bytes[lOffset + 2])
                    } else if ri >= 0 {
                        let rOffset = (start + ri) * 4
                        outR = Float(bytes[rOffset]); outG = Float(bytes[rOffset + 1]); outB = Float(bytes[rOffset + 2])
                    } else {
                        outR = paperRGB.0; outG = paperRGB.1; outB = paperRGB.2
                    }
                    bytes[idx * 4] = UInt8(max(0, min(255, outR)))
                    bytes[idx * 4 + 1] = UInt8(max(0, min(255, outG)))
                    bytes[idx * 4 + 2] = UInt8(max(0, min(255, outB)))
                    bytes[idx * 4 + 3] = 255
                    filled += 1
                    if candidate[idx] && printed[idx] { erasedPrinted += 1 }
                }
                col += 1
            }
            row += 1
        }
        guard let erasedImage = makeCGImage(from: bytes, width: w, height: h) else {
            throw CocoaError(.featureUnsupported)
        }
        let erasedRatio = inkCount > 0 ? Double(filled) / Double(inkCount) : 0
        let printedKept = printedInkCount > 0 ? max(0, 1 - Double(erasedPrinted) / Double(printedInkCount)) : 1
        let residual = max(0, 1 - erasedRatio)
        return EraseResult(erased: erasedImage, erasedRatio: min(1, erasedRatio), printedKeptRatio: printedKept, residualEstimate: residual, width: w, height: h)
    }

    private static func percentile(histogram: [Int], total: Int, fraction: Double) -> Float {
        guard total > 0 else { return 240 }
        let target = Int(Double(total) * fraction)
        var running = 0
        for value in 0..<256 {
            running += histogram[value]
            if running >= target { return Float(value) }
        }
        return 245
    }

    private static func fillMask(_ mask: inout [Bool], width: Int, height: Int, rect: CGRect) {
        let minX = max(0, Int(floor(rect.minX)))
        let maxX = min(width - 1, Int(ceil(rect.maxX)))
        let minY = max(0, Int(floor(rect.minY)))
        let maxY = min(height - 1, Int(ceil(rect.maxY)))
        guard minX <= maxX, minY <= maxY else { return }
        var y = minY
        while y <= maxY {
            let rowStart = y * width
            var x = minX
            while x <= maxX {
                mask[rowStart + x] = true
                x += 1
            }
            y += 1
        }
    }

    private static func protectStraightLines(_ printed: inout [Bool], ink: [Bool], width: Int, height: Int, bytes: [UInt8]) {
        let minHorizontal = max(48, width / 24)
        let minVertical = max(48, height / 24)
        let inkMean = meanLuminance(ink: ink, width: width, height: height, bytes: bytes)
        var y = 0
        while y < height {
            let rowStart = y * width
            var runStart = -1
            var gap = 0
            var x = 0
            while x < width {
                if ink[rowStart + x] && isNeutralDark(bytes, index: (rowStart + x) * 4) {
                    if runStart < 0 { runStart = x }
                    gap = 0
                } else if runStart >= 0 && gap < 1 {
                    gap += 1
                } else {
                    if runStart >= 0 && (x - runStart) >= minHorizontal {
                        let from = max(0, y - 1)
                        let to = min(height - 1, y + 1)
                        var yy = from
                        while yy <= to {
                            var xx = max(0, runStart - 2)
                            let end = min(width - 1, x + 1)
                            while xx <= end {
                                printed[yy * width + xx] = true
                                xx += 1
                            }
                            yy += 1
                        }
                    }
                    runStart = -1
                    gap = 0
                }
                x += 1
            }
            if runStart >= 0 && (width - runStart) >= minHorizontal {
                let from = max(0, y - 1)
                let to = min(height - 1, y + 1)
                var yy = from
                while yy <= to {
                    var xx = max(0, runStart - 2)
                    while xx < width {
                        printed[yy * width + xx] = true
                        xx += 1
                    }
                    yy += 1
                }
            }
            y += 1
        }
        var x = 0
        while x < width {
            var runStart = -1
            var gap = 0
            var y2 = 0
            while y2 < height {
                let idx = y2 * width + x
                if ink[idx] && isNeutralDark(bytes, index: idx * 4) {
                    if runStart < 0 { runStart = y2 }
                    gap = 0
                } else if runStart >= 0 && gap < 1 {
                    gap += 1
                } else {
                    if runStart >= 0 && (y2 - runStart) >= minVertical {
                        let from = max(0, x - 1)
                        let to = min(width - 1, x + 1)
                        var xx = from
                        while xx <= to {
                            var yy = max(0, runStart - 2)
                            let end = min(height - 1, y2 + 1)
                            while yy <= end {
                                printed[yy * width + xx] = true
                                yy += 1
                            }
                            xx += 1
                        }
                    }
                    runStart = -1
                    gap = 0
                }
                y2 += 1
            }
            if runStart >= 0 && (height - runStart) >= minVertical {
                let from = max(0, x - 1)
                let to = min(width - 1, x + 1)
                var xx = from
                while xx <= to {
                    var yy = max(0, runStart - 2)
                    while yy < height {
                        printed[yy * width + xx] = true
                        yy += 1
                    }
                    xx += 1
                }
            }
            x += 1
        }
        _ = inkMean
    }

    private static func meanLuminance(ink: [Bool], width: Int, height: Int, bytes: [UInt8]) -> Float {
        var sum: Float = 0
        var count = 0
        var idx = 0
        while idx < ink.count {
            if ink[idx] {
                let o = idx * 4
                sum += (Float(bytes[o]) * 0.299 + Float(bytes[o + 1]) * 0.587 + Float(bytes[o + 2]) * 0.114) / 255
                count += 1
            }
            idx += 1
        }
        return count > 0 ? sum / Float(count) : 0.5
    }

    private static func isNeutralDark(_ bytes: [UInt8], index: Int) -> Bool {
        let r = Float(bytes[index]) / 255
        let g = Float(bytes[index + 1]) / 255
        let b = Float(bytes[index + 2]) / 255
        let maxC = max(r, g, b)
        let minC = min(r, g, b)
        let sat = maxC > 0.01 ? (maxC - minC) / maxC : 0
        let lum = 0.299 * r + 0.587 * g + 0.114 * b
        return sat < 0.2 && lum < 0.75
    }

    private static func dilate(_ mask: [Bool], width: Int, height: Int, radius: Int) -> [Bool] {
        guard radius > 0 else { return mask }
        var output = mask
        var y = 0
        while y < height {
            let rowStart = y * width
            var x = 0
            while x < width {
                if mask[rowStart + x] {
                    let y0 = max(0, y - radius)
                    let y1 = min(height - 1, y + radius)
                    let x0 = max(0, x - radius)
                    let x1 = min(width - 1, x + radius)
                    var yy = y0
                    while yy <= y1 {
                        let base = yy * width
                        var xx = x0
                        while xx <= x1 {
                            output[base + xx] = true
                            xx += 1
                        }
                        yy += 1
                    }
                }
                x += 1
            }
            y += 1
        }
        return output
    }

    private static func medianPaperColor(bytes: [UInt8], cleanMask: [Bool], pixelCount: Int) -> (Float, Float, Float) {
        var rSum: Float = 0
        var gSum: Float = 0
        var bSum: Float = 0
        var count = 0
        let step = max(1, pixelCount / 20000)
        var idx = 0
        while idx < pixelCount {
            if cleanMask[idx] {
                let o = idx * 4
                rSum += Float(bytes[o])
                gSum += Float(bytes[o + 1])
                bSum += Float(bytes[o + 2])
                count += 1
            }
            idx += step
        }
        if count == 0 { return (250, 250, 247) }
        return (rSum / Float(count), gSum / Float(count), bSum / Float(count))
    }

    static func rgbaBytes(of image: CGImage, width: Int, height: Int) -> [UInt8]? {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let ok = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .high
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return ok ? bytes : nil
    }

    static func makeCGImage(from bytes: [UInt8], width: Int, height: Int) -> CGImage? {
        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}
