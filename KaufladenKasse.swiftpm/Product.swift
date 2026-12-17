import SwiftUI

/// Ein Artikel im Kaufladen.
/// Die Grafik ist standardmäßig ein großes Emoji auf einer farbigen Kachel.
/// Wer später eigene Bilder hat, setzt `imageName` auf den Namen eines Bildes
/// aus dem Asset-Katalog – dann wird das Bild statt des Emojis gezeigt.
struct Product: Identifiable {
    let id: String
    let name: String
    let barcode: String
    /// Preis in ganzen Euro (1–9), damit Kinder gut mitzählen können.
    let price: Int
    let emoji: String
    let tileColor: Color
    let imageName: String?
    /// Dateiname eines heruntergeladenen Produktbildes (gelernte EAN-Produkte).
    var localImageFile: String? = nil

    init(name: String, barcode: String, price: Int, emoji: String, tileColor: Color, imageName: String? = nil, localImageFile: String? = nil) {
        self.id = barcode
        self.name = name
        self.barcode = barcode
        self.price = price
        self.emoji = emoji
        self.tileColor = tileColor
        self.imageName = imageName
        self.localImageFile = localImageFile
    }

    /// Baut einen Kassen-Artikel aus einem gelernten EAN-Produkt.
    static func fromLearned(_ learned: LearnedProduct) -> Product {
        let colors: [Color] = [.toyRed, .toyOrange, .toyYellow, .toyGreen, .toyBlue, .toyPurple, .toyPink, .toyBrown, .toyTeal]
        let color = colors[EAN.colorIndex(for: learned.ean) % colors.count]
        let emoji = learned.status == .found ? "🛍️" : "📦"
        return Product(
            name: learned.name,
            barcode: learned.ean,
            price: max(learned.price, 1),
            emoji: emoji,
            tileColor: color,
            localImageFile: learned.imageFile
        )
    }
}

enum Money {
    /// z. B. "12 €" (mit geschütztem Leerzeichen, damit nichts umbricht)
    static func format(_ euros: Int) -> String {
        return "\(euros)\u{00A0}€"
    }
}

extension Color {
    static let toyRed = Color(red: 1.00, green: 0.38, blue: 0.38)
    static let toyOrange = Color(red: 1.00, green: 0.64, blue: 0.20)
    static let toyYellow = Color(red: 1.00, green: 0.84, blue: 0.25)
    static let toyGreen = Color(red: 0.36, green: 0.78, blue: 0.42)
    static let toyBlue = Color(red: 0.36, green: 0.65, blue: 0.96)
    static let toyPurple = Color(red: 0.69, green: 0.50, blue: 0.93)
    static let toyPink = Color(red: 1.00, green: 0.55, blue: 0.75)
    static let toyBrown = Color(red: 0.80, green: 0.60, blue: 0.40)
    static let toyTeal = Color(red: 0.30, green: 0.78, blue: 0.75)
}

enum Catalog {
    /// Demo-Sortiment. Die Barcodes passen zu etiketten/demo-etiketten.pdf
    /// (Code 128, sechsstellig).
    static let products: [Product] = [
        Product(name: "Apfel", barcode: "100001", price: 1, emoji: "🍎", tileColor: .toyRed),
        Product(name: "Karotte", barcode: "100002", price: 1, emoji: "🥕", tileColor: .toyOrange),
        Product(name: "Banane", barcode: "100003", price: 2, emoji: "🍌", tileColor: .toyYellow),
        Product(name: "Ei", barcode: "100004", price: 2, emoji: "🥚", tileColor: .toyBrown),
        Product(name: "Milch", barcode: "100005", price: 2, emoji: "🥛", tileColor: .toyBlue),
        Product(name: "Keks", barcode: "100006", price: 3, emoji: "🍪", tileColor: .toyBrown),
        Product(name: "Brot", barcode: "100007", price: 3, emoji: "🍞", tileColor: .toyOrange),
        Product(name: "Eis", barcode: "100008", price: 4, emoji: "🍦", tileColor: .toyPink),
        Product(name: "Saft", barcode: "100009", price: 4, emoji: "🧃", tileColor: .toyGreen),
        Product(name: "Käse", barcode: "100010", price: 5, emoji: "🧀", tileColor: .toyYellow),
        Product(name: "Pizza", barcode: "100011", price: 7, emoji: "🍕", tileColor: .toyRed),
        Product(name: "Kuchen", barcode: "100012", price: 9, emoji: "🍰", tileColor: .toyPurple)
    ]

    static func product(forBarcode code: String) -> Product? {
        if let demo = products.first(where: { $0.barcode == code }) {
            return demo
        }
        return categoryProducts.first(where: { $0.barcode == code })
    }
}
