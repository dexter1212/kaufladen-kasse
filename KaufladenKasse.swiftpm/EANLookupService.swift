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
    /// Optional direkt mitgelieferter Preis (z. B. deutscher Buchpreis aus DNB SRU).
    var priceEuros: Int? = nil
    /// true, wenn die Metadaten-Abfrage (z. B. DNB SRU) wegen Netzwerk/Timeout fehlgeschlagen ist.
    var metaFailed: Bool = false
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
/// Reihenfolge für Name/Bild: Bücher (978/979) bei der DNB, sonst
/// Open Food Facts → Open Beauty Facts → Open Products Facts → Hugendubel → Alternate.
/// Preis: deutscher Buchpreis (DNB), Shop-Preis (Hugendubel/Alternate) oder Open Prices (Median der plausiblen EUR-Preise).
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

        // Bücher (ISBN-13 beginnt mit 978 oder 979): Cover und Titel/Preis parallel
        // bei der Deutschen Nationalbibliothek (Cover + SRU MARC21-XML) abrufen.
        if EANLookupService.isISBN(ean) {
            async let coverTask = fetchDNBCover(isbn: ean)
            async let metaTask = fetchDNBMetadata(isbn: ean)
            let cover = await coverTask
            let meta = await metaTask

            var coverData: Data? = nil
            var coverFailed = false
            switch cover {
            case .found(let data):
                coverData = data
            case .notFound:
                break
            case .failed:
                coverFailed = true
                sawNetworkError = true
            }
            if meta.networkError {
                sawNetworkError = true
            }

            if coverData != nil || meta.title != nil || meta.euros != nil {
                return ProductInfoResult(
                    outcome: .found,
                    name: meta.title ?? "Buch",
                    imageData: coverData,
                    source: "DNB",
                    imageFailed: coverFailed,
                    priceEuros: meta.euros,
                    metaFailed: meta.networkError
                )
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
        // Nicht-ISBN-EANs (Brettspiele, Non-Food): erst Hugendubel, dann Alternate als Reserve.
        if !EANLookupService.isISBN(ean) {
            let shop = await fetchShopProduct(ean: ean)
            if shop.outcome == .found {
                return shop
            }
            if shop.outcome == .networkError {
                sawNetworkError = true
            }
        }
        return ProductInfoResult(outcome: sawNetworkError ? .networkError : .notFound,
                                 name: nil, imageData: nil, source: nil)
    }

    /// Erkennt ISBN-13 (Bücher beginnen mit 978 oder 979).
    static func isISBN(_ ean: String) -> Bool {
        return ean.count == 13 && (ean.hasPrefix("978") || ean.hasPrefix("979"))
    }

    /// Sucht einen EUR-Preis bei Open Prices (für Bücher kommt der Preis direkt aus DNB SRU).
    func fetchPrice(ean: String) async -> PriceResult {
        if EANLookupService.isISBN(ean) {
            return PriceResult(euros: nil, networkError: false)
        }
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

    private struct DNBBookMetadata: Sendable {
        var title: String?
        var euros: Int?
        var networkError: Bool
    }

    /// Holt Buchtitel (MARC 245$a) und deutschen Buchpreis (MARC 020$c) aus der
    /// offenen DNB-SRU-Schnittstelle (MARC21-XML).
    private func fetchDNBMetadata(isbn: String) async -> DNBBookMetadata {
        let urlString = "https://services.dnb.de/sru/dnb?version=1.1&operation=searchRetrieve&query=num%3D\(isbn)&recordSchema=MARC21-xml&maximumRecords=1"
        guard let url = URL(string: urlString) else {
            return DNBBookMetadata(title: nil, euros: nil, networkError: false)
        }
        do {
            let (data, response) = try await session.data(for: request(url))
            guard let http = response as? HTTPURLResponse else {
                return DNBBookMetadata(title: nil, euros: nil, networkError: true)
            }
            guard http.statusCode == 200 else {
                return DNBBookMetadata(title: nil, euros: nil, networkError: http.statusCode >= 500)
            }
            let parsed = DNBMarXMLParser.parse(data: data)
            let euros = EANLookupService.parseDNBPrice(from: parsed.priceStrings)
            return DNBBookMetadata(title: parsed.title, euros: euros, networkError: false)
        } catch {
            return DNBBookMetadata(title: nil, euros: nil, networkError: true)
        }
    }

    /// Liest aus MARC-020$c-Texten (z. B. "Festeinband : EUR 19.99 (DE), EUR 20.60 (AT)")
    /// bevorzugt den deutschen EUR-Preis, rundet auf ganze Euro (1–99 €).
    static func parseDNBPrice(from strings: [String]) -> Int? {
        let patterns = [
            "EUR\\s*([0-9]+(?:[.,][0-9]{1,2})?)\\s*\\(DE\\)",
            "EUR\\s*([0-9]+(?:[.,][0-9]{1,2})?)"
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }
            for text in strings {
                let range = NSRange(text.startIndex..<text.endIndex, in: text)
                if let match = regex.firstMatch(in: text, options: [], range: range),
                   match.numberOfRanges >= 2,
                   let valueRange = Range(match.range(at: 1), in: text) {
                    let normalized = String(text[valueRange]).replacingOccurrences(of: ",", with: ".")
                    if let value = Double(normalized), value >= 0.2, value <= 200.0 {
                        let rounded = Int(value.rounded(.toNearestOrAwayFromZero))
                        return min(max(rounded, 1), 99)
                    }
                }
            }
        }
        return nil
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

    // MARK: - Shops für Brettspiele und Non-Food (Hugendubel, Alternate)

    private enum ShopLookup {
        case found(name: String?, price: Int?, imageURL: URL?)
        case notFound
        case failed
    }

    /// Hugendubel-Suche, danach Alternate als Reserve.
    private func fetchShopProduct(ean: String) async -> ProductInfoResult {
        var sawNetworkError = false
        for sourceName in ["Hugendubel", "Alternate"] {
            let result = sourceName == "Hugendubel"
                ? await queryHugendubel(ean: ean)
                : await queryAlternate(ean: ean)
            switch result {
            case .notFound:
                continue
            case .failed:
                sawNetworkError = true
                continue
            case .found(let name, let price, let imageURL):
                var data: Data? = nil
                var imageFailed = false
                if let imageURL = imageURL {
                    data = await downloadImage(from: imageURL)
                    imageFailed = (data == nil)
                }
                return ProductInfoResult(outcome: .found, name: name, imageData: data, source: sourceName,
                                         imageFailed: imageFailed, priceEuros: price)
            }
        }
        return ProductInfoResult(outcome: sawNetworkError ? .networkError : .notFound,
                                 name: nil, imageData: nil, source: nil)
    }

    /// Lädt eine HTML-Seite. 404 gilt als "nicht gefunden".
    private func fetchHTML(_ urlString: String) async -> (html: String?, failed: Bool) {
        guard let url = URL(string: urlString) else { return (nil, true) }
        var req = request(url)
        req.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")
        req.setValue("de-DE,de;q=0.9", forHTTPHeaderField: "Accept-Language")
        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse else { return (nil, true) }
            if http.statusCode == 404 { return (nil, false) }
            guard http.statusCode == 200 else { return (nil, true) }
            let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
            guard let html = html else { return (nil, true) }
            return (html, false)
        } catch {
            return (nil, true)
        }
    }

    private func queryHugendubel(ean: String) async -> ShopLookup {
        let page = await fetchHTML("https://www.hugendubel.de/de/search?q=\(ean)")
        if page.failed { return .failed }
        guard let html = page.html else { return .notFound }

        let marker = "class=\"search-item article-item\""
        let starts = EANLookupService.ranges(of: marker, in: html).map { $0.lowerBound }
        guard let first = starts.first else { return .notFound }
        let end = starts.count > 1 ? starts[1] : html.endIndex
        let item = String(html[first..<end])

        // Nur übernehmen, wenn es genau einen Treffer gibt oder die EAN im Treffer steht.
        let hits = EANLookupService.firstMatch(#"(\d+)<!-- --> Treffer"#, in: html, group: 1).flatMap { Int($0) }
        let single = starts.count == 1 && (hits == nil || hits == 1)
        guard single || item.contains(ean) else { return .notFound }

        var name: String? = nil
        if let raw = EANLookupService.firstMatch(#"<div class="title">(.*?)</div>"#, in: item, group: 1) {
            name = EANLookupService.clean(EANLookupService.decodeHTMLEntities(raw))
        }

        var priceText = EANLookupService.firstMatch(#"<span class="price price-reduced">(.*?)<"#, in: item, group: 1)
        if priceText == nil {
            priceText = EANLookupService.firstMatch(#"<span class="price price-default">(.*?)<"#, in: item, group: 1)
        }
        let price = EANLookupService.wholeEuros(fromPriceText: priceText)

        var imageURL: URL? = nil
        if let encoded = EANLookupService.firstMatch(#"url=(https%3A%2F%2Fmedia[^"&\s]+)"#, in: item, group: 1),
           let decoded = encoded.removingPercentEncoding,
           let url = URL(string: decoded), url.scheme == "https" {
            imageURL = url
        }

        if name == nil && price == nil && imageURL == nil { return .notFound }
        return .found(name: name, price: price, imageURL: imageURL)
    }

    private func queryAlternate(ean: String) async -> ShopLookup {
        let page = await fetchHTML("https://www.alternate.de/listing.xhtml?q=\(ean)")
        if page.failed { return .failed }
        guard let html = page.html else { return .notFound }

        let cards = EANLookupService.ranges(of: "productBox", in: html)
        guard let firstCard = cards.first else { return .notFound }
        // Die EAN steht bei Alternate nicht im Treffer selbst, daher nur bei genau einem Treffer.
        let total = EANLookupService.firstMatch(#"von\s+(\d+)"#, in: html, group: 1).flatMap { Int($0) }
        guard cards.count == 1 && (total == nil || total == 1) else { return .notFound }
        let card = String(html[firstCard.lowerBound...])

        var name: String? = nil
        if let raw = EANLookupService.firstMatch(#"<div class="product-name font-weight-bold">(.*?)</div>"#, in: card, group: 1) {
            let stripped = raw.replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
            let decoded = EANLookupService.decodeHTMLEntities(stripped)
            name = EANLookupService.clean(decoded.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression))
        }

        // Aktueller Preis: <span class="price ">€ 23,99</span> (nicht der durchgestrichene UVP).
        let priceText = EANLookupService.firstMatch(#"<span class="price[^"]*">\s*€\s*([\d.,]+)"#, in: card, group: 1)
        let price = EANLookupService.wholeEuros(fromPriceText: priceText)

        var imageURL: URL? = nil
        if let path = EANLookupService.firstMatch(#"<img src="(/p/[^"]+)""#, in: card, group: 1) {
            // Größere Variante (600x600) statt 200x200, falls vorhanden.
            let bigger = path.replacingOccurrences(of: "/p/200x200/", with: "/p/600x600/")
            imageURL = URL(string: "https://www.alternate.de" + bigger)
        }

        if name == nil && price == nil && imageURL == nil { return .notFound }
        return .found(name: name, price: price, imageURL: imageURL)
    }

    // MARK: - HTML-Hilfen

    static func ranges(of needle: String, in text: String) -> [Range<String.Index>] {
        var result: [Range<String.Index>] = []
        var searchStart = text.startIndex
        while searchStart < text.endIndex,
              let range = text.range(of: needle, range: searchStart..<text.endIndex) {
            result.append(range)
            searchStart = range.upperBound
        }
        return result
    }

    static func firstMatch(_ pattern: String, in text: String, group: Int) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return nil
        }
        let full = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: full),
              match.numberOfRanges > group,
              let range = Range(match.range(at: group), in: text) else {
            return nil
        }
        return String(text[range])
    }

    /// "33,19 €" oder "1.299,00" → kaufmännisch gerundet, 1–99 €.
    static func wholeEuros(fromPriceText text: String?) -> Int? {
        guard let text = text else { return nil }
        guard let numberText = firstMatch(#"(\d+(?:\.\d{3})*(?:,\d{1,2})?|\d+(?:\.\d{1,2})?)"#, in: text, group: 1) else {
            return nil
        }
        var normalized = numberText
        if normalized.contains(",") {
            normalized = normalized.replacingOccurrences(of: ".", with: "")
            normalized = normalized.replacingOccurrences(of: ",", with: ".")
        }
        guard let value = Double(normalized), value > 0, value <= 200 else { return nil }
        let rounded = Int(value.rounded(.toNearestOrAwayFromZero))
        return min(max(rounded, 1), 99)
    }

    /// Wandelt HTML-Entities um: &amp; &quot; &#39; &#xE4; &auml; &szlig; usw.
    static func decodeHTMLEntities(_ text: String) -> String {
        guard text.contains("&") else { return text }
        let named: [String: String] = [
            "amp": "&", "quot": "\"", "apos": "'", "lt": "<", "gt": ">", "nbsp": " ",
            "auml": "ä", "ouml": "ö", "uuml": "ü", "Auml": "Ä", "Ouml": "Ö", "Uuml": "Ü",
            "szlig": "ß", "euro": "€", "ndash": "–", "mdash": "—", "bdquo": "„", "ldquo": "“",
            "rdquo": "”", "sbquo": "‚", "lsquo": "‘", "rsquo": "’", "hellip": "…", "shy": ""
        ]
        var result = ""
        var index = text.startIndex
        while index < text.endIndex {
            let ch = text[index]
            if ch == "&", let semi = text[index...].firstIndex(of: ";"),
               text.distance(from: index, to: semi) <= 10 {
                let entity = String(text[text.index(after: index)..<semi])
                var replacement: String? = nil
                if entity.hasPrefix("#x") || entity.hasPrefix("#X") {
                    if let value = UInt32(entity.dropFirst(2), radix: 16), let scalar = Unicode.Scalar(value) {
                        replacement = String(Character(scalar))
                    }
                } else if entity.hasPrefix("#") {
                    if let value = UInt32(entity.dropFirst()), let scalar = Unicode.Scalar(value) {
                        replacement = String(Character(scalar))
                    }
                } else {
                    replacement = named[entity]
                }
                if let replacement = replacement {
                    result += replacement
                    index = text.index(after: semi)
                    continue
                }
            }
            result.append(ch)
            index = text.index(after: index)
        }
        return result.precomposedStringWithCanonicalMapping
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

// MARK: - DNB MARC21-XML-Parser

private final class DNBMarXMLParser: NSObject, XMLParserDelegate {
    private var currentTag: String? = nil
    private var currentCode: String? = nil
    private var buffer = ""
    private(set) var title: String? = nil
    private(set) var priceStrings: [String] = []

    static func parse(data: Data) -> (title: String?, priceStrings: [String]) {
        let delegate = DNBMarXMLParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return (delegate.title, delegate.priceStrings)
    }

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        if elementName == "datafield" || elementName.hasSuffix(":datafield") {
            currentTag = attributeDict["tag"]
        } else if elementName == "subfield" || elementName.hasSuffix(":subfield") {
            currentCode = attributeDict["code"]
            buffer = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if currentCode != nil {
            buffer += string
        }
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {
        if elementName == "subfield" || elementName.hasSuffix(":subfield") {
            let text = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                if currentTag == "245" && currentCode == "a" && title == nil {
                    var cleaned = text.precomposedStringWithCanonicalMapping
                    while cleaned.hasSuffix("/") || cleaned.hasSuffix(":") || cleaned.hasSuffix(" ") {
                        cleaned.removeLast()
                    }
                    if !cleaned.isEmpty {
                        title = cleaned
                    }
                } else if currentTag == "020" && currentCode == "c" {
                    priceStrings.append(text.precomposedStringWithCanonicalMapping)
                }
            }
            currentCode = nil
            buffer = ""
        } else if elementName == "datafield" || elementName.hasSuffix(":datafield") {
            currentTag = nil
        }
    }
}
