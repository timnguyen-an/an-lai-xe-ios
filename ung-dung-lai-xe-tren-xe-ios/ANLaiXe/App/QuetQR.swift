import SwiftUI
import UIKit
import AVFoundation

/// Quet QR phieu bang camera (AVFoundation). Tra chuoi quet duoc mot lan roi dong.
struct QuetQR: UIViewControllerRepresentable {
    let xong: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(xong: xong) }

    func makeUIViewController(context: Context) -> QuetVC {
        let vc = QuetVC()
        vc.delegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: QuetVC, context: Context) {}

    final class Coordinator: NSObject, QuetVCDelegate {
        let xong: (String) -> Void
        private var daTra = false
        init(xong: @escaping (String) -> Void) { self.xong = xong }
        func quetDuoc(_ s: String) {
            guard !daTra else { return }
            daTra = true
            xong(s)
        }
    }
}

protocol QuetVCDelegate: AnyObject { func quetDuoc(_ s: String) }

final class QuetVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    weak var delegate: QuetVCDelegate?
    private let phien = AVCaptureSession()
    private var lop: AVCaptureVideoPreviewLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        guard let may = AVCaptureDevice.default(for: .video),
              let vao = try? AVCaptureDeviceInput(device: may), phien.canAddInput(vao) else { baoLoi(); return }
        phien.addInput(vao)
        let ra = AVCaptureMetadataOutput()
        guard phien.canAddOutput(ra) else { baoLoi(); return }
        phien.addOutput(ra)
        ra.setMetadataObjectsDelegate(self, queue: .main)
        ra.metadataObjectTypes = [.qr]
        let l = AVCaptureVideoPreviewLayer(session: phien)
        l.videoGravity = .resizeAspectFill
        l.frame = view.layer.bounds
        view.layer.addSublayer(l)
        lop = l
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in self?.phien.startRunning() }
    }

    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); lop?.frame = view.layer.bounds }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if phien.isRunning { phien.stopRunning() }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let o = objects.first as? AVMetadataMachineReadableCodeObject, let s = o.stringValue else { return }
        if phien.isRunning { phien.stopRunning() }
        delegate?.quetDuoc(s)
    }

    private func baoLoi() {
        let l = UILabel()
        l.text = "Không mở được camera · Keine Kamera"
        l.textColor = .white; l.textAlignment = .center; l.numberOfLines = 0
        l.frame = view.bounds
        view.addSubview(l)
    }
}
