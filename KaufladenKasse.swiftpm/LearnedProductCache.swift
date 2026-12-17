import Foundation
import UIKit

/// Ein gelerntes EAN-Produkt, dauerhaft gespeichert.
struct LearnedProduct: Codable, Identifiable, Sendable {
    /// "gefunden", "nicht gefunden" (Datenbanken haben geantwortet) oder "offline" (Netzwerkfehler).
    enum Status: String, Codable, Sendable {
        case found
        case notFound
        case offline
    }

    var ean: String
    var name: String
    /// Preis in ganzen Euro (mindestens 1).
    var price: Int
    /// true, wenn ein Elternteil den Preis selbst festgelegt hat.
    var priceIsCustom: Bool
    /// true, wenn der Preis aus Open Prices stammt (sonst Ersatzpreis aus der EAN).
    var priceFromOpenPrices: Bool
    /// Dateiname des Bildes im Ordner "Bilder", falls vorhanden.
    var imageFile: String?
    /// Woher Name/Bild stammen, z. B. "Open Food Facts".
    var source: String
    var status: Status
    /// true, wenn beim letzten Versuch etwas wegen Netzwerk/Timeout fehlte und später nachgeladen werden soll.
    var needsRefresh: Bool
    var updatedAt: Date

    var id: String { ean }
}

/// Speichert gelernte EAN-Produkte und ihre Bilder im Documents-Ordner der App.
///
/// Documents/GelernteProdukte/produkte.json
/// Documents/GelernteProdukte/Bilder/<ean>.jpg
final class LearnedProductCache {
    /// Gemeinsame Instanz, damit Anzeige und Kasse denselben Bild-Cache nutzen.
    static let shared = LearnedProductCache()

    private(set) var products: [String: LearnedProduct] = [:]
    private var memoryImages: [String: UIImage] = [:]

    private let folder: URL
    private let imageFolder: URL
    private let jsonURL: URL

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        folder = documents.appendingPathComponent("GelernteProdukte", isDirectory: true)
        imageFolder = folder.appendingPathComponent("Bilder", isDirectory: true)
        jsonURL = folder.appendingPathComponent("produkte.json")
        try? FileManager.default.createDirectory(at: imageFolder, withIntermediateDirectories: true)
        load()
    }

    var sortedProducts: [LearnedProduct] {
        return products.values.sorted { $0.updatedAt > $1.updatedAt }
    }

    func product(for ean: String) -> LearnedProduct? {
        return products[ean]
    }

    func store(_ product: LearnedProduct) {
        products[product.ean] = product
        save()
    }

    /// Speichert ein JPEG und liefert den Dateinamen.
    func saveImage(_ data: Data, for ean: String) -> String? {
        let fileName = "\(ean).jpg"
        let url = imageFolder.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
            memoryImages[fileName] = UIImage(data: data)
            return fileName
        } catch {
            return nil
        }
    }

    func image(named fileName: String) -> UIImage? {
        if let cached = memoryImages[fileName] {
            return cached
        }
        let url = imageFolder.appendingPathComponent(fileName)
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        memoryImages[fileName] = image
        return image
    }

    /// Löscht alle gelernten Produkte und Bilder.
    func removeAll() {
        products = [:]
        memoryImages = [:]
        try? FileManager.default.removeItem(at: imageFolder)
        try? FileManager.default.createDirectory(at: imageFolder, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: jsonURL)
    }

    private func load() {
        guard let data = try? Data(contentsOf: jsonURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let list = try? decoder.decode([LearnedProduct].self, from: data) {
            for item in list {
                products[item.ean] = item
            }
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let list = products.values.sorted { $0.ean < $1.ean }
        if let data = try? encoder.encode(list) {
            try? data.write(to: jsonURL, options: .atomic)
        }
    }
}
