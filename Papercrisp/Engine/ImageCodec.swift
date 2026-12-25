import UIKit
import CoreGraphics
import CryptoKit

enum ImageCodec {
    static func normalized(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up && image.scale == 1 { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: image.size))
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    static func cgImage(from image: UIImage) -> CGImage? {
        normalized(image).cgImage
    }

    static func cgImage(from data: Data) -> CGImage? {
        guard let image = UIImage(data: data) else { return nil }
        return normalized(image).cgImage
    }

    static func uiImage(from cg: CGImage) -> UIImage {
        UIImage(cgImage: cg)
    }

    static func jpegData(_ cg: CGImage, quality: CGFloat = 0.9) -> Data? {
        UIImage(cgImage: cg).jpegData(compressionQuality: quality)
    }

    static func pngData(_ cg: CGImage) -> Data? {
        UIImage(cgImage: cg).pngData()
    }

    static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let newSize = CGSize(width: floor(image.size.width * scale), height: floor(image.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: newSize))
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    static func resized(_ cg: CGImage, maxDimension: CGFloat) -> CGImage? {
        let longest = max(CGFloat(cg.width), CGFloat(cg.height))
        guard longest > maxDimension, longest > 0 else { return cg }
        let scale = maxDimension / longest
        let newSize = CGSize(width: floor(CGFloat(cg.width) * scale), height: floor(CGFloat(cg.height) * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: newSize))
            UIImage(cgImage: cg).draw(in: CGRect(origin: .zero, size: newSize))
        }
        return image.cgImage
    }

    static func rotate(_ cg: CGImage, clockwise: Bool) -> CGImage? {
        let size = CGSize(width: cg.width, height: cg.height)
        let rotatedSize = CGSize(width: size.height, height: size.width)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: rotatedSize, format: format)
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: rotatedSize))
            let ctx = context.cgContext
            ctx.translateBy(x: rotatedSize.width / 2, y: rotatedSize.height / 2)
            ctx.rotate(by: clockwise ? .pi / 2 : -.pi / 2)
            ctx.translateBy(x: -size.width / 2, y: -size.height / 2)
            ctx.draw(cg, in: CGRect(origin: .zero, size: size))
        }
        return image.cgImage
    }

    static func grayscalePixels(_ cg: CGImage, width: Int, height: Int) -> [UInt8]? {
        var bytes = [UInt8](repeating: 0, count: width * height)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let ok = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return ok ? bytes : nil
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func jpegBase64(_ image: UIImage, maxDimension: CGFloat = 1536, quality: CGFloat = 0.8) -> String? {
        let resized = self.resized(normalized(image), maxDimension: maxDimension)
        return resized.jpegData(compressionQuality: quality)?.base64EncodedString()
    }

    static func jpegBase64(_ cg: CGImage, maxDimension: CGFloat = 1536, quality: CGFloat = 0.8) -> String? {
        guard let small = self.resized(cg, maxDimension: maxDimension) else { return nil }
        return jpegData(small, quality: quality)?.base64EncodedString()
    }
}
