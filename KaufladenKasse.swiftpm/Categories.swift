import SwiftUI

/// Eine Kategorie im Produktbereich (mit eigener Farbe, damit Kinder sie sofort erkennen).
struct ProductCategory: Identifiable {
    let id: String
    let name: String
    /// Große Emojis auf der Kategorie-Kachel.
    let emojis: [String]
    let color: Color
    let products: [Product]

    /// Emoji für die Zurück-Leiste.
    var symbol: String { emojis.first ?? "🛒" }
}

extension Color {
    static let catFruit = Color(red: 1.00, green: 0.70, blue: 0.15)
    static let catVegetable = Color(red: 0.30, green: 0.68, blue: 0.28)
    static let catBakery = Color(red: 0.72, green: 0.50, blue: 0.28)
    static let catMeat = Color(red: 0.93, green: 0.36, blue: 0.36)
    static let catSweets = Color(red: 0.80, green: 0.40, blue: 0.80)
    static let catDrinks = Color(red: 0.25, green: 0.62, blue: 0.95)
}

extension Catalog {
    /// Die 6 Kategorien. Artikel, die es schon als Demo-Etikett gibt, behalten
    /// ihren Barcode (100001–100012), damit Tippen und Scannen denselben Artikel ergeben.
    static let categories: [ProductCategory] = [
        ProductCategory(id: "obst", name: "Obst", emojis: ["🍎", "🍌", "🍓"], color: .catFruit, products: [
            Product(name: "Apfel", barcode: "100001", price: 1, emoji: "🍎", tileColor: .toyRed),
            Product(name: "Banane", barcode: "100003", price: 2, emoji: "🍌", tileColor: .toyYellow),
            Product(name: "Erdbeere", barcode: "200001", price: 2, emoji: "🍓", tileColor: .toyRed),
            Product(name: "Trauben", barcode: "200002", price: 3, emoji: "🍇", tileColor: .toyPurple),
            Product(name: "Orange", barcode: "200003", price: 2, emoji: "🍊", tileColor: .toyOrange),
            Product(name: "Birne", barcode: "200004", price: 1, emoji: "🍐", tileColor: .toyGreen),
            Product(name: "Wassermelone", barcode: "200005", price: 4, emoji: "🍉", tileColor: .toyGreen),
            Product(name: "Kirschen", barcode: "200006", price: 3, emoji: "🍒", tileColor: .toyRed)
        ]),
        ProductCategory(id: "gemuese", name: "Gemüse", emojis: ["🥕", "🥦", "🍅"], color: .catVegetable, products: [
            Product(name: "Karotte", barcode: "100002", price: 1, emoji: "🥕", tileColor: .toyOrange),
            Product(name: "Tomate", barcode: "200011", price: 2, emoji: "🍅", tileColor: .toyRed),
            Product(name: "Gurke", barcode: "200012", price: 1, emoji: "🥒", tileColor: .toyGreen),
            Product(name: "Brokkoli", barcode: "200013", price: 2, emoji: "🥦", tileColor: .toyGreen),
            Product(name: "Paprika", barcode: "200014", price: 2, emoji: "🫑", tileColor: .toyGreen),
            Product(name: "Kartoffel", barcode: "200015", price: 1, emoji: "🥔", tileColor: .toyBrown),
            Product(name: "Mais", barcode: "200016", price: 2, emoji: "🌽", tileColor: .toyYellow),
            Product(name: "Salat", barcode: "200017", price: 2, emoji: "🥬", tileColor: .toyGreen),
            Product(name: "Zwiebel", barcode: "200018", price: 1, emoji: "🧅", tileColor: .toyBrown)
        ]),
        ProductCategory(id: "backwaren", name: "Backwaren", emojis: ["🥐", "🥖", "🥨"], color: .catBakery, products: [
            Product(name: "Brezel", barcode: "200021", price: 2, emoji: "🥨", tileColor: .toyBrown),
            Product(name: "Croissant", barcode: "200022", price: 2, emoji: "🥐", tileColor: .toyOrange),
            Product(name: "Baguette", barcode: "200023", price: 3, emoji: "🥖", tileColor: .toyBrown),
            Product(name: "Brot", barcode: "100007", price: 3, emoji: "🍞", tileColor: .toyOrange),
            Product(name: "Bagel", barcode: "200024", price: 2, emoji: "🥯", tileColor: .toyBrown),
            Product(name: "Waffel", barcode: "200025", price: 3, emoji: "🧇", tileColor: .toyYellow),
            Product(name: "Fladenbrot", barcode: "200026", price: 2, emoji: "🫓", tileColor: .toyBrown),
            Product(name: "Sandwich", barcode: "200027", price: 4, emoji: "🥪", tileColor: .toyOrange)
        ]),
        ProductCategory(id: "tierprodukte", name: "Tierprodukte", emojis: ["🥚", "🧀", "🐟"], color: .catMeat, products: [
            Product(name: "Fisch", barcode: "200031", price: 5, emoji: "🐟", tileColor: .toyBlue),
            Product(name: "Hähnchenkeule", barcode: "200032", price: 4, emoji: "🍗", tileColor: .toyOrange),
            Product(name: "Steak", barcode: "200033", price: 7, emoji: "🥩", tileColor: .toyRed),
            Product(name: "Wurst", barcode: "200034", price: 3, emoji: "🌭", tileColor: .toyRed),
            Product(name: "Speck", barcode: "200035", price: 3, emoji: "🥓", tileColor: .toyPink),
            Product(name: "Garnele", barcode: "200036", price: 6, emoji: "🦐", tileColor: .toyPink),
            Product(name: "Eier", barcode: "100004", price: 2, emoji: "🥚", tileColor: .toyBrown),
            Product(name: "Milch", barcode: "100005", price: 2, emoji: "🥛", tileColor: .toyBlue),
            Product(name: "Käse", barcode: "100010", price: 5, emoji: "🧀", tileColor: .toyYellow),
            Product(name: "Frischwurst", barcode: "200037", price: 4, emoji: "🍖", tileColor: .toyRed)
        ]),
        ProductCategory(id: "suesswaren", name: "Süßwaren", emojis: ["🍪", "🍰", "🍩"], color: .catSweets, products: [
            Product(name: "Keks", barcode: "100006", price: 3, emoji: "🍪", tileColor: .toyBrown),
            Product(name: "Kuchen", barcode: "100012", price: 9, emoji: "🍰", tileColor: .toyPurple),
            Product(name: "Muffin", barcode: "200041", price: 3, emoji: "🧁", tileColor: .toyPink),
            Product(name: "Donut", barcode: "200042", price: 2, emoji: "🍩", tileColor: .toyPink),
            Product(name: "Schokolade", barcode: "200043", price: 3, emoji: "🍫", tileColor: .toyBrown),
            Product(name: "Eis", barcode: "100008", price: 4, emoji: "🍦", tileColor: .toyPink),
            Product(name: "Bonbon", barcode: "200044", price: 1, emoji: "🍬", tileColor: .toyPurple),
            Product(name: "Lutscher", barcode: "200045", price: 1, emoji: "🍭", tileColor: .toyPink)
        ]),
        ProductCategory(id: "getraenke", name: "Getränke", emojis: ["☕", "🧃", "🥤"], color: .catDrinks, products: [
            Product(name: "Kaffee", barcode: "200051", price: 3, emoji: "☕", tileColor: .toyBrown),
            Product(name: "Tee", barcode: "200052", price: 2, emoji: "🫖", tileColor: .toyTeal),
            Product(name: "Saft", barcode: "100009", price: 4, emoji: "🧃", tileColor: .toyGreen),
            Product(name: "Limo", barcode: "200053", price: 2, emoji: "🥤", tileColor: .toyRed),
            Product(name: "Kakao", barcode: "200054", price: 3, emoji: "🧋", tileColor: .toyBrown),
            Product(name: "Fruchtdrink", barcode: "200055", price: 3, emoji: "🍹", tileColor: .toyOrange),
            Product(name: "Wasser", barcode: "200056", price: 1, emoji: "💧", tileColor: .toyBlue)
        ])
    ]

    /// Alle Artikel aus allen Kategorien.
    static var categoryProducts: [Product] {
        return categories.flatMap { $0.products }
    }
}
