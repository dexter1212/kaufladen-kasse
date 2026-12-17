import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = CheckoutStore()
    @State private var showCamera = false
    // @State statt @StateObject: ContentView muss nicht bei jedem Pegel neu zeichnen.
    @State private var announcer = PAAnnouncer()
    @Environment(\.scenePhase) private var scenePhase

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
                MicDeniedOverlay(announcer: announcer)
                SpeakArrowOverlay(announcer: announcer)
                VStack {
                    LookupLoadingBadge(store: store)
                    Spacer()
                }
            }
        }
        .background(
            ScannerCapture(
                onScan: { code in
                    store.handleScan(code)
                },
                paused: showCamera || store.showParentView
            )
            .frame(width: 1, height: 1)
            .opacity(0.01)
            .allowsHitTesting(false)
        )
        .sheet(isPresented: $store.showParentView) {
            ParentProductsView(store: store)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraScanView(store: store)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                announcer.end()
            }
        }
        .onChange(of: showCamera) { _, isOpen in
            if isOpen {
                announcer.end()
            }
        }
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
                TotalBarView(store: store, announcer: announcer, showCamera: $showCamera)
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
            TotalBarView(store: store, announcer: announcer, showCamera: $showCamera)
        }
        .padding(16)
    }
}
