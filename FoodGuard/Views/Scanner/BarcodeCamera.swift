import SwiftUI
import AVFoundation

struct BarcodeCamera: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onError: (String) -> Void
    func makeUIViewController(context: Context) -> BarcodeCameraController {
        let controller = BarcodeCameraController()
        controller.onCode = onCode
        controller.onError = onError
        return controller
    }
    func updateUIViewController(_ controller: BarcodeCameraController, context: Context) {}
    static func dismantleUIViewController(_ controller: BarcodeCameraController, coordinator: ()) { controller.stop() }
}

final class BarcodeCameraController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: (String) -> Void = { _ in }
    var onError: (String) -> Void = { _ in }
    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "foodguard.camera")
    private var preview: AVCaptureVideoPreviewLayer?
    private var stopped = false
    private var delivered = false
    override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = .black
        AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
            guard let self = self else { return }
            if allowed { self.queue.async { self.configure() } }
            else { DispatchQueue.main.async { self.onError("Brak dostępu do aparatu. Włącz go w Ustawieniach lub wpisz kod ręcznie.") } }
        }
    }
    private func configure() {
        guard !stopped else { return }
        guard let device = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) else {
            DispatchQueue.main.async { self.onError("Aparat jest niedostępny. Wpisz kod ręcznie.") }; return
        }
        session.beginConfiguration(); session.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { session.commitConfiguration(); return }
        session.addOutput(output); output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.ean8, .ean13, .upce, .code128].filter { output.availableMetadataObjectTypes.contains($0) }
        session.commitConfiguration()
        DispatchQueue.main.async {
            let layer = AVCaptureVideoPreviewLayer(session: self.session); layer.videoGravity = .resizeAspectFill
            self.preview = layer; self.view.layer.addSublayer(layer); layer.frame = self.view.bounds
        }
        if !stopped { session.startRunning() }
    }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); preview?.frame = view.bounds }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !delivered, let value = (metadataObjects.first as? AVMetadataMachineReadableCodeObject)?.stringValue else { return }
        delivered = true; stop(); onCode(value)
    }
    func stop() { queue.async { self.stopped = true; if self.session.isRunning { self.session.stopRunning() } } }
}
