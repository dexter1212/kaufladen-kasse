# Kaufladen-Kasse 🛒

Eine kleine Kassen-App für einen **Spielzeug-Kaufladen** (iPad, Swift Playgrounds).
Gedacht für Kinder, die noch nicht lesen können: große Kacheln, bunte Grafiken,
kaum Text. Die Preise (1–9 €) helfen beim Zahlenlernen.

**Stand:** Prototyp mit Demo-Sortiment (12 Artikel) und Scannen per iPad-Kamera.

## Was die App kann

- Ein **Bluetooth-1D-Barcode-Scanner** (Tastatur-/HID-Modus) liest die Etiketten der Spielzeug-Artikel.
- **Durchsage:** Der Knopf **📢** gedrückt halten und sprechen, die Stimme kommt verfremdet wie im Supermarkt aus dem iPad.
- **Scannen mit der iPad-Kamera:** Der große Knopf **📷** (ohne Text, für VoiceOver "Mit Kamera scannen") öffnet eine große Scan-Ansicht. Das klappt auch ohne Bluetooth-Scanner.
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
  CameraScanner.swift        Kamera-Scan (AVFoundation) und Scan-Ansicht
  EANCode.swift              EAN-13/EAN-8-Prüfung
  EANLookupService.swift     Online-Abruf von Name, Bild und Preis
  LearnedProductCache.swift  Speichert gelernte EAN-Produkte und Bilder
  ParentProductsView.swift   Eltern-Ansicht: Preise anpassen, Cache löschen
  Durchsage.swift            Supermarkt-Durchsage (Mikrofon, Effekte, Gong)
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

## Scannen mit der iPad-Kamera

- **Bedienung:** Auf **📷** tippen (neben dem 👋-Knopf unten). Die Scan-Ansicht füllt den ganzen Bildschirm. Den Barcode in den weißen Rahmen halten. Bei Erfolg gibt es einen Piepton, einen kurzen grünen Blitz und unten den erkannten Artikel mit ✅ und Preis. Unten rechts steht die aktuelle Summe. **✖️** oben rechts schließt die Ansicht, **🔄** oben links wechselt zwischen Rück- und Frontkamera.
- **Warum eine eigene Scan-Ansicht statt einer dauerhaft sichtbaren Kamerakachel?** Das Kamerabild braucht viel Platz, damit die Kinder den Barcode gut treffen. Eine kleine Kachel neben Liste und Produktraster wäre auf dem iPad zu klein, und Liste oder Raster müssten schrumpfen. Außerdem läuft die Kamera nur, solange die Scan-Ansicht offen ist (Akku, Wärme).
- **Warum AVFoundation und nicht VisionKit?** Der moderne DataScannerViewController aus VisionKit braucht einen A12-Chip oder neuer. Das iPad der 7. Generation hat einen A10. Deshalb nutzt die App AVCaptureSession mit AVCaptureMetadataOutput und erkennt **Code 128**, **EAN-13** und **EAN-8**. Start und Stopp der Kamera laufen in einer eigenen Warteschlange, nicht im Hauptthread. Das Kamerabild wird beim Drehen des iPads passend ausgerichtet.
- **Frontkamera:** Praktisch, wenn das Kind den Artikel vor das iPad hält und dabei auf den Bildschirm schaut. Sie hat aber nur 1,2 MP. Lieber die Rückkamera (8 MP) nehmen und das Etikett etwa 15–25 cm entfernt und ruhig halten.
- **Entprellen:** Wird ein Etikett vor die Kamera gehalten, erkennt die Kamera es viele Male pro Sekunde. Derselbe Code wird erst wieder gezählt, wenn er mindestens **1,5 Sekunden** nicht mehr im Bild war. So wird ein Artikel nicht dauernd hochgezählt. Ein anderer Code wird sofort angenommen. Wer denselben Artikel zweimal kaufen will, nimmt ihn kurz weg und hält ihn wieder hin.
- **Unbekannter Code:** zeigt das gewohnte wackelnde **❓**.
- **Kamerazugriff:** Beim ersten Öffnen fragt das iPad nach der Kamera. Die Begründung steht in Package.swift (capabilities mit .camera(purposeString: …)). Wird der Zugriff abgelehnt, zeigt die Scan-Ansicht groß 📷🚫 und stürzt nicht ab. Erlauben lässt sich die Kamera unter **Einstellungen → (App-Name) → Kamera**. In Swift Playgrounds kann die App unter dem Namen von Playgrounds erscheinen.
- **Bluetooth-Scanner und Kamera gleichzeitig:** Solange die Scan-Ansicht offen ist, pausiert die unsichtbare Scanner-Eingabe. Sie gibt den Tastatur-Fokus ab und holt ihn sich nicht per Timer zurück. Nach dem Schließen übernimmt sie ihn wieder.

## Durchsage 📢

Der große Knopf **📢** (neben 👋 und 📷, VoiceOver: "Durchsage") ist eine Supermarkt-Durchsage:
**Halten und sprechen, loslassen zum Beenden.**

- Beim Drücken ertönt ein kurzer Dreiklang-Gong ("Ding-Dong-Dang", direkt in der App aus Sinustönen erzeugt, keine Audiodateien). Danach geht das Mikrofon auf. Beim Loslassen kommt ein kurzer Abschluss-Gong.
- Solange gehalten wird, pulsiert und leuchtet der Knopf, ein weißer Ring wächst mit der Lautstärke der Stimme.
- Klang: Telefon-/Lautsprecher-Bandbreite (ca. 400–3500 Hz mit leichter Anhebung der Mitten), moderate Verzerrung ("Funkmast"-Preset) und Hall (große Halle).
- Der **🔊/🔇-Schalter** schaltet nur die Gongs und Piepser stumm. Die Stimme selbst bleibt hörbar, sonst wäre der Knopf sinnlos.
- Beim ersten Drücken fragt das iPad nach dem **Mikrofon**. Danach den Knopf noch einmal drücken. Bei abgelehntem Zugriff erscheint kurz 🎤🚫, es passiert nichts weiter. Die Begründung steht in `Package.swift` (`.microphone(purposeString: …)`). Erlauben lässt sich das Mikrofon in den iPad-Einstellungen unter dem Namen der App.
- Eine Durchsage ist auf 30 Sekunden begrenzt und endet auch, wenn die App in den Hintergrund geht oder die Kamera-Ansicht geöffnet wird.

### Rückkopplung (Pfeifen) vermeiden

Mikrofon und Lautsprecher sind beim iPad nur wenige Zentimeter voneinander entfernt. Wenn die verfremdete Stimme live
ausgegeben wird, kann sie sich aufschaukeln und pfeifen. Gegenmaßnahmen im Modus **Live**:

1. **Sprachverarbeitung des iPads** (`setVoiceProcessingEnabled`) mit eingebauter Echounterdrückung. Das ist der wichtigste Schutz. Sie rechnet die eigene Ausgabe aus dem Mikrofonsignal heraus. Nachteil: Die Sprachverarbeitung filtert zusätzlich Rauschen und regelt die Lautstärke automatisch, die Stimme klingt dadurch etwas "telefoniger", was zum Effekt passt.
2. **Rauschsperre:** Das Mikrofon wird nur durchgelassen, solange gesprochen wird.
3. **Vorsichtige Lautstärke** der Effekt-Kette (80 %). Hauptlautstärke des iPads moderat einstellen.
4. Kein Echo-/Delay-Effekt in der Kette, nur Hall (Delay würde die Rückkopplung verstärken).
5. Der Gong läuft vor dem Mikrofon-Start, damit er nicht selbst eingefangen wird.
6. Kleine Nachjustierung nach dem ersten Test: Die Rauschsperre spricht etwas später an (Schwelle 0,010 statt 0,008), und die Ausgangslautstärke der Effekt-Kette liegt bei 75 % statt 80 %. Der Klang bleibt sonst gleich.

Wenn es trotzdem pfeift oder die Stimme zu leise ist: Lautstärke am iPad etwas verringern und etwas weiter weg vom Gerät sprechen.
Alternativ gibt es einen **zweiten Modus ohne Rückkopplungsrisiko**.

### Modus umschalten (für Erwachsene)

Unten rechts in der Liste steht ein kleiner Schalter: **🎙 Live** (sofort hörbar) oder **🎙 ⏪** (aufnehmen, solange der Knopf gehalten wird,
und die verfremdete Aufnahme **nach dem Loslassen** abspielen; bis 30 s). Der zweite Modus kann nicht pfeifen. Die Einstellung wird gespeichert.
Klappt die Sprachverarbeitung auf dem Gerät nicht, nutzt die App automatisch den Modus "nach dem Loslassen".

So funktioniert der Modus "nach dem Loslassen" ohne Rückkopplung:
- Beim Aufnehmen läuft das Mikrofon nur in einen Mixer mit Lautstärke 0. Es wird nichts ausgegeben, der Tap schreibt nur in einen Puffer.
- Die Aufnahme beginnt erst, wenn der Eröffnungs-Gong sicher zu Ende ist (1,8 s nach dem Drücken). So wird der Gong nicht mit aufgenommen.
- Beim Loslassen wird die Aufnahme-Engine vollständig gestoppt, und die Audio-Sitzung wechselt auf reine Wiedergabe (Mikrofon aus). Die Aufnahme wird dann verfremdet abgespielt.
- Sehr kurze Aufnahmen (unter 0,3 s, versehentliches Antippen) werden nicht abgespielt.

### Diagnosezeile

Unten rechts in der Liste steht klein eine Diagnosezeile für Erwachsene, z. B. "⏪ 2.4s aufgenommen, Pegel 0.31 – abgespielt".
"Pegel" ist der lauteste Wert der Aufnahme (0 bis 1). Ist er nahe 0, kam kein Ton vom Mikrofon. Fehlermeldungen stehen ebenfalls dort.

### Externes Mikrofon

Wenn ein externes Mikrofon angeschlossen ist (Ansteckmikrofon über die 3,5-mm-Klinke, Lightning- oder USB-Mikrofon, Headset mit Mikrofon),
benutzt die Durchsage es automatisch als Eingang. Die Ausgabe kommt trotzdem aus dem **iPad-Lautsprecher**. Ist ein Bluetooth-Lautsprecher
verbunden, bleibt die Ausgabe dort.

Tipps:
- Das Mikrofon möglichst weit vom iPad-Lautsprecher entfernt halten oder aufstellen, und nicht auf den Lautsprecher richten.
- Ein Ansteckmikrofon nah am Mund erlaubt leiseres Sprechen, dann muss das iPad nicht laut sein.
- Manche Klinken-Mikrofone brauchen einen TRRS-Stecker (4 Kontakte). Ein Adapter kann nötig sein.
- Ob ein externes Mikrofon erkannt wurde, sieht man nicht direkt in der App. Am einfachsten: sprechen und prüfen, ob die Stimme lauter und klarer klingt.

### Audio-Sitzung

Beim Drücken wird die Audio-Sitzung auf "Wiedergabe und Aufnahme" mit Lautsprecher-Ausgabe umgestellt (Bluetooth-A2DP erlaubt) und nach der Durchsage
wieder freigegeben und auf "Umgebung" zurückgesetzt. Kamera-Scan, Piepser und der unsichtbare Bluetooth-Scanner sind davon nicht betroffen.

## Echte Produkte per EAN (Produktbild und Preis aus dem Internet)

- Gültige **EAN-13** und **EAN-8** (Prüfziffer stimmt; UPC-A mit 12 Ziffern wird mit führender 0 ergänzt) werden angenommen, egal ob per Bluetooth-Scanner oder Kamera. Die Demo-Codes `100001`–`100012` funktionieren unverändert sofort.
- Beim ersten Scan einer neuen EAN wird der Artikel **sofort** mit einem stabilen Ersatzpreis (1–9 €, aus der EAN berechnet) und 🛍️/📦 gebucht. Oben erscheint kurz eine kleine Ladeanzeige (🛍️ + Kreisel). Der Scanner bleibt dabei frei.
- Name und Bild werden der Reihe nach bei **Open Food Facts**, **Open Beauty Facts** und **Open Products Facts** gesucht (deutsches Frontbild bevorzugt). Der Preis kommt parallel von **Open Prices**: Median der plausiblen EUR-Preise (0,20–50 €), kaufmännisch gerundet, mindestens 1 €, höchstens 20 €. Gibt es keinen EUR-Preis oder antwortet Open Prices nicht, bleibt der Ersatzpreis.
- Gelernte Produkte werden in `Documents/GelernteProdukte/produkte.json` gespeichert, die Bilder als JPEG in `Documents/GelernteProdukte/Bilder/`. Jeder weitere Scan ist dadurch sofort und funktioniert auch offline.
- Unbekannte, aber gültige EANs werden mit 📦 und Ersatzpreis gebucht und als "nicht gefunden" gespeichert (nach 7 Tagen wird erneut nachgesehen). Bei Netzwerkfehlern wird nichts dauerhaft als "nicht gefunden" gespeichert; beim nächsten Scan (frühestens nach 20 s) wird erneut geladen.
- Zeitlimits: 6 s pro Anfrage, 10 s pro Download.
- **Für Eltern:** Unten links in der Artikelliste 2 Sekunden auf die kleine Code-Anzeige drücken (vor dem ersten Scan auf die leere Ecke unten links). Dort lassen sich Preise gelernter Produkte mit − / + ändern und alle gelernten Produkte samt Bildern löschen.
- Ungültige oder unbekannte Codes, die keine gültige EAN sind, zeigen weiterhin das ❓.

- **Bücher (ISBN-13, beginnt mit 978 oder 979):** Das Cover wird zuerst bei der Deutschen Nationalbibliothek geladen (portal.dnb.de), der Name ist "Buch", der Preis der Ersatzpreis (1–9 €) bzw. ein Open-Prices-Preis.

## Kategorien und Wisch-Löschen

- Der Produktbereich zeigt zuerst **6 Kategorie-Kacheln** mit eigener Farbe: Obst (Gelb-Orange), Gemüse (Grün), Backwaren (Braun), Tierprodukte (Korallrot), Süßwaren (Pink/Lila), Getränke (Blau). Immer 2 × 3 mit breiten Kacheln (drei große Icons nebeneinander, Name darunter). Milch ist jetzt bei Tierprodukte.
- Antippen öffnet im selben Bereich die Artikel der Kategorie (6–8 Stück, ganze Euro). Die große Leiste oben mit Pfeil ← und Kategorie-Emojis führt zurück. Die Kassenliste bleibt sichtbar.
- Die Demo-Etiketten `100001`–`100012` funktionieren weiter; Ei, Käse und Pizza sind nur per Etikett buchbar. Die Kategorien und Artikel stehen in `Categories.swift`, die Ansicht in `CategoriesView.swift`.
- **Wisch-Löschen:** Eine Zeile in der Kassenliste nach links oder rechts wischen (roter Hintergrund mit 🗑️) entfernt den ganzen Eintrag. Kurzes Wischen springt zurück. Senkrechtes Wischen scrollt die Liste weiter.

## Scanner einrichten (HID-Modus)

1. Der Scanner muss im **HID-/Tastaturmodus** ("Bluetooth HID", "Keyboard Mode", "iOS-kompatibel") laufen. Das ist bei den meisten günstigen Modellen der Standard. Der Scanner tippt dann den Code wie eine Tastatur ein und schickt **Enter** hinterher. Falls er im SPP-Modus (serielle Verbindung) steht, funktioniert er am iPad nicht. In der Anleitung des Scanners steht, wie man per Setup-Barcode umschaltet.
2. Auf dem iPad: **Einstellungen → Bluetooth**, Scanner einschalten und in den Kopplungsmodus bringen, dann in der Liste antippen.
3. In der Anleitung des Scanners prüfen, dass **Code 128** aktiv ist (meistens ab Werk) und dass nach dem Code ein **Enter/CR-Suffix** gesendet wird. Ein Suffix-Tab wird von der App ebenfalls als Ende erkannt.
4. App starten, ein Etikett scannen. Unten links in der Liste erscheint klein der zuletzt empfangene Code (z. B. `⌨︎ 100001`). Das hilft bei der Fehlersuche.

Tipps: Etiketten in Originalgröße drucken (nicht "an Seite anpassen"), matt (nicht
glänzend) und entlang der gestrichelten Linie ausschneiden, damit links und rechts
vom Barcode der weiße Rand (Ruhezone) erhalten bleibt. Die Etiketten sind für die
iPad-Kamera etwas größer und höher als in der ersten Version (Balken ca. 44 mm breit,
18 mm hoch, Ruhezone je Seite ca. 7,6 mm). Die Barcodes wurden als Bild in mehreren
Auflösungen mit zbar gelesen: alle 12 Codes korrekt.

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
4. In Playgrounds oben rechts auf **▶︎ (Play)** tippen, die App startet im Vollbild.
5. Den Scanner koppeln (siehe oben) und los.

**Updates:** Swift Playgrounds kennt kein Git. Für Änderungen gibt es immer ein neues ZIP. Das neue ZIP wie oben entpacken. Das alte Projekt in Playgrounds vorher löschen oder umbenennen, damit es nicht doppelt vorhanden ist.

## Bekannte Einschränkungen

- Der Code wurde ohne Xcode/iPad geschrieben und nur sorgfältig geprüft, nicht kompiliert. Falls Playgrounds einen Fehler meldet, bitte die Meldung schicken.
- Die System-Sounds (`AudioServicesPlaySystemSound`) sind kurz und folgen dem Stumm-Schalter des iPads.
- "Neuer Kunde" löscht sofort ohne Rückfrage.
- Die Durchsage ist noch nicht auf dem iPad getestet (Rückkopplung, Lautstärke, Latenz, Klang). Bei Problemen den Modus 🎙 ⏪ benutzen.
- Die Kamera-Funktion ist auf dem iPad noch nicht getestet (Ausrichtung des Kamerabilds, Frontkamera, Berechtigungsdialog).
- Es gibt keine Datenhaltung: Die Liste ist nach dem Beenden der App weg (gewollt).

## Falls Swift Playgrounds beim Öffnen/Starten einen Fehler meldet

Version 0.1 hatte in `Package.swift` die Argumente von `.iOSApplication(...)` in der falschen
Reihenfolge ("Incorrect argument labels in call"). Die Reihenfolge ist jetzt wie in den
Playgrounds-Vorlagen: `name, targets, bundleIdentifier, teamIdentifier, displayVersion,
bundleVersion, appIcon, accentColor, supportedDeviceFamilies, supportedInterfaceOrientations,
capabilities`, mit `teamIdentifier: ""`.

Zum Eingrenzen gibt es `KaufladenKasse-ohne-Kamera.zip`: gleiche App ohne Kamera-Scan und ohne
Kamera-Berechtigung (Bluetooth-Scanner und Kacheln funktionieren).

**Notlösung, falls das Projekt gar nicht startet:**
1. In Swift Playgrounds **App** (neue, leere App) anlegen.
2. Die vorhandene `ContentView.swift` und die `...App.swift` löschen, dann alle `.swift`-Dateien aus `KaufladenKasse.swiftpm` hineinkopieren (Dateien-App oder Einfügen): `KaufladenKasseApp.swift`, `ContentView.swift`, `Components.swift`, `CheckoutStore.swift`, `ScannerCapture.swift`, `Product.swift` und (mit Kamera) `CameraScanner.swift`. `Package.swift` wird **nicht** kopiert.
3. Für die Kamera in der neuen App unter den App-Einstellungen → Fähigkeiten **Kamera** hinzufügen und einen Begründungstext eintragen.

