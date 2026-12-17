import SwiftUI
import UIKit

/// Eltern-Ansicht: gelernte EAN-Produkte ansehen, Preise anpassen, Cache zurücksetzen.
/// Wird geöffnet, indem man unten links 2 Sekunden auf die kleine Code-Anzeige drückt.
struct ParentProductsView: View {
    @ObservedObject var store: CheckoutStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Group {
                if store.learnedProducts.isEmpty {
                    VStack(spacing: 16) {
                        Text("📦")
                            .font(.system(size: 90))
                        Text("Noch keine EAN-Produkte gelernt.\nEinfach einen Artikel mit EAN-Barcode scannen.")
                            .font(.system(size: 20, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                } else {
                    List {
                        Section {
                            ForEach(store.learnedProducts) { item in
                                LearnedProductRow(store: store, item: item)
                            }
                        } footer: {
                            Text("Preise sind ganze Euro. Ein selbst eingestellter Preis wird nicht mehr automatisch überschrieben.\nQuelle der Produktbilder und Namen: Open Food Facts, Open Beauty Facts, Open Products Facts (Bilder CC-BY-SA). Preise: Open Prices.")
                        }
                    }
                }
            }
            .navigationTitle("Gelernte Produkte")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zurücksetzen", role: .destructive) {
                        confirmReset = true
                    }
                    .disabled(store.learnedProducts.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog("Alle gelernten EAN-Produkte und Bilder löschen?",
                                isPresented: $confirmReset,
                                titleVisibility: .visible) {
                Button("Alle löschen", role: .destructive) {
                    store.resetLearnedProducts()
                }
                Button("Abbrechen", role: .cancel) {}
            }
        }
        .onAppear {
            store.loadLearnedProducts()
        }
    }
}

struct LearnedProductRow: View {
    @ObservedObject var store: CheckoutStore
    let item: LearnedProduct

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(white: 0.95))
                if let image = store.learnedImage(item) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .padding(4)
                } else {
                    Text(item.status == .found ? "🛍️" : "📦")
                        .font(.system(size: 36))
                }
            }
            .frame(width: 72, height: 72)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.name)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .lineLimit(2)
                Text(item.ean)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(.secondary)
                Text(detailText)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 10) {
                Button {
                    store.setCustomPrice(item.price - 1, for: item.ean)
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 34))
                }
                .disabled(item.price <= 1)

                Text(Money.format(item.price))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .frame(minWidth: 70)

                Button {
                    store.setCustomPrice(item.price + 1, for: item.ean)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 34))
                }
                .disabled(item.price >= 99)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }

    private var detailText: String {
        var parts: [String] = []
        switch item.status {
        case .found:
            parts.append(item.source.isEmpty ? "gefunden" : item.source)
        case .notFound:
            parts.append("online nicht gefunden")
        case .offline:
            parts.append("offline")
        }
        if item.priceIsCustom {
            parts.append("Preis selbst eingestellt")
        } else if item.priceFromOpenPrices {
            if item.source == "DNB" || item.source == "Hugendubel" || item.source == "Alternate" {
                parts.append("Preis: \(item.source)")
            } else {
                parts.append("Preis: Open Prices")
            }
        } else {
            parts.append("Preis: Ersatzwert")
        }
        if item.imageFile == nil {
            parts.append("kein Bild")
        }
        return parts.joined(separator: " · ")
    }
}
