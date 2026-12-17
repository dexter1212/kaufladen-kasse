import Foundation
import UIKit

/// Ergebnis der Produktsuche (Name + Bild) in den Open-Facts-Datenbanken.
struct ProductInfoResult: Sendable {
    enum Outcome: Sendable {
        case found
        case notFound
        case networkError
    }

    var outcome: Outcome
    var name: String?
    var imageData: Data?
    var source: String?
    /// true, wenn es ein Bild gibt, es aber nicht geladen werden konnte.
    var imageFailed: Bool = false
}

/// Ergebnis der Preissuche bei Open Prices.
struct PriceResult: Sendable {
    /// Gültiger, plausibler EUR-Preis in ganzen Euro, falls gefunden.
    var euros: Int?
    /// true, wenn die Abfrage wegen Netzwerk/Timeout fehlgeschlagen ist.
    var networkError: Bool
}

/// Holt Produktname, Produktbild und Preis zu einer EAN aus dem Internet.
///
/// Reihenfolge für Name/Bild: Open Food Facts → Open Beauty Facts → Open Products Facts.
/// Preis: Open Prices (Median der plausiblen EUR-Preise).
final class EANLookupService: Sendable {
    static let userAgent = "KaufladenKasse/0.2 (iPad; Swift Playgrounds; privater Kaufladen)"

    private let session: URLSession

    private struct Source: Sendable {
        let host: String
        let name: String
    }

    private let sources: [Source] = [
        Source(host: "world.openfoodfacts.org", name: "Open Food Facts"),
        Source(host: "world.openbeautyfacts.org", name: "Open Beauty Facts"),
        Source(host: "world.openproductsfacts.org", name: "Open Products Facts")
    ]

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 6
        config.timeoutIntervalForResource = 10
        config.waitsForConnectivity = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    // MARK: - Öffentlich

    /// Sucht Name und Bild. Lädt das Bild gleich mit herunter.
    func fetchProductInfo(ean: String) async -> ProductInfoResult {
        var sawNetworkError = false

        // Bücher (ISBN-13 beginnt mit 978 oder 979): zuerst das Cover bei der
        // Deutschen Nationalbibliothek holen.
        if ean.count == 13 && (ean.hasPrefix("978") || ean.hasPrefix("979")) {
            switch await fetchDNBCover(isbn: ean) {
            case .found(let data):
                return ProductInfoResult(outcome: .found, name: "Buch", imageData: data, source: "DNB (Buchcover)")
            case .notFound:
                break
            case .failed:
                sawNetworkError = true
            }
        }

        for source in sources {
            switch await query(source: source, ean: ean) {
            case .notFound:
                continue
            case .failed:
                sawNetworkError = true
                continue
            case .found(let name, let imageURL):
                var data: Data? = nil
                var imageFailed = false
                if let imageURL = imageURL {
                    data = await downloadImage(from: imageURL)
                    // Bild-Server nicht erreichbar: später erneut versuchen.
                    imageFailed = (data == nil)
                }
                return ProductInfoResult(outcome: .found, name: name, imageData: data, source: source.name, imageFailed: imageFailed)
            }
        }
        return ProductInfoResult(outcome: sawNetworkError ? .networkError : .notFound,
                                 name: nil, imageData: nil, source: nil)
    }

    /// Sucht einen EUR-Preis bei Open Prices.
    func fetchPrice(ean: String) async -> PriceResult {
        guard let url = URL(string: "https://prices.openfoodfacts.org/api/v1/prices?product_code=\(ean)&size=100") else {
            return PriceResult(euros: nil, networkError: false)
        }
        do {
            let (data, response) = try await session.data(for: request(url))
            guard let http = response as? HTTPURLResponse else {
                return PriceResult(euros: nil, networkError: true)
            }
            if http.statusCode == 404 {
                return PriceResult(euros: nil, networkError: false)
            }
            guard http.statusCode == 200 else {
                return PriceResult(euros: nil, networkError: true)
            }
            let decoded = try JSONDecoder().decode(OpenPricesResponse.self, from: data)
            let prices = decoded.items.compactMap { item -> Double? in
                guard item.currency == "EUR", let price = item.price, price > 0 else { return nil }
                return price
            }
            return PriceResult(euros: EANLookupService.wholeEuroPrice(from: prices), networkError: false)
        } catch {
            return PriceResult(euros: nil, networkError: true)
        }
    }

    /// Median der plausiblen Preise (0,20 € bis 50 €), kaufmännisch gerundet, mindestens 1 €, höchstens 20 €.
    /// Der Median schützt vor Ausreißern (z. B. ein falsch eingetragener Preis von 299 €).
    static func wholeEuroPrice(from prices: [Double]) -> Int? {
        let plausible = prices.filter { $0 >= 0.2 && $0 <= 50 }.sorted()
        guard !plausible.isEmpty else { return nil }
        let middle = plausible.count / 2
        let median: Double
        if plausible.count % 2 == 1 {
            median = plausible[middle]
        } else {
            median = (plausible[middle - 1] + plausible[middle]) / 2
        }
        let rounded = Int(median.rounded(.toNearestOrAwayFromZero))
        return min(max(rounded, 1), 20)
    }

    // MARK: - Einzelne Datenbank

    private enum QueryResult {
        case found(name: String?, imageURL: URL?)
        case notFound
        case failed
    }

    private func query(source: Source, ean: String) async -> QueryResult {
        let fields = "code,product_name,product_name_de,generic_name_de,brands,image_front_url,image_front_small_url,image_url,selected_images"
        guard let url = URL(string: "https://\(source.host)/api/v2/product/\(ean).json?fields=\(fields)") else {
            return .failed
        }
        do {
            let (data, response) = try await session.data(for: request(url))
            guard let http = response as? HTTPURLResponse else { return .failed }
            // Nicht gefunden oder anderer Produkttyp: HTTP 404 mit status 0.
            if http.statusCode == 404 {
                return .notFound
            }
            guard http.statusCode == 200 else { return .failed }
            let decoded = try JSONDecoder().decode(OFFResponse.self, from: data)
            guard decoded.status == 1, let product = decoded.product else {
                return .notFound
            }
            let name = EANLookupService.bestName(product)
            let imageURL = EANLookupService.bestImageURL(product)
            if name == nil && imageURL == nil {
                return .notFound
            }
            return .found(name: name, imageURL: imageURL)
        } catch is DecodingError {
            return .notFound
        } catch {
            return .failed
        }
    }

    private enum CoverResult {
        case found(Data)
        case notFound
        case failed
    }

    /// Cover von portal.dnb.de. Ohne Cover antwortet der Server mit 404.
    private func fetchDNBCover(isbn: String) async -> CoverResult {
        guard let url = URL(string: "https://portal.dnb.de/opac/mvb/cover?isbn=\(isbn)") else {
            return .failed
        }
        do {
            let (data, response) = try await session.data(for: request(url))
            guard let http = response as? HTTPURLResponse else { return .failed }
            if http.statusCode == 404 {
                return .notFound
            }
            guard http.statusCode == 200 else { return .failed }
            // Nur echte Bilder übernehmen (kein Platzhalter/HTML).
            guard let jpeg = EANLookupService.normalizedJPEG(from: data) else { return .notFound }
            return .found(jpeg)
        } catch {
            return .failed
        }
    }

    private func downloadImage(from url: URL) async -> Data? {
        do {
            let (data, response) = try await session.data(for: request(url))
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            return EANLookupService.normalizedJPEG(from: data)
        } catch {
            return nil
        }
    }

    private func request(_ url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue(EANLookupService.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 6
        return request
    }

    // MARK: - Auswertung

    private static func clean(_ text: String?) -> String? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }

    static func bestName(_ product: OFFProduct) -> String? {
        if let name = clean(product.product_name_de) { return name }
        if let name = clean(product.product_name) { return name }
        if let name = clean(product.generic_name_de) { return name }
        return clean(product.brands)
    }

    /// Bevorzugt das deutsche Frontbild (400 px), sonst das Standard-Frontbild.
    static func bestImageURL(_ product: OFFProduct) -> URL? {
        var candidates: [String?] = []
        if let front = product.selected_images?.front {
            candidates.append(front.display?["de"])
            candidates.append(front.small?["de"])
        }
        candidates.append(product.image_front_url)
        candidates.append(product.image_url)
        candidates.append(product.image_front_small_url)
        for candidate in candidates {
            if let text = clean(candidate), let url = URL(string: text), url.scheme == "https" {
                return url
            }
        }
        return nil
    }

    /// Prüft, ob die Daten ein Bild sind, verkleinert es auf höchstens 500 px und speichert es als JPEG.
    static func normalizedJPEG(from data: Data) -> Data? {
        guard let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else { return nil }
        let maxSide: CGFloat = 500
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let target = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let rendered = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: target))
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return rendered.jpegData(compressionQuality: 0.85)
    }
}

// MARK: - JSON-Strukturen

struct OFFResponse: Decodable, Sendable {
    let status: Int?
    let product: OFFProduct?
}

struct OFFProduct: Decodable, Sendable {
    let product_name: String?
    let product_name_de: String?
    let generic_name_de: String?
    let brands: String?
    let image_front_url: String?
    let image_front_small_url: String?
    let image_url: String?
    let selected_images: OFFSelectedImages?
}

struct OFFSelectedImages: Decodable, Sendable {
    let front: OFFImageSet?
}

struct OFFImageSet: Decodable, Sendable {
    let display: [String: String]?
    let small: [String: String]?
}

struct OpenPricesResponse: Decodable, Sendable {
    let items: [OpenPriceItem]
}

struct OpenPriceItem: Decodable, Sendable {
    let price: Double?
    let currency: String?
    let date: String?
}
