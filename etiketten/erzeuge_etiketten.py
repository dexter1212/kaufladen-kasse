#!/usr/bin/env python3
"""Erzeugt druckbare Barcode-Etiketten (Code 128) für alle Demo-Artikel.

Die Artikel (Name, Barcode, Preis, Emoji) werden direkt aus
KaufladenKasse.swiftpm/Product.swift gelesen, damit App und Etiketten immer
zusammenpassen.

Benötigt:  pip install reportlab pillow
Emoji:     Schrift "Noto Color Emoji" (Linux: Paket fonts-noto-color-emoji)
Aufruf:    python3 etiketten/erzeuge_etiketten.py
Ergebnis:  etiketten/demo-etiketten.pdf  (A4, 3 x 4 Etiketten)
"""
import io
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from reportlab.graphics.barcode.code128 import Code128
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas

HIER = Path(__file__).resolve().parent
SWIFT_DATEI = HIER.parent / "KaufladenKasse.swiftpm" / "Product.swift"
AUSGABE = HIER / "demo-etiketten.pdf"

EMOJI_FONT_PFADE = [
    "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf",
    "/usr/share/fonts/noto/NotoColorEmoji.ttf",
    "/System/Library/Fonts/Apple Color Emoji.ttc",
]
TEXT_FONT_PFADE = [
    ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
    ("/Library/Fonts/Arial Unicode.ttf"),
]

SPALTEN, ZEILEN = 3, 4
BALKEN_BREITE = 0.65 * mm   # breite Balken = auch mit der iPad-Kamera gut lesbar
BALKEN_HOEHE = 18 * mm
# Weißer Rand links und rechts vom Barcode (Ruhezone), mindestens 10 Balkenbreiten
RUHEZONE = 6.5 * mm   # entspricht 10 Balkenbreiten


def lade_artikel():
    text = SWIFT_DATEI.read_text(encoding="utf-8")
    muster = re.compile(
        r'Product\(name: "([^"]+)", barcode: "(\d+)", price: (\d+), emoji: "([^"]+)"'
    )
    artikel = [
        {"name": n, "barcode": b, "preis": int(p), "emoji": e}
        for n, b, p, e in muster.findall(text)
    ]
    if not artikel:
        raise SystemExit("Keine Artikel in Product.swift gefunden")
    return artikel


def emoji_bild(emoji):
    """Rendert ein Emoji als PNG (Noto Color Emoji ist nur in Größe 109 verfügbar)."""
    for pfad in EMOJI_FONT_PFADE:
        if Path(pfad).exists():
            font = ImageFont.truetype(pfad, 109)
            break
    else:
        return None
    bild = Image.new("RGBA", (136, 128), (255, 255, 255, 0))
    ImageDraw.Draw(bild).text((0, 0), emoji, font=font, embedded_color=True)
    daten = io.BytesIO()
    bild.crop(bild.getbbox() or (0, 0, 136, 128)).save(daten, "PNG")
    daten.seek(0)
    return ImageReader(daten)


def main():
    for pfad in TEXT_FONT_PFADE:
        if Path(pfad).exists():
            pdfmetrics.registerFont(TTFont("Text", pfad))
            break
    else:
        raise SystemExit("Keine passende TTF-Schrift gefunden (DejaVuSans-Bold)")

    artikel = lade_artikel()
    seite_b, seite_h = A4
    rand = 10 * mm
    zelle_b = (seite_b - 2 * rand) / SPALTEN
    zelle_h = (seite_h - 2 * rand) / ZEILEN
    pro_seite = SPALTEN * ZEILEN

    pdf = canvas.Canvas(str(AUSGABE), pagesize=A4)
    pdf.setTitle("Kaufladen-Kasse – Demo-Etiketten")

    for i, a in enumerate(artikel):
        if i > 0 and i % pro_seite == 0:
            pdf.showPage()
        platz = i % pro_seite
        spalte, zeile = platz % SPALTEN, platz // SPALTEN
        x0 = rand + spalte * zelle_b
        y0 = seite_h - rand - (zeile + 1) * zelle_h

        # Schneiderahmen
        pdf.setStrokeColorRGB(0.6, 0.6, 0.6)
        pdf.setDash(2, 2)
        pdf.setLineWidth(0.5)
        pdf.roundRect(x0 + 2 * mm, y0 + 2 * mm, zelle_b - 4 * mm, zelle_h - 4 * mm, 4 * mm)
        pdf.setDash()

        mitte = x0 + zelle_b / 2

        # Emoji
        bild = emoji_bild(a["emoji"])
        oben = y0 + zelle_h - 5 * mm
        if bild:
            groesse = 17 * mm
            pdf.drawImage(bild, mitte - groesse / 2, oben - groesse, groesse, groesse,
                          mask="auto", preserveAspectRatio=True, anchor="c")
        else:
            pdf.setFont("Text", 12)
            pdf.drawCentredString(mitte, oben - 14 * mm, "(Emoji-Schrift fehlt)")

        # Name und Preis
        pdf.setFillColorRGB(0, 0, 0)
        pdf.setFont("Text", 13)
        pdf.drawCentredString(mitte, y0 + 43 * mm, a["name"])
        pdf.setFont("Text", 22)
        pdf.drawCentredString(mitte, y0 + 34.5 * mm, f'{a["preis"]} \u20ac')

        # Code 128, Ziffern darunter. Links und rechts bleibt eine breite
        # weiße Ruhezone, damit auch die iPad-Kamera den Code sicher findet.
        code = Code128(a["barcode"], barWidth=BALKEN_BREITE, barHeight=BALKEN_HOEHE,
                       quiet=False, humanReadable=False)
        balken_unten = y0 + 10 * mm
        code.drawOn(pdf, mitte - code.width / 2, balken_unten)
        frei = (zelle_b - 4 * mm - code.width) / 2
        if frei < RUHEZONE:
            print(f"Warnung: Ruhezone bei {a['barcode']} nur {frei / mm:.1f} mm")
        pdf.setFont("Text", 9)
        pdf.drawCentredString(mitte, y0 + 5.5 * mm, a["barcode"])

    pdf.save()
    print(f"{len(artikel)} Etiketten -> {AUSGABE}")


if __name__ == "__main__":
    main()
