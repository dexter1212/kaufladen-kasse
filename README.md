# Kaufladen-Kasse 🛒

Eine kleine Kassen-App für einen **Spielzeug-Kaufladen** — gedacht für Kinder, die noch nicht lesen können: große bunte Kategoriekacheln, klare Grafiken, ganze Euro-Preise und echte Supermarkt-Geräusche.

**Live-App (GitHub Pages):** https://dexter1212.github.io/kaufladen-kasse/

Die App ist eine **offline-fähige Web-App (PWA)** ohne Frameworks oder Build-Schritt. Auf iPad und iPhone lässt sie sich in Safari über **Teilen → Zum Home-Bildschirm** wie eine normale App ablegen und funktioniert danach auch ohne WLAN.

## Was die App kann

- **6 farbige Kategorien** (*Obst*, *Gemüse*, *Backwaren*, *Tierprodukte*, *Süßwaren*, *Getränke*) mit großen Icons und Kategorienamen zum Mitlernen.
- **Bluetooth-Barcode-Scanner** (HID/Tastatur-Modus) ohne eingeblendete Bildschirmtastatur sowie **Kamera-Scan** (📷).
- **Automatische EAN-Erkennung** mit Produktbild und Preis in ganzen Euro:
  - Lebensmittel über *Open Food Facts* und *Open Prices* (bei fehlendem Preiseintrag realistischer, kategoriebasierter Ersatzpreis),
  - Bücher über die *Deutsche Nationalbibliothek (DNB)*, *AbeBooks* und *Hugendubel*,
  - Brettspiele und Non-Food über *Hugendubel*.
- **Einkaufsliste** mit Produktbild, Menge, Einzel- und Zeilensumme, **Wischen zum Löschen**, und großem **Bezahlen**-Knopf.
- **Live-Supermarkt-Durchsage** (📢 gedrückt halten) mit Gong am Anfang und Ende, Pfeil zur Frontkamera und Supermarkt-Klang.
- **Eltern-Ansicht** (2 Sekunden auf die Code-Anzeige unten links drücken): gespeicherte Produkte ansehen, Namen/Preise dauerhaft anpassen oder Cache leeren.

## Projektaufbau

```text
index.html                 Oberfläche
styles.css                 Layout & Dark-Theme (iPad / iPhone, Hoch- & Querformat)
app.js                     Kassenlogik, Scanner, EAN-Lookup, Web Audio, Eltern-Ansicht
sw.js                      Service Worker für Offline-Betrieb
manifest.webmanifest       PWA-Manifest (Home-Bildschirm-App)
icon-180.png / 192 / 512   App-Icons
vendor/zxing.min.js        Offline-Barcode-Erkennung für die Kamera
etiketten/                 Druckvorlage & Generator für eigene Spielzeug-Barcode-Etiketten
```

## Lokal testen

Einfach einen lokalen Webserver im Hauptverzeichnis starten, z. B.:

```bash
python3 -m http.server 8080
```

Danach im Browser `http://localhost:8080` öffnen (für Kamera und Mikrofon braucht Safari auf iOS/iPadOS HTTPS, z. B. über GitHub Pages).
