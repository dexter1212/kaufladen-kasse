# Kaufladen-Kasse 🛒

Eine kleine Kassen-App für einen **Spielzeug-Kaufladen** — gedacht für Kinder, die noch nicht lesen können: große bunte Kategoriekacheln, klare Grafiken, ganze Euro-Preise und echte Supermarkt-Geräusche.

**Live-App (GitHub Pages):** https://dexter1212.github.io/kaufladen-kasse/

Die aktuelle Version ist eine **offline-fähige Web-App (PWA)** in `docs/`. Sie lässt sich auf iPad und iPhone direkt in Safari über **Teilen → Zum Home-Bildschirm** wie eine normale App ablegen und funktioniert danach auch ohne WLAN.

## Was die Web-App kann

- **6 farbige Kategorien** (*Obst*, *Gemüse*, *Backwaren*, *Tierprodukte*, *Süßwaren*, *Getränke*) mit großen Icons und Kategorienamen zum Mitlernen.
- **Bluetooth-Barcode-Scanner** (HID/Tastatur-Modus) ohne eingeblendete Bildschirmtastatur sowie **Kamera-Scan** (📷).
- **Automatische EAN-Erkennung** mit Produktbild und Preis in ganzen Euro:
  - Lebensmittel über *Open Food Facts* und *Open Prices* (bei fehlendem Preiseintrag realistischer, kategoriebasierter Ersatzpreis),
  - Bücher über die *Deutsche Nationalbibliothek (DNB)*, *AbeBooks* und *Hugendubel*,
  - Brettspiele und Non-Food über *Hugendubel*.
- **Einkaufsliste** mit Produktbild, Menge, Einzel- und Zeilensumme, **Wischen zum Löschen**, großem **Bezahlen**-Knopf und **Neuer Kunde** (👋).
- **Live-Supermarkt-Durchsage** (📢) mit Gong, Mikrofon-Pfeil und Supermarkt-Klang.
- **Eltern-Ansicht** (2 Sekunden auf die Code-Anzeige unten links drücken): gespeicherte Produkte ansehen, Namen/Preise dauerhaft anpassen oder Cache leeren.

## Projektaufbau

```text
docs/                        Aktuelle Web-App (PWA, GitHub Pages)
  index.html                 Oberfläche
  styles.css                 Layout & Dark-Theme (iPad / iPhone, Hoch- & Querformat)
  app.js                     Kassenlogik, Scanner, EAN-Lookup, Web Audio, Eltern-Ansicht
  sw.js                      Service Worker für Offline-Betrieb
  manifest.webmanifest       PWA-Manifest (Home-Bildschirm-App)
  vendor/zxing.min.js        Offline-Barcode-Erkennung für die Kamera

etiketten/                   Barcode-Etiketten für eigene Spielzeug-Artikel
  demo-etiketten.pdf         Druckvorlage (A4)
  erzeuge_etiketten.py       PDF-Generator

KaufladenKasse.swiftpm/      Frühere Swift-Playgrounds-App (iPadOS, SwiftUI)
                             Noch als Archiv im Repo vorhanden, wird zugunsten
                             der Web-App aktuell nicht weiterentwickelt.
```

## Lokal testen

Im Ordner `docs/` einfach einen lokalen Webserver starten, z. B.:

```bash
python3 -m http.server 8080 --directory docs
```

Danach im Browser `http://localhost:8080` öffnen (für Kamera und Mikrofon braucht Safari auf iOS/iPadOS HTTPS, z. B. über GitHub Pages).
