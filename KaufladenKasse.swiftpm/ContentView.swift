import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = CheckoutStore()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ShopBackground()
                VStack(spacing: 0) {
                    AwningView()
                    if geo.size.width > geo.size.height {
                        landscapeLayout(width: geo.size.width)
                    } else {
                        portraitLayout(height: geo.size.height)
                    }
                }
                FeedbackOverlay(store: store)
            }
        }
        .background(
            ScannerCapture { code in
                store.handleScan(code)
            }
        )
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.light)
        .onAppear {
            // Bildschirm soll beim Spielen nicht ausgehen.
            UIApplication.shared.isIdleTimerDisabled = true
        }
    }

    private func landscapeLayout(width: CGFloat) -> some View {
        HStack(spacing: 16) {
            VStack(spacing: 12) {
                CartListView(store: store)
                TotalBarView(store: store)
            }
            .frame(maxWidth: .infinity)

            ProductGridView(store: store)
                .frame(width: width * 0.42)
        }
        .padding(16)
    }

    private func portraitLayout(height: CGFloat) -> some View {
        VStack(spacing: 12) {
            ProductGridView(store: store)
                .frame(height: height * 0.34)
            CartListView(store: store)
            TotalBarView(store: store)
        }
        .padding(16)
    }
}
