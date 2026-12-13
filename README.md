# Kaufladen-Kasse 🛒

Eine kleine Kassen-App für einen **Spielzeug-Kaufladen** (iPad, Swift Playgrounds).
Gedacht für Kinder, die noch nicht lesen können: große Kacheln, bunte Grafiken,
kaum Text. Die Preise (1–9 €) helfen beim Zahlenlernen.

**Stand:** erster Prototyp mit Demo-Sortiment (12 Artikel).

## Was die App kann

- Ein **Bluetooth-1D-Barcode-Scanner** (Tastatur-/HID-Modus) liest die Etiketten der Spielzeug-Artikel.
- Jeder gescannte Artikel erscheint in einer großen **Liste**: Grafik, Anzahl ("2 ×"), Einzelpreis und Zeilensumme. Wird derselbe Artikel nochmal gescannt, erhöht sich die Anzahl.
- Unten steht die **Summe** in riesigen Ziffern ("12 €").
- Der Knopf **👋 ohne Text** ("Neuer Kunde", für VoiceOver beschriftet) löscht die Liste.
- Unbekannter Barcode → ein wackelndes **❓**, kein Absturz.
- Zum Testen ohne Scanner gibt es ein **Raster aus Produktkacheln**; Antippen legt den Artikel in die Liste.
- Kleiner Lautsprecher-Knopf (🔊/🔇) für die Pieptöne.
- Querformat und Hochformat.

Reines SwiftUI, keine Fremdbibliotheken, offline. Minimum iPadOS/iOS 17.

## Projektaufbau

```
KaufladenKasse.swiftpm/      Swift-Playgrounds-App (Ordner mit Endung .swiftpm)
  Package.swift              App-Definition (AppleProductTypes)
  KaufladenKasseApp.swift    @main
  ContentView.swift          Layout (Quer-/Hochformat)
  Components.swift           Liste, Summe, Kacheln, Feedback-Animationen
  CheckoutStore.swift        Zustand: Liste, Summe, Töne, "Neuer Kunde"
  ScannerCapture.swift       Scanner-Eingabe (UIKit, unsichtbar)
  Product.swift              Artikel + Demo-Sortiment (Name, Barcode, Preis, Grafik)
etiketten/
  demo-etiketten.pdf         Druckvorlage: 12 Barcode-Etiketten (A4, 3 × 4)
  erzeuge_etiketten.py       Generator für das PDF
```

## Eigene Artikel / Grafiken

In `Product.swift` steht das Sortiment (`Catalog.products`). Jeder Artikel hat
Name, Barcode, Preis in ganzen Euro, Emoji und Kachelfarbe.
Die Grafik ist ein großes Emoji auf einer farbigen Kachel. Später kannst du
eigene Bilder verwenden: Bild in den Asset-Katalog legen und beim Artikel
`imageName: "Bildname"` angeben, dann wird das Bild statt des Emojis gezeigt.

Nach Änderungen am Sortiment die Etiketten neu erzeugen:

```bash
python3 -m venv .venv && .venv/bin/pip install reportlab pillow
.venv/bin/python etiketten/erzeuge_etiketten.py
```

Der Generator liest die Artikel direkt aus `Product.swift`. Für die Emojis auf
den Etiketten braucht er die Schrift *Noto Color Emoji* (Linux:
`fonts-noto-color-emoji`; unter macOS ist sie nicht nötig, dann den Emoji-Teil
anpassen oder ohne Emoji drucken).

## Scanner einrichten (HID-Modus)

1. Der Scanner muss im **HID-/Tastaturmodus** ("Bluetooth HID", "Keyboard Mode", "iOS-kompatibel") laufen. Das ist bei den meisten günstigen Modellen der Standard. Der Scanner tippt dann den Code wie eine Tastatur ein und schickt **Enter** hinterher. Falls er im SPP-Modus (serielle Verbindung) steht, funktioniert er am iPad nicht. In der Anleitung des Scanners steht, wie man per Setup-Barcode umschaltet.
2. Auf dem iPad: **Einstellungen → Bluetooth**, Scanner einschalten und in den Kopplungsmodus bringen, dann in der Liste antippen.
3. In der Anleitung des Scanners prüfen, dass **Code 128** aktiv ist (meistens ab Werk) und dass nach dem Code ein **Enter/CR-Suffix** gesendet wird. Ein Suffix-Tab wird von der App ebenfalls als Ende erkannt.
4. App starten, ein Etikett scannen. Unten links in der Liste erscheint klein der zuletzt empfangene Code (z. B. `⌨︎ 100001`). Das hilft bei der Fehlersuche.

Tipps: Etiketten nicht zu klein drucken, matt (nicht glänzend) und mit weißem Rand
rundherum. Die Etiketten im PDF verwenden breite Balken, damit auch einfache Scanner
sie sicher lesen.

### Warum die Scanner-Eingabe so gelöst ist

Der Scanner verhält sich wie eine Hardware-Tastatur. Es gibt zwei übliche Wege,
diese Eingabe abzufangen:

- **Unsichtbares TextField mit Fokus und `.onSubmit`.** Das ist einfach, hat aber
  Nachteile: Sobald der Fokus verloren geht (Tippen, App-Wechsel), kommen die
  Zeichen ins Leere. Und ist der Scanner gerade nicht verbunden, springt die
  Bildschirmtastatur auf und verdeckt die Kasse.
- **Unsichtbare UIKit-View, die Tastendrücke direkt abfängt** (`pressesBegan`).
  Das ist hier umgesetzt (`ScannerCapture.swift`): Die View ist First Responder
  und sammelt Zeichen, bis Enter kommt. Da sie kein Textfeld ist, erscheint **nie
  eine Bildschirmtastatur**. Sie holt sich außerdem den Fokus selbstständig
  zurück (beim Aktivieren der App und per Timer jede Sekunde), und Pausen von mehr
  als einer Sekunde zwischen zwei Zeichen verwerfen angefangene Eingaben.

Ich konnte das ohne iPad nicht ausprobieren. Falls der Scanner im Test nichts
auslöst, hilft die Kachel-Eingabe als Fallback, und `ScannerCapture.swift` ist
klein genug, um es dort anzupassen.

## Aufs iPad bringen (Swift Playgrounds)

Voraussetzung: **Swift Playgrounds** aus dem App Store, Version 4.x (kostenlos).
Ein Apple-Developer-Account ist **nicht** nötig.

1. Die Datei `KaufladenKasse.zip` aufs iPad bringen (AirDrop, iCloud Drive, Dropbox …, oder in GitHub über **Code → Download ZIP** das ganze Repo laden; dann liegt der Ordner `KaufladenKasse.swiftpm` darin).
2. In der **Dateien-App** das ZIP antippen, es wird entpackt. Es entsteht der Ordner `KaufladenKasse.swiftpm`.
3. Den Ordner **`KaufladenKasse.swiftpm` antippen**. Er öffnet sich in Swift Playgrounds. Falls nicht: gedrückt halten → **Teilen/Öffnen mit → Swift Playgrounds**.
4. In Playgrounds oben rechts auf **▶︎ (Play)** tippen, die App startet im Vollbild. Dort lässt sich der Ordner später auch über **„Zur App-Bibliothek hinzufügen"**/Teilen sichern.
5. Den Scanner koppeln (siehe oben) und los.

**Updates:** Swift Playgrounds kennt kein Git. Für Änderungen gibt es immer ein neues ZIP. Das neue ZIP wie oben entpacken. Das alte Projekt in Playgrounds vorher löschen oder umbenennen, damit es nicht doppelt vorhanden ist.

## Bekannte Einschränkungen

- Der Code wurde ohne Xcode/iPad geschrieben und nur sorgfältig geprüft, nicht kompiliert. Falls Playgrounds einen Fehler meldet, bitte die Meldung schicken.
- Die System-Sounds (`AudioServicesPlaySystemSound`) sind kurz und folgen dem Stumm-Schalter des iPads.
- "Neuer Kunde" löscht sofort ohne Rückfrage.
- Es gibt keine Datenhaltung: Die Liste ist nach dem Beenden der App weg (gewollt).
