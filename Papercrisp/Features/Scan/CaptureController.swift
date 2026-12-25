import Foundation
import AVFoundation
import Vision
import UIKit
import PDFKit
import Combine
import SwiftUI

final class CaptureController: NSObject, ObservableObject {
    @Published var isAuthorized: Bool = false
    @Published var permissionDenied: Bool = false
    @Published var cameraAvailable: Bool = false
    @Published var isRunning: Bool = false
    @Published var quad: [CGPoint] = []
    @Published var stability: Double = 0
    @Published var isStable: Bool = false
    @Published var flashOn: Bool = false
    @Published var autoShutter: Bool = true
    @Published var isCapturing: Bool = false
    @Published var captureCount: Int = 0

    var onCapture: ((UIImage) -> Void)?

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "papercrisp.capture", qos: .userInitiated)
    private var configured = false
    private var lastProcessTime: CFAbsoluteTime = 0
    private var lastQuad: [CGPoint] = []
    private var stableFrames = 0
    private let requiredStableFrames = 4
    private var lastCaptureTime: CFAbsoluteTime = 0
    private var capturedQuad: [CGPoint]?

    func requestAccessAndConfigure() async {
        guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil else {
            await MainActor.run {
                cameraAvailable = false
                permissionDenied = false
                isAuthorized = false
            }
            return
        }
        await MainActor.run { cameraAvailable = true }
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            await MainActor.run {
                isAuthorized = true
                permissionDenied = false
            }
            configureIfNeeded()
            start()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            await MainActor.run {
                isAuthorized = granted
                permissionDenied = !granted
            }
            if granted {
                configureIfNeeded()
                start()
            }
        case .denied, .restricted:
            await MainActor.run {
                isAuthorized = false
                permissionDenied = true
            }
        @unknown default:
            await MainActor.run {
                isAuthorized = false
                permissionDenied = true
            }
        }
    }

    private func configureIfNeeded() {
        guard !configured else { return }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else {
            DispatchQueue.main.async { [weak self] in
                self?.cameraAvailable = false
                self?.isAuthorized = false
            }
            return
        }
        configured = true
        session.beginConfiguration()
        session.sessionPreset = .photo
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }
        if let connection = videoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        session.commitConfiguration()
    }

    func start() {
        guard configured else { return }
        let session = self.session
        queue.async {
            if !session.isRunning { session.startRunning() }
            DispatchQueue.main.async { [weak self] in
                self?.isRunning = session.isRunning
            }
        }
    }

    func stop() {
        let session = self.session
        queue.async {
            if session.isRunning { session.stopRunning() }
            DispatchQueue.main.async { [weak self] in
                self?.isRunning = false
                self?.isStable = false
                self?.stability = 0
                self?.quad = []
            }
        }
    }

    func toggleTorch() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back), device.hasTorch else { return }
        let next = !flashOn
        do {
            try device.lockForConfiguration()
            device.torchMode = next ? .on : .off
            device.unlockForConfiguration()
            flashOn = next
        } catch {
            flashOn = false
        }
    }

    func setAutoShutter(_ enabled: Bool) {
        autoShutter = enabled
        if !enabled {
            stableFrames = 0
            stability = 0
            isStable = false
        }
    }

    func captureNow(auto: Bool = false) {
        guard !isCapturing, configured, session.isRunning else { return }
        isCapturing = true
        stableFrames = 0
        stability = 0
        isStable = false
        lastCaptureTime = CFAbsoluteTimeGetCurrent()
        if auto { capturedQuad = quad }
        let settings = AVCapturePhotoSettings()
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back), device.hasTorch, flashOn {
            settings.flashMode = .on
        }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    private func handleSegmentation(_ newQuad: [CGPoint]) {
        if let captured = capturedQuad {
            if newQuad.count != 4 {
                capturedQuad = nil
            } else if quadDistance(captured, newQuad) > 0.11 || abs(polygonArea(captured) - polygonArea(newQuad)) > 0.18 {
                capturedQuad = nil
            } else {
                quad = newQuad
                stability = 0
                isStable = false
                return
            }
        }
        quad = newQuad
        guard newQuad.count == 4 else {
            stableFrames = 0
            stability = 0
            isStable = false
            lastQuad = []
            return
        }
        let drift: Double
        if lastQuad.count == 4 {
            drift = quadDistance(lastQuad, newQuad)
        } else {
            drift = 1
        }
        lastQuad = newQuad
        let area = polygonArea(newQuad)
        let ok = drift < 0.018 && area > 0.20 && area < 0.96
        stableFrames = ok ? min(stableFrames + 1, requiredStableFrames) : max(stableFrames - 2, 0)
        stability = Double(stableFrames) / Double(requiredStableFrames)
        isStable = stableFrames >= requiredStableFrames
        let now = CFAbsoluteTimeGetCurrent()
        if isStable && autoShutter && !isCapturing && (now - lastCaptureTime) > 1.4 {
            captureNow(auto: true)
        }
    }

    private func quadDistance(_ a: [CGPoint], _ b: [CGPoint]) -> Double {
        guard a.count == 4, b.count == 4 else { return 1 }
        var maxDistance = 0.0
        for index in 0..<4 {
            let dx = Double(a[index].x - b[index].x)
            let dy = Double(a[index].y - b[index].y)
            maxDistance = max(maxDistance, hypot(dx, dy))
        }
        return maxDistance
    }

    private func polygonArea(_ pts: [CGPoint]) -> Double {
        guard pts.count == 4 else { return 0 }
        var area = 0.0
        for index in 0..<4 {
            let next = (index + 1) % 4
            area += Double(pts[index].x * pts[next].y - pts[next].x * pts[index].y)
        }
        return abs(area) / 2
    }
}

extension CaptureController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CFAbsoluteTimeGetCurrent()
        if now - lastProcessTime < 0.11 { return }
        lastProcessTime = now
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let request = VNDetectDocumentSegmentationRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return
        }
        let points: [CGPoint]
        if let observation = request.results?.first {
            points = [observation.topLeft, observation.topRight, observation.bottomRight, observation.bottomLeft]
        } else {
            points = []
        }
        DispatchQueue.main.async { [weak self] in
            self?.handleSegmentation(points)
        }
    }
}

extension CaptureController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap { UIImage(data: $0) }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isCapturing = false
            if let image {
                self.captureCount += 1
                if UIDevice.current.userInterfaceIdiom != .pad {
                    let generator = UIImpactFeedbackGenerator(style: .light)
                    generator.impactOccurred()
                }
                self.onCapture?(image)
            }
        }
    }
}

final class CameraPreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let connection = previewLayer.connection, connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewUIView {
        let view = CameraPreviewUIView()
        view.backgroundColor = .black
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        if let connection = view.previewLayer.connection, connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        return view
    }

    func updateUIView(_ uiView: CameraPreviewUIView, context: Context) {
        if uiView.previewLayer.session !== session {
            uiView.previewLayer.session = session
        }
    }
}

enum PDFPageRenderer {
    static func render(url: URL, maxDimension: CGFloat = 2200) -> [UIImage] {
        let didStart = url.startAccessingSecurityScopedResource()
        defer { if didStart { url.stopAccessingSecurityScopedResource() } }
        guard let document = PDFDocument(url: url) else { return [] }
        var images: [UIImage] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            let bounds = page.bounds(for: .mediaBox)
            let longest = max(bounds.width, bounds.height)
            guard longest > 0 else { continue }
            let scale = min(2.0, maxDimension / longest)
            let size = CGSize(width: max(1, floor(bounds.width * scale)), height: max(1, floor(bounds.height * scale)))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let image = renderer.image { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: size))
                let cg = context.cgContext
                cg.saveGState()
                cg.translateBy(x: 0, y: size.height)
                cg.scaleBy(x: scale, y: -scale)
                page.draw(with: .mediaBox, to: cg)
                cg.restoreGState()
            }
            images.append(image)
        }
        return images
    }
}
