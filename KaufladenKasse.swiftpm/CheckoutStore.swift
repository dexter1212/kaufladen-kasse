import SwiftUI
import AudioToolbox
import UIKit

struct CartLine: Identifiable {
    var product: Product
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
    /// Eltern-Ansicht (gelernte EAN-Produkte, Preise anpassen).
    @Published var showParentView = false
    /// EANs, die gerade zum ersten Mal im Internet gesucht werden (für die Ladeanzeige).
    @Published private(set) var loadingEANs: Set<String> = []
    /// Gelernte EAN-Produkte (für die Eltern-Ansicht).
    @Published private(set) var learnedProducts: [LearnedProduct] = []

    private let cache = LearnedProductCache.shared
    private let lookupService = EANLookupService()
    /// Ergebnisse, die bei Netzwerkfehlern nur für diese Sitzung gelten (nicht gespeichert).
    private var sessionProducts: [String: LearnedProduct] = [:]
    private var lookupsInFlight: Set<String> = []
    /// Letzter Versuch pro EAN, damit bei fehlendem Internet nicht jeder Scan neu wartet.
    private var lastAttempt: [String: Date] = [:]
    private let retryPause: TimeInterval = 20
    /// Wird beim Zurücksetzen erhöht; Ergebnisse älterer Abrufe werden dann verworfen.
    private var cacheGeneration = 0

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
            return
        }
        if let ean = EAN.normalizedValidCode(code) {
            handleEAN(ean)
            return
        }
        reportUnknown()
    }

    /// true, wenn der Code ein Demo-Artikel oder eine gültige EAN ist (für den grünen Blitz der Kamera).
    func isKnownCode(_ rawCode: String) -> Bool {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if Catalog.product(forBarcode: code) != nil { return true }
        return EAN.normalizedValidCode(code) != nil
    }

    /// Artikel zu einem Code, falls bekannt (Demo-Artikel oder bereits gelerntes EAN-Produkt).
    func knownProduct(for rawCode: String) -> Product? {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if let product = Catalog.product(forBarcode: code) { return product }
        guard let ean = EAN.normalizedValidCode(code) else { return nil }
        if let learned = cache.product(for: ean) ?? sessionProducts[ean] {
            return Product.fromLearned(learned)
        }
        if let line = lines.first(where: { $0.product.barcode == ean }) {
            return line.product
        }
        if lookupsInFlight.contains(ean) {
            return Product.fromLearned(placeholder(for: ean))
        }
        return nil
    }

    /// Aktueller Stand eines Artikels (z. B. wenn Bild oder Preis inzwischen geladen wurden).
    func currentProduct(for product: Product) -> Product {
        return knownProduct(for: product.barcode) ?? product
    }

    // MARK: EAN-Produkte aus dem Internet

    private func handleEAN(_ ean: String) {
        if let learned = cache.product(for: ean) {
            // Schon gelernt: sofort und ohne Internet.
            add(Product.fromLearned(learned))
            var refresh = learned.needsRefresh
            if learned.status == .notFound, Date().timeIntervalSince(learned.updatedAt) > 7 * 24 * 3600 {
                refresh = true
            }
            // Leerer Ersatz-Eintrag ohne Bild und ohne echten Preis (z. B. Brettspiel, das früher
            // online nicht gefunden wurde): beim nächsten Scan erneut nachladen (mit Pause).
            // Ein von den Eltern selbst festgelegter Preis bleibt dabei immer erhalten.
            if !EANLookupService.isISBN(ean), !learned.priceIsCustom,
               learned.imageFile == nil, !learned.priceFromOpenPrices,
               Date().timeIntervalSince(learned.updatedAt) > retryPause {
                refresh = true
            }
            // Bücher ohne Cover oder noch ohne DNB-Preis/Titel (z. B. vorher mit Ersatzpreis gecacht): nachladen.
            if EANLookupService.isISBN(ean) {
                if learned.imageFile == nil || (!learned.priceIsCustom && learned.source != "DNB") {
                    refresh = true
                }
            }
            if refresh {
                startLookup(ean, showLoading: false)
            }
            return
        }
        if let session = sessionProducts[ean] {
            add(Product.fromLearned(session))
            startLookup(ean, showLoading: false)
            return
        }
        if lookupsInFlight.contains(ean) {
            // Wird schon geladen: trotzdem sofort buchen.
            add(Product.fromLearned(placeholder(for: ean)))
            return
        }
        // Neu: sofort mit stabilem Ersatzpreis buchen, Bild/Preis kommen gleich nach.
        add(Product.fromLearned(placeholder(for: ean)))
        startLookup(ean, showLoading: true)
    }

    private func placeholder(for ean: String) -> LearnedProduct {
        return LearnedProduct(
            ean: ean,
            name: "Artikel",
            price: EAN.fallbackPrice(for: ean),
            priceIsCustom: false,
            priceFromOpenPrices: false,
            imageFile: nil,
            source: "",
            status: .offline,
            needsRefresh: true,
            updatedAt: Date()
        )
    }

    private func startLookup(_ ean: String, showLoading: Bool) {
        guard !lookupsInFlight.contains(ean) else { return }
        if !showLoading, let last = lastAttempt[ean], Date().timeIntervalSince(last) < retryPause {
            return
        }
        lookupsInFlight.insert(ean)
        lastAttempt[ean] = Date()
        if showLoading {
            loadingEANs.insert(ean)
        }
        let service = lookupService
        let generation = cacheGeneration
        Task { [weak self] in
            async let infoTask = service.fetchProductInfo(ean: ean)
            let priceTask = Task { await service.fetchPrice(ean: ean) }
            let info = await infoTask
            let price: PriceResult
            if info.priceEuros != nil {
                // DNB, Hugendubel oder Alternate haben schon einen Preis geliefert: Open Prices sparen.
                priceTask.cancel()
                price = PriceResult(euros: nil, networkError: false)
            } else {
                price = await priceTask.value
            }
            // Ergebnisse immer auf dem Hauptthread in die Kasse übernehmen.
            DispatchQueue.main.async { [weak self] in
                self?.finishLookup(ean, info: info, price: price, generation: generation)
            }
        }
    }

    private func finishLookup(_ ean: String, info: ProductInfoResult, price: PriceResult, generation: Int) {
        guard generation == cacheGeneration else { return }
        lookupsInFlight.remove(ean)
        loadingEANs.remove(ean)

        let previous = cache.product(for: ean) ?? sessionProducts[ean]
        var learned = previous ?? placeholder(for: ean)

        switch info.outcome {
        case .found:
            learned.status = .found
            if let name = info.name { learned.name = name }
            learned.source = info.source ?? learned.source
            if let data = info.imageData, let file = cache.saveImage(data, for: ean) {
                learned.imageFile = file
            }
        case .notFound:
            if learned.status != .found {
                learned.status = .notFound
                learned.source = "nicht gefunden"
            }
        case .networkError:
            break
        }

        let fetchedEuros = info.priceEuros ?? price.euros
        if let euros = fetchedEuros, !learned.priceIsCustom {
            learned.price = euros
            learned.priceFromOpenPrices = true
        }

        // Später erneut versuchen, wenn etwas wegen Netzwerk fehlte.
        let infoIncomplete = info.outcome == .networkError
            || (info.outcome == .found && info.imageFailed && learned.imageFile == nil)
            || (info.outcome == .found && info.metaFailed && !learned.priceFromOpenPrices)
        let priceIncomplete = fetchedEuros == nil && price.networkError && !learned.priceFromOpenPrices
        learned.needsRefresh = infoIncomplete || priceIncomplete
        learned.updatedAt = Date()

        if learned.status == .offline && learned.needsRefresh {
            // Netzwerkfehler: nur für diese Sitzung merken, nicht dauerhaft speichern.
            sessionProducts[ean] = learned
        } else {
            sessionProducts[ean] = nil
            cache.store(learned)
            learnedProducts = cache.sortedProducts
        }
        refreshCartLines()
    }

    /// Übernimmt neue Bilder/Preise in bereits gebuchte Zeilen.
    private func refreshCartLines() {
        for index in lines.indices {
            let barcode = lines[index].product.barcode
            if let learned = cache.product(for: barcode) ?? sessionProducts[barcode] {
                lines[index].product = Product.fromLearned(learned)
            }
        }
    }

    // MARK: Für Eltern

    func loadLearnedProducts() {
        learnedProducts = cache.sortedProducts
    }

    func learnedImage(_ product: LearnedProduct) -> UIImage? {
        guard let file = product.imageFile else { return nil }
        return cache.image(named: file)
    }

    func cachedImage(named fileName: String) -> UIImage? {
        return cache.image(named: fileName)
    }

    /// Eltern legen den Preis selbst fest (ganze Euro, mindestens 1).
    func setCustomPrice(_ price: Int, for ean: String) {
        guard var learned = cache.product(for: ean) ?? sessionProducts[ean] else { return }
        learned.price = min(max(price, 1), 99)
        learned.priceIsCustom = true
        learned.updatedAt = Date()
        sessionProducts[ean] = nil
        cache.store(learned)
        learnedProducts = cache.sortedProducts
        refreshCartLines()
    }

    /// Löscht alle gelernten EAN-Produkte samt Bildern.
    func resetLearnedProducts() {
        cacheGeneration += 1
        lookupsInFlight = []
        loadingEANs = []
        cache.removeAll()
        sessionProducts = [:]
        lastAttempt = [:]
        learnedProducts = []
        lines.removeAll { EAN.normalizedValidCode($0.product.barcode) != nil }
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

    /// Entfernt eine Zeile komplett aus der Liste (nach dem Rauswischen).
    func remove(_ line: CartLine) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            lines.removeAll { $0.id == line.id }
            if highlightedID == line.id {
                highlightedID = nil
            }
        }
        play(1155)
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
