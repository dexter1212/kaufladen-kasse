import SwiftUI

// MARK: - Kategorie-Übersicht und Artikel einer Kategorie

/// Produktbereich: zuerst 6 große Kategorie-Kacheln, nach dem Antippen die
/// Artikel dieser Kategorie. Alles im selben Panel, die Kassenliste bleibt sichtbar.
struct ProductGridView: View {
    @ObservedObject var store: CheckoutStore
    @State private var selectedCategoryID: String? = nil

    private var selectedCategory: ProductCategory? {
        guard let id = selectedCategoryID else { return nil }
        return Catalog.categories.first(where: { $0.id == id })
    }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(selectedCategory?.color.opacity(0.16) ?? Color.white.opacity(0.55))

                if let category = selectedCategory {
                    CategoryProductsView(store: store, category: category, landscape: landscape) {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            selectedCategoryID = nil
                        }
                    }
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                } else {
                    CategoryOverviewView(landscape: landscape) { category in
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            selectedCategoryID = category.id
                        }
                    }
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
    }
}

/// 6 Kategorie-Kacheln quer: immer 2 Spalten × 3 Reihen mit breiten Kacheln,
/// großes Icon links, großer fetter Kategoriename rechts.
struct CategoryOverviewView: View {
    let landscape: Bool
    let onSelect: (ProductCategory) -> Void

    var body: some View {
        let columnCount = 2
        let rowCount = 3
        GeometryReader { geo in
            let spacing: CGFloat = 12
            let padding: CGFloat = 12
            let tileWidth: CGFloat = (geo.size.width - padding * 2 - spacing * CGFloat(columnCount - 1)) / CGFloat(columnCount)
            let tileHeight: CGFloat = (geo.size.height - padding * 2 - spacing * CGFloat(rowCount - 1)) / CGFloat(rowCount)
            VStack(spacing: spacing) {
                ForEach(0..<rowCount, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(0..<columnCount, id: \.self) { column in
                            let index = row * columnCount + column
                            if index < Catalog.categories.count {
                                let category = Catalog.categories[index]
                                Button {
                                    onSelect(category)
                                } label: {
                                    CategoryTileView(category: category, width: tileWidth, height: tileHeight)
                                }
                                .buttonStyle(BounceButtonStyle())
                                .accessibilityLabel(category.name)
                            }
                        }
                    }
                }
            }
            .padding(padding)
        }
    }
}

struct CategoryTileView: View {
    let category: ProductCategory
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let safeW: CGFloat = max(width, 40)
        let safeH: CGFloat = max(height, 40)
        let iconSize: CGFloat = min(safeH * 0.56, safeW * 0.26)
        let titleSize: CGFloat = min(safeH * 0.36, safeW * 0.15)
        let smallEmojiSize: CGFloat = iconSize * 0.5
        let hSpacing: CGFloat = max(safeW * 0.04, 6)

        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [category.color.opacity(0.75), category.color],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            HStack(spacing: hSpacing) {
                VStack(spacing: 0) {
                    Text(category.emojis.first ?? "🛒")
                        .font(.system(size: iconSize))
                    if category.emojis.count > 1 && safeH > 90 {
                        HStack(spacing: 2) {
                            ForEach(Array(category.emojis.dropFirst().enumerated()), id: \.offset) { item in
                                Text(item.element)
                                    .font(.system(size: smallEmojiSize))
                            }
                        }
                    }
                }
                .shadow(color: Color.black.opacity(0.15), radius: 2, x: 0, y: 2)
                .frame(width: safeW * 0.34)

                Text(category.name)
                    .font(.system(size: titleSize, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                    .shadow(color: Color.black.opacity(0.28), radius: 2, x: 0, y: 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, max(safeW * 0.04, 6))
            .padding(.vertical, 6)
        }
        .frame(width: max(width, 0), height: max(height, 0))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.white, lineWidth: 4)
        )
        .shadow(color: category.color.opacity(0.45), radius: 5, x: 0, y: 3)
    }
}

/// Artikel einer Kategorie mit großer Zurück-Leiste oben.
struct CategoryProductsView: View {
    @ObservedObject var store: CheckoutStore
    let category: ProductCategory
    let landscape: Bool
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Button {
                onBack()
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                        Image(systemName: "chevron.left")
                            .font(.system(size: 34, weight: .heavy))
                            .foregroundStyle(category.color)
                    }
                    .frame(width: 64, height: 64)
                    .shadow(color: Color.black.opacity(0.15), radius: 3, x: 0, y: 2)

                    Text(category.symbol)
                        .font(.system(size: 38))
                    Text(category.name)
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .shadow(color: Color.black.opacity(0.22), radius: 2, x: 0, y: 1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(category.color)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(Color.white, lineWidth: 3)
                )
            }
            .buttonStyle(BounceButtonStyle())
            .accessibilityLabel("Zurück zu den Kategorien")

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: landscape ? 110 : 120), spacing: 12)], spacing: 12) {
                    ForEach(category.products) { product in
                        Button {
                            store.add(product)
                        } label: {
                            CategoryProductTileView(product: product, accent: category.color)
                        }
                        .buttonStyle(BounceButtonStyle())
                        .accessibilityLabel("\(product.name), \(product.price) Euro")
                    }
                }
                .padding(.bottom, 6)
            }
        }
        .padding(12)
    }
}

/// Artikelkachel im Farbschema der Kategorie.
struct CategoryProductTileView: View {
    let product: Product
    let accent: Color

    var body: some View {
        VStack(spacing: 4) {
            ProductArtwork(product: product, size: 80)
            Text(Money.format(product.price))
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.primary)
            Text(product.name)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.primary.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 6)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(accent.opacity(0.85), lineWidth: 4)
        )
    }
}

// MARK: - Zeile zur Seite rauswischen

/// Macht eine Kassenzeile nach links oder rechts rauswischbar.
/// Waagerechtes Wischen verschiebt die Zeile, senkrechtes Wischen scrollt weiter die Liste.
struct SwipeToDeleteRow<Content: View>: View {
    let onDelete: () -> Void
    let content: Content

    @State private var offset: CGFloat = 0
    @State private var isHorizontal: Bool? = nil
    @State private var rowWidth: CGFloat = 300
    @State private var isDeleting = false

    init(onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.onDelete = onDelete
        self.content = content()
    }

    var body: some View {
        ZStack {
            // Roter Hintergrund mit Papierkorb auf der Seite, von der weggezogen wird.
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.toyRed)
            HStack {
                if offset > 0 {
                    Text("🗑️")
                        .font(.system(size: 52))
                        .padding(.leading, 28)
                    Spacer()
                } else if offset < 0 {
                    Spacer()
                    Text("🗑️")
                        .font(.system(size: 52))
                        .padding(.trailing, 28)
                }
            }
            .opacity(min(Double(abs(offset)) / 60.0, 1.0))

            content
                // Deckend hinterlegen, damit der rote Hintergrund nur beim Wischen sichtbar wird.
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.white)
                )
                .offset(x: offset)
        }
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { rowWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, newWidth in
                        rowWidth = newWidth
                    }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .contentShape(Rectangle())
        .simultaneousGesture(dragGesture)
        .accessibilityAction(named: "Entfernen") {
            deleteRow(direction: -1)
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                guard !isDeleting else { return }
                if isHorizontal == nil {
                    isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                }
                if isHorizontal == true {
                    offset = value.translation.width
                }
            }
            .onEnded { value in
                defer { isHorizontal = nil }
                guard !isDeleting, isHorizontal == true else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        offset = 0
                    }
                    return
                }
                let threshold = max(rowWidth * 0.35, 90)
                let predicted = value.predictedEndTranslation.width
                if abs(value.translation.width) > threshold || abs(predicted) > threshold * 1.6 {
                    deleteRow(direction: value.translation.width < 0 ? -1 : 1)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        offset = 0
                    }
                }
            }
    }

    private func deleteRow(direction: CGFloat) {
        guard !isDeleting else { return }
        isDeleting = true
        withAnimation(.easeIn(duration: 0.2)) {
            offset = direction * (rowWidth + 60)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            onDelete()
        }
    }
}
