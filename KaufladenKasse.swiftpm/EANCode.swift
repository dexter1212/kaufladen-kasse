import Foundation

/// Prüft und normalisiert EAN-Codes (EAN-13 und EAN-8, Modulo-10-Prüfziffer).
enum EAN {
    /// Liefert den normalisierten Code, wenn er eine gültige EAN-13 oder EAN-8 ist.
    /// UPC-A (12 Ziffern, kommt bei manchen Scannern vor) wird mit führender 0 zur EAN-13.
    /// Alles andere (z. B. die sechsstelligen Demo-Codes) ergibt nil.
    static func normalizedValidCode(_ raw: String) -> String? {
        var digits = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // Manche Scanner stellen ein Symbologie-Kürzel voran, z. B. "]E0".
        if digits.hasPrefix("]"), digits.count > 3 {
            digits = String(digits.dropFirst(3))
        }
        guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        if digits.count == 12 {
            digits = "0" + digits
        }
        guard digits.count == 13 || digits.count == 8 else { return nil }
        return hasValidCheckDigit(digits) ? digits : nil
    }

    /// Modulo-10: Von rechts (ohne Prüfziffer) abwechselnd mit 3 und 1 gewichten.
    static func hasValidCheckDigit(_ digits: String) -> Bool {
        let values = digits.compactMap { $0.wholeNumberValue }
        guard values.count == digits.count, values.count >= 2 else { return false }
        var sum = 0
        for (offset, digit) in values.dropLast().reversed().enumerated() {
            sum += digit * (offset % 2 == 0 ? 3 : 1)
        }
        let check = (10 - sum % 10) % 10
        return check == values[values.count - 1]
    }

    /// Stabiler Hash (FNV-1a), damit aus einer EAN immer dieselben Werte entstehen.
    static func stableHash(_ code: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in code.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }

    /// Kindgerechter Ersatzpreis: immer derselbe ganze Euro-Betrag von 1 bis 9 für eine EAN.
    static func fallbackPrice(for code: String) -> Int {
        return Int(stableHash(code) % 9) + 1
    }

    /// Feste Kachelfarbe für eine EAN.
    static func colorIndex(for code: String) -> Int {
        return Int((stableHash(code) >> 8) % 9)
    }
}
