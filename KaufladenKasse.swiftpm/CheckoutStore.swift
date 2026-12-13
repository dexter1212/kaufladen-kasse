import SwiftUI
import AudioToolbox

struct CartLine: Identifiable {
    let product: Product
    var quantity: Int

    var id: String { product.id }
    var total: Int { product.price * quantity }
}

/// Der Zustand der Kasse: gescannte Artikel, Summe und kurze Rückmeldungen.
final class CheckoutStore: ObservableObject {
    @Published private(set) var lines: [CartLine] = []
    /// Zuletzt gescannter/getippter Artikel (für eine kleine Hüpf-Animation).
    @Published private(set) var highlightedID: String? = nil
    /// Zuletzt empfangener Barcode (klein angezeigt, hilft beim Einrichten des Scanners).
    @Published private(set) var lastCode: String = ""
    @Published private(set) var showUnknown = false
    @Published private(set) var showGoodbye = false
    @Published var soundOn = true

    private var highlightWork: DispatchWorkItem?
    private var unknownWork: DispatchWorkItem?
    private var goodbyeWork: DispatchWorkItem?

    var total: Int {
        return lines.reduce(0) { $0 + $1.total }
    }

    // MARK: Eingaben

    /// Wird vom Scanner (und der Tastatur) mit dem gelesenen Code aufgerufen.
    func handleScan(_ rawCode: String) {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }
        lastCode = code
        if let product = Catalog.product(forBarcode: code) {
            add(product)
        } else {
            reportUnknown()
        }
    }

    /// Fügt einen Artikel hinzu (Scan oder Tippen auf die Kachel).
    func add(_ product: Product) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
            if let index = lines.firstIndex(where: { $0.product.id == product.id }) {
                lines[index].quantity += 1
            } else {
                lines.insert(CartLine(product: product, quantity: 1), at: 0)
            }
            highlightedID = product.id
        }
        highlightWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.25)) {
                self?.highlightedID = nil
            }
        }
        highlightWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
        play(1057)
    }

    /// "Neuer Kunde": alles löschen.
    func newCustomer() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            lines = []
            highlightedID = nil
            showGoodbye = true
        }
        goodbyeWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.3)) {
                self?.showGoodbye = false
            }
        }
        goodbyeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9, execute: work)
        play(1004)
    }

    private func reportUnknown() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
            showUnknown = true
        }
        unknownWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.3)) {
                self?.showUnknown = false
            }
        }
        unknownWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3, execute: work)
        play(1053)
    }

    private func play(_ soundID: UInt32) {
        guard soundOn else { return }
        AudioServicesPlaySystemSound(SystemSoundID(soundID))
    }
}
