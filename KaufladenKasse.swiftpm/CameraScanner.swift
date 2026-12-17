import SwiftUI
import UIKit
import AVFoundation

// MARK: - Kamera-Steuerung

/// Steuert die Kamera zum Barcode-Scannen (AVFoundation).
/// VisionKit (DataScannerViewController) geht auf dem iPad der 7. Generation
/// (A10) nicht, deshalb AVCaptureSession + AVCaptureMetadataOutput.
final class CameraScannerModel: NSObject, ObservableObject, AVCaptureMetadataOutputObjectsDelegate {
    enum Status {
        case preparing
        case running
        case denied
        case unavailable
    }

    @Published var status: Status = .preparing
    @Published var position: AVCaptureDevice.Position = .back
    /// Kurzer grüner Blitz nach einem erkannten Artikel.
    @Published var flash = false

    let session = AVCaptureSession()

    /// Wird auf dem Hauptthread mit dem gelesenen Code aufgerufen.
    var onCode: ((String) -> Void)?
    /// Meldet, ob ein erkannter Artikel unbekannt war (für das ❓).
    var isKnown: ((String) -> Bool)?

    private let sessionQueue = DispatchQueue(label: "de.dennis.kaufladenkasse.kamera")
    private var configured = false
    private var wantsRunning = false
    private var flashWork: DispatchWorkItem?

    /// Entprellen: Derselbe Code wird erst wieder angenommen, wenn er
    /// mindestens so lange nicht mehr im Bild war.
    private let sameCodePause: TimeInterval = 1.5
    private var lastCode: String?
    private var lastSeen = Date.distantPast

    static let codeTypes: [AVMetadataObject.ObjectType] = [.code128, .ean13, .ean8]

    // MARK: Start / Stopp

    func start() {
        wantsRunning = true
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if granted {
                        if self.wantsRunning { self.configureAndRun() }
                    } else {
                        self.status = .denied
                    }
                }
            }
        default:
            status = .denied
        }
    }

    func stop() {
        wantsRunning = false
        sessionQueue.async { [session] in
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    func switchCamera() {
        let newPosition: AVCaptureDevice.Position = (position == .back) ? .front : .back
        position = newPosition
        guard status == .running || configured else { return }
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            self.session.beginConfiguration()
            self.replaceInput(position: newPosition)
            self.session.commitConfiguration()
        }
    }

    // MARK: Konfiguration (immer auf sessionQueue)

    private func configureAndRun() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            if !self.configured {
                self.session.beginConfiguration()
                if self.session.canSetSessionPreset(.high) {
                    self.session.sessionPreset = .high
                }
                let hasInput = self.replaceInput(position: .back)
                let output = AVCaptureMetadataOutput()
                var hasOutput = false
                if self.session.canAddOutput(output) {
                    self.session.addOutput(output)
                    output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
                    let wanted = CameraScannerModel.codeTypes.filter { output.availableMetadataObjectTypes.contains($0) }
                    output.metadataObjectTypes = wanted
                    hasOutput = !wanted.isEmpty
                }
                self.session.commitConfiguration()
                self.configured = true
                if !hasInput || !hasOutput {
                    DispatchQueue.main.async { self.status = .unavailable }
                    return
                }
            }
            if !self.session.isRunning {
                self.session.startRunning()
            }
            DispatchQueue.main.async {
                if self.status != .unavailable {
                    self.status = .running
                }
            }
        }
    }

    /// Tauscht den Kamera-Eingang. Gibt zurück, ob ein Eingang vorhanden ist.
    @discardableResult
    private func replaceInput(position: AVCaptureDevice.Position) -> Bool {
        for input in session.inputs {
            session.removeInput(input)
        }
        let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
            ?? AVCaptureDevice.default(for: .video)
        guard let device = device,
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            return !session.inputs.isEmpty
        }
        session.addInput(input)
        return true
    }

    // MARK: Erkennung

    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let object = metadataObjects.compactMap({ $0 as? AVMetadataMachineReadableCodeObject }).first,
              let raw = object.stringValue else { return }
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }

        let now = Date()
        let seenAgo = now.timeIntervalSince(lastSeen)
        lastSeen = now
        if code == lastCode && seenAgo < sameCodePause {
            // Code wird noch (oder wieder kurz) vor die Kamera gehalten.
            return
        }
        lastCode = code
        onCode?(code)

        if isKnown?(code) ?? true {
            showFlash()
        }
    }

    private func showFlash() {
        withAnimation(.easeOut(duration: 0.08)) {
            flash = true
        }
        flashWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeIn(duration: 0.3)) {
                self?.flash = false
            }
        }
        flashWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
    }
}

// MARK: - Vorschau

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.updateOrientation()
    }
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        return AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        return layer as! AVCaptureVideoPreviewLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateOrientation()
    }

    /// Dreht das Kamerabild passend zur Ausrichtung des iPads (Hoch-/Querformat).
    func updateOrientation() {
        guard let connection = previewLayer.connection else { return }
        let orientation = window?.windowScene?.interfaceOrientation ?? .portrait
        let angle: CGFloat
        switch orientation {
        case .portrait: angle = 90
        case .portraitUpsideDown: angle = 270
        case .landscapeLeft: angle = 180
        case .landscapeRight: angle = 0
        default: angle = 90
        }
        if connection.isVideoRotationAngleSupported(angle) {
            connection.videoRotationAngle = angle
        }
    }
}

// MARK: - Scan-Ansicht

struct CameraScanView: View {
    @ObservedObject var store: CheckoutStore
    @StateObject private var camera = CameraScannerModel()
    @Environment(\.dismiss) private var dismiss

    /// Zuletzt per Kamera gescannter Code (Rückmeldung kommt aus dem aktuellen Stand der Kasse).
    @State private var lastScannedCode: String? = nil

    private var lastProduct: Product? {
        guard let code = lastScannedCode else { return nil }
        return store.knownProduct(for: code)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()

                if camera.status == .denied || camera.status == .unavailable {
                    blockedView
                } else {
                    CameraPreview(session: camera.session)
                        .ignoresSafeArea()
                    scanFrame(size: geo.size)
                }

                // Grüner Blitz bei Erfolg
                Color.green.opacity(camera.flash ? 0.35 : 0)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                controls

                if let product = lastProduct, !store.showUnknown {
                    successBadge(product)
                        .allowsHitTesting(false)
                }

                FeedbackOverlay(store: store)

                VStack {
                    LookupLoadingBadge(store: store)
                    Spacer()
                }
                .allowsHitTesting(false)
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            camera.onCode = { [weak store] code in
                guard let store = store else { return }
                store.handleScan(code)
                lastScannedCode = code
            }
            camera.isKnown = { [weak store] code in
                store?.isKnownCode(code) ?? true
            }
            camera.start()
        }
        .onDisappear {
            camera.stop()
        }
    }

    // MARK: Teile

    private var controls: some View {
        VStack {
            HStack {
                // Kamera wechseln (nur Symbol)
                Button {
                    camera.switchCamera()
                    lastScannedCode = nil
                } label: {
                    Text("🔄")
                        .font(.system(size: 52))
                        .frame(width: 100, height: 100)
                        .background(Circle().fill(Color.white.opacity(0.9)))
                        .shadow(color: Color.black.opacity(0.25), radius: 5, x: 0, y: 3)
                }
                .buttonStyle(BounceButtonStyle())
                .accessibilityLabel("Kamera wechseln")
                .opacity(camera.status == .running ? 1 : 0.4)
                .disabled(camera.status != .running)

                Spacer()

                // Schließen (nur Symbol)
                Button {
                    dismiss()
                } label: {
                    Text("✖️")
                        .font(.system(size: 52))
                        .frame(width: 100, height: 100)
                        .background(Circle().fill(Color.white.opacity(0.9)))
                        .shadow(color: Color.black.opacity(0.25), radius: 5, x: 0, y: 3)
                }
                .buttonStyle(BounceButtonStyle())
                .accessibilityLabel("Schließen")
            }
            Spacer()
            HStack {
                Spacer()
                // Summe, damit man beim Scannen sieht, dass es weitergeht
                Text(Money.format(store.total))
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.toyGreen.opacity(0.9)))
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.total)
            }
        }
        .padding(24)
    }

    private func scanFrame(size: CGSize) -> some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .strokeBorder(camera.flash ? Color.green : Color.white.opacity(0.9), lineWidth: 8)
            .frame(width: min(size.width * 0.7, 640), height: min(size.height * 0.38, 280))
            .shadow(color: Color.black.opacity(0.3), radius: 6)
            .allowsHitTesting(false)
    }

    private func successBadge(_ product: Product) -> some View {
        VStack {
            Spacer()
            HStack(spacing: 16) {
                ProductArtwork(product: product, size: 96)
                Text("✅")
                    .font(.system(size: 60))
                Text(Money.format(product.price))
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color.white.opacity(0.92))
            )
            .padding(.bottom, 24)
        }
        .transition(.scale.combined(with: .opacity))
    }

    private var blockedView: some View {
        VStack(spacing: 20) {
            ZStack {
                Text("📷")
                    .font(.system(size: 180))
                Text("🚫")
                    .font(.system(size: 120))
                    .offset(x: 70, y: 50)
            }
            if camera.status == .denied {
                // Hinweis für Erwachsene
                Text("Kamera nicht erlaubt. Einstellungen → KaufladenKasse → Kamera")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
    }
}
