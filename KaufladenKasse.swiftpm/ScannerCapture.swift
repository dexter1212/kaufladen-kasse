import SwiftUI
import UIKit

/// Fängt die Eingabe eines Bluetooth-Barcode-Scanners ab (Tastatur-/HID-Modus).
///
/// Der Scanner "tippt" den Code und schickt danach Enter. Diese unsichtbare
/// UIKit-View ist First Responder und sammelt die Zeichen in `pressesBegan`
/// ein, bis Enter kommt. Weil sie kein Texteingabefeld ist, erscheint
/// niemals die Bildschirmtastatur.
struct ScannerCapture: UIViewRepresentable {
    var onScan: (String) -> Void
    /// Solange z. B. die Kamera-Ansicht offen ist, holt sich die View den
    /// Fokus nicht zurück.
    var paused: Bool = false

    func makeUIView(context: Context) -> ScannerCaptureView {
        let view = ScannerCaptureView()
        view.onScan = onScan
        view.isPaused = paused
        return view
    }

    func updateUIView(_ uiView: ScannerCaptureView, context: Context) {
        uiView.onScan = onScan
        uiView.isPaused = paused
        if !paused {
            uiView.claimFocus()
        }
    }
}

final class ScannerCaptureView: UIView {
    var onScan: ((String) -> Void)?

    private var buffer = ""
    private var lastKeyTime = Date.distantPast
    private var keepAliveTimer: Timer?

    var isPaused = false {
        didSet {
            if isPaused {
                buffer = ""
                if isFirstResponder {
                    _ = resignFirstResponder()
                }
            } else {
                claimFocus()
            }
        }
    }

    /// Pause zwischen zwei Zeichen, ab der der Puffer verworfen wird
    /// (schützt vor einzelnen versehentlichen Tastendrücken).
    private let maxKeyGap: TimeInterval = 1.0

    override var canBecomeFirstResponder: Bool { return true }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appBecameActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) wird nicht verwendet")
    }

    deinit {
        keepAliveTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        keepAliveTimer?.invalidate()
        keepAliveTimer = nil
        if window != nil {
            claimFocus()
            // Holt sich den Fokus zurück, falls er mal verloren geht.
            keepAliveTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.claimFocus()
            }
        }
    }

    @objc private func appBecameActive() {
        claimFocus()
    }

    func claimFocus() {
        if !isPaused && window != nil && !isFirstResponder {
            _ = becomeFirstResponder()
        }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var unhandled = Set<UIPress>()
        for press in presses {
            guard let key = press.key else {
                unhandled.insert(press)
                continue
            }
            switch key.keyCode {
            case .keyboardReturnOrEnter, .keypadEnter, .keyboardTab:
                finishCode()
            default:
                let chars = key.characters
                if chars.isEmpty || key.modifierFlags.contains(.command) || key.modifierFlags.contains(.control) {
                    unhandled.insert(press)
                } else {
                    append(chars)
                }
            }
        }
        if !unhandled.isEmpty {
            super.pressesBegan(unhandled, with: event)
        }
    }

    private func append(_ chars: String) {
        let now = Date()
        if now.timeIntervalSince(lastKeyTime) > maxKeyGap {
            buffer = ""
        }
        lastKeyTime = now
        buffer += chars.filter { !$0.isNewline }
    }

    private func finishCode() {
        let code = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        buffer = ""
        if !code.isEmpty {
            onScan?(code)
        }
    }
}
