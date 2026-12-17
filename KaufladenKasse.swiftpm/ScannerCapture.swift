import SwiftUI
import UIKit

/// Fängt die Eingabe eines Bluetooth-Barcode-Scanners ab (Tastatur-/HID-Modus).
///
/// Der Scanner "tippt" den Code und schickt danach Enter. Diese unsichtbare
/// View ist First Responder und nimmt die Zeichen über UIKeyInput.insertText
/// entgegen, bis Enter kommt. Unter iPadOS 18 / Swift Playgrounds bekommen
/// einfache UIViews ohne UIKeyInput oft keine Hardware-Tastatur-Eingaben,
/// deshalb ist die View ein echtes Texteingabe-Ziel. Die Bildschirmtastatur
/// und die Shortcut-Leiste werden durch eine leere inputView und leere
/// Button-Gruppen unterdrückt.
struct ScannerCapture: UIViewRepresentable {
    var onScan: (String) -> Void
    /// Solange z. B. die Kamera-Ansicht oder die Eltern-Ansicht offen ist,
    /// holt sich die View den Fokus nicht zurück.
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

final class ScannerCaptureView: UIView, UIKeyInput {
    var onScan: ((String) -> Void)?

    private var buffer = ""
    private var lastKeyTime = Date.distantPast
    private var keepAliveTimer: Timer?
    /// Leere Eingabe-Ansicht: verhindert, dass die Bildschirmtastatur erscheint.
    private let emptyInputView = UIView(frame: .zero)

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

    override var inputView: UIView? { return emptyInputView }

    // MARK: UITextInputTraits (keine Autokorrektur o. Ä. durch das System)

    var autocorrectionType: UITextAutocorrectionType = .no
    var spellCheckingType: UITextSpellCheckingType = .no
    var autocapitalizationType: UITextAutocapitalizationType = .none
    var smartQuotesType: UITextSmartQuotesType = .no
    var smartDashesType: UITextSmartDashesType = .no
    var smartInsertDeleteType: UITextSmartInsertDeleteType = .no
    var keyboardType: UIKeyboardType = .asciiCapable

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = true
        inputAssistantItem.leadingBarButtonGroups = []
        inputAssistantItem.trailingBarButtonGroups = []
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

    /// Touches gehen immer an die SwiftUI-Oberfläche darunter.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        return nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        keepAliveTimer?.invalidate()
        keepAliveTimer = nil
        if window != nil {
            claimFocus()
            // SwiftUI kann beim ersten Layout den Fokus wieder wegnehmen.
            DispatchQueue.main.async { [weak self] in
                self?.claimFocus()
            }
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

    // MARK: UIKeyInput

    var hasText: Bool { return !buffer.isEmpty }

    /// Hier kommen die Zeichen des Scanners (und einer Hardware-Tastatur) an.
    func insertText(_ text: String) {
        for character in text {
            if character == "\n" || character == "\r" || character == "\t" || character.isNewline {
                finishCode()
            } else {
                append(String(character))
            }
        }
    }

    func deleteBackward() {
        if !buffer.isEmpty {
            buffer.removeLast()
        }
    }

    // MARK: Hardware-Tasten

    /// Nur Enter/Tab werden hier abgefangen. Alle anderen Tasten gehen an
    /// super, damit sie über insertText ankommen (keine doppelte Erfassung).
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
                unhandled.insert(press)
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
        buffer += chars
    }

    private func finishCode() {
        let code = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        buffer = ""
        if !code.isEmpty {
            onScan?(code)
        }
    }
}
