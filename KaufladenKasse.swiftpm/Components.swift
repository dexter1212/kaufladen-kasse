import SwiftUI
import UIKit

// MARK: - Grafik eines Artikels

/// Große, farbige Kachel mit Emoji (oder optional einem Bild aus dem Asset-Katalog).
struct ProductArtwork: View {
    let product: Product
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [product.tileColor.opacity(0.55), product.tileColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            if let imageName = product.imageName {
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.1)
            } else if let file = product.localImageFile,
                      let uiImage = LearnedImageLoader.image(named: file) {
                // Heruntergeladenes Produktbild auf weißem, abgerundetem Feld.
                RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                    .fill(Color.white)
                    .padding(size * 0.06)
                Image(uiImage: uiImage)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.14, style: .continuous))
                    .padding(size * 0.11)
            } else {
                Text(product.emoji)
                    .font(.system(size: size * 0.58))
            }
        }
        .frame(width: size, height: size)
        .shadow(color: product.tileColor.opacity(0.35), radius: 4, x: 0, y: 3)
        .accessibilityHidden(true)
    }
}

/// Lädt gelernte Produktbilder aus dem Cache-Ordner (mit kleinem Speicher-Cache).
enum LearnedImageLoader {
    private static let cache = LearnedProductCache.shared

    static func image(named fileName: String) -> UIImage? {
        return cache.image(named: fileName)
    }
}

// MARK: - Ladeanzeige beim ersten Online-Abruf

struct LookupLoadingBadge: View {
    @ObservedObject var store: CheckoutStore

    var body: some View {
        ZStack {
            if !store.loadingEANs.isEmpty {
                HStack(spacing: 12) {
                    Text("🛍️")
                        .font(.system(size: 40))
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(1.6)
                        .frame(width: 44, height: 44)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.white.opacity(0.92)))
                .shadow(color: Color.black.opacity(0.15), radius: 5, x: 0, y: 3)
                .padding(.top, 34)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityLabel("Produkt wird geladen")
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.loadingEANs.isEmpty)
        .allowsHitTesting(false)
    }
}

// MARK: - Button-Stil

struct BounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

// MARK: - Hintergrund und Markise

struct ShopBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.78, green: 0.92, blue: 1.00),
                Color(red: 1.00, green: 0.96, blue: 0.80)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct AwningView: View {
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<16, id: \.self) { index in
                Rectangle()
                    .fill(index % 2 == 0 ? Color.toyRed : Color.white)
            }
        }
        .frame(height: 24)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black.opacity(0.10))
                .frame(height: 3)
        }
    }
}

// MARK: - Gescannte Liste

struct CartRowView: View {
    let line: CartLine
    let highlighted: Bool

    var body: some View {
        HStack(spacing: 14) {
            ProductArtwork(product: line.product, size: 88)
            Text("\(line.quantity) ×")
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(minWidth: 90, alignment: .leading)
            Text(Money.format(line.product.price))
                .font(.system(size: 36, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer(minLength: 8)
            Text(Money.format(line.total))
                .font(.system(size: 56, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(line.product.tileColor.opacity(0.20))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(line.product.tileColor.opacity(0.7), lineWidth: 3)
        )
        .scaleEffect(highlighted ? 1.04 : 1.0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(line.quantity) mal \(line.product.name), \(line.total) Euro")
    }
}

struct CartListView: View {
    @ObservedObject var store: CheckoutStore
    @ObservedObject var announcer: PAAnnouncer

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.white.opacity(0.85))

            if store.lines.isEmpty {
                VStack(spacing: 8) {
                    Text("🛒")
                        .font(.system(size: 120))
                    Text("📷 ➜ 🧾")
                        .font(.system(size: 40))
                        .opacity(0.6)
                }
                .transition(.opacity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(store.lines) { line in
                            CartRowView(line: line, highlighted: store.highlightedID == line.id)
                                .transition(
                                    .asymmetric(
                                        insertion: .move(edge: .top).combined(with: .opacity),
                                        removal: .opacity
                                    )
                                )
                        }
                    }
                    .padding(14)
                }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            VStack(alignment: .trailing, spacing: 4) {
                if !announcer.debugText.isEmpty {
                    // Kleine Diagnosezeile für Erwachsene
                    Text(announcer.debugText)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Color.gray.opacity(0.8))
                }
                // Nur für Erwachsene: Durchsage live oder nach dem Loslassen
                AnnounceModeToggle(announcer: announcer)
            }
            .padding(10)
        }
        .overlay(alignment: .bottomLeading) {
            if store.lastCode.isEmpty {
                // Vor dem ersten Scan: unsichtbare Ecke, 2 Sekunden gedrückt halten für die Eltern-Ansicht.
                Color.clear
                    .frame(width: 70, height: 44)
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 2) {
                        store.showParentView = true
                    }
            } else {
                // Kleine Hilfe für Erwachsene: zuletzt empfangener Scanner-Code.
                // 2 Sekunden gedrückt halten öffnet die Eltern-Ansicht (gelernte Produkte).
                Text("⌨︎ \(store.lastCode)")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(Color.gray.opacity(0.7))
                    .padding(10)
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 2) {
                        store.showParentView = true
                    }
            }
        }
    }
}

// MARK: - Summe, Neuer Kunde, Ton

struct NewCustomerButton: View {
    @ObservedObject var store: CheckoutStore

    var body: some View {
        Button {
            store.newCustomer()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.toyYellow, Color.toyOrange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("👋")
                    .font(.system(size: 62))
                Text("✨")
                    .font(.system(size: 26))
                    .offset(x: 28, y: -28)
            }
            .frame(width: 92, height: 92)
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(Color.white, lineWidth: 4)
            )
            .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 3)
        }
        .buttonStyle(BounceButtonStyle())
        .accessibilityLabel("Neuer Kunde")
    }
}

struct SoundToggleButton: View {
    @ObservedObject var store: CheckoutStore

    var body: some View {
        Button {
            store.soundOn.toggle()
        } label: {
            Text(store.soundOn ? "🔊" : "🔇")
                .font(.system(size: 30))
                .frame(width: 60, height: 60)
                .background(Circle().fill(Color.white.opacity(0.85)))
        }
        .buttonStyle(BounceButtonStyle())
        .accessibilityLabel(store.soundOn ? "Ton aus" : "Ton an")
    }
}

struct CameraButton: View {
    @Binding var showCamera: Bool

    var body: some View {
        Button {
            showCamera = true
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.toyBlue, Color.toyPurple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("📷")
                    .font(.system(size: 54))
            }
            .frame(width: 92, height: 92)
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(Color.white, lineWidth: 4)
            )
            .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 3)
        }
        .buttonStyle(BounceButtonStyle())
        .accessibilityLabel("Mit Kamera scannen")
    }
}

struct TotalBarView: View {
    @ObservedObject var store: CheckoutStore
    @ObservedObject var announcer: PAAnnouncer
    @Binding var showCamera: Bool

    var body: some View {
        HStack(spacing: 12) {
            NewCustomerButton(store: store)
            CameraButton(showCamera: $showCamera)
            AnnounceButton(announcer: announcer, chimes: store.soundOn)
            SoundToggleButton(store: store)
            Spacer(minLength: 0)
            Text(Money.format(store.total))
                .font(.system(size: 108, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.total)
                .accessibilityLabel("Summe \(store.total) Euro")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.toyGreen, Color.toyTeal],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .shadow(color: Color.black.opacity(0.15), radius: 5, x: 0, y: 3)
    }
}

// MARK: - Produktkacheln zum Testen ohne Scanner

struct ProductTileView: View {
    let product: Product

    var body: some View {
        VStack(spacing: 4) {
            ProductArtwork(product: product, size: 84)
            Text(Money.format(product.price))
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.primary)
            Text(product.name)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(product.tileColor.opacity(0.6), lineWidth: 3)
        )
    }
}

struct ProductGridView: View {
    @ObservedObject var store: CheckoutStore

    private let columns = [GridItem(.adaptive(minimum: 120), spacing: 12)]

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.white.opacity(0.55))
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Catalog.products) { product in
                        Button {
                            store.add(product)
                        } label: {
                            ProductTileView(product: product)
                        }
                        .buttonStyle(BounceButtonStyle())
                        .accessibilityLabel("\(product.name), \(product.price) Euro")
                    }
                }
                .padding(12)
            }
        }
    }
}

// MARK: - Rückmeldungen (unbekannter Code, Neuer Kunde)

struct ShakeEffect: GeometryEffect {
    var travel: CGFloat
    var shakes: CGFloat

    init(shakes: CGFloat, travel: CGFloat = 14) {
        self.shakes = shakes
        self.travel = travel
    }

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let dx = travel * sin(shakes * .pi * 2)
        return ProjectionTransform(CGAffineTransform(translationX: dx, y: 0))
    }
}

struct UnknownBadge: View {
    @State private var shakes: CGFloat = 0

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.toyYellow)
            Circle()
                .strokeBorder(Color.white, lineWidth: 8)
            Text("❓")
                .font(.system(size: 150))
        }
        .frame(width: 260, height: 260)
        .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 6)
        .modifier(ShakeEffect(shakes: shakes))
        .onAppear {
            withAnimation(.linear(duration: 0.6)) {
                shakes = 3
            }
        }
    }
}

struct GoodbyeBadge: View {
    var body: some View {
        Text("👋✨")
            .font(.system(size: 200))
            .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 6)
    }
}

struct FeedbackOverlay: View {
    @ObservedObject var store: CheckoutStore

    var body: some View {
        ZStack {
            if store.showUnknown {
                UnknownBadge()
                    .transition(.scale.combined(with: .opacity))
            }
            if store.showGoodbye {
                GoodbyeBadge()
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .allowsHitTesting(false)
    }
}
