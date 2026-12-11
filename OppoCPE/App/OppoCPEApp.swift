import SwiftUI
import UIKit
import WebKit

@main
struct OppoCPEApp: App {
    @StateObject private var store = OppoStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: OppoStore
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ZStack {
            // 隐藏的 WKWebView 宿主（保持 OPPO 会话）
            BridgeHost()
                .frame(width: 200, height: 200)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .allowsHitTesting(false)
                .zIndex(-1)

            if store.isLoggedIn {
                MainTabView()
            } else {
                LoginView()
            }

            // Toast
            if let t = store.toastText {
                VStack {
                    Spacer()
                    GlassToast(text: t, kind: store.toastKind)
                        .padding(.bottom, 130)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .animation(.easeOut(duration: 0.25), value: store.toastText)
                .allowsHitTesting(false)
            }
        }
        .task {
            await store.tryAutoLogin()
        }
        .onChange(of: phase) { newPhase in
            switch newPhase {
            case .active:
                store.ensureAlive()
                Task { await store.checkOnForeground() }
            case .inactive, .background:
                store.stopPolling()
            @unknown default:
                break
            }
        }
        .onReceive(Timer.publish(every: 5, on: .main, in: .common).autoconnect()) { _ in
            store.ensureAlive()
        }
    }
}

/// 把 OPPO 的 WKWebView 挂到视图树里
struct BridgeHost: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        OppoBridge.shared.attach(to: v)
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

struct MainTabView: View {
    @EnvironmentObject var store: OppoStore
    @State private var selection = 0

    private let items: [GlassTabBar.Item] = [
        .init(id: 0, title: "首页", icon: "house.fill"),
        .init(id: 1, title: "设备", icon: "desktopcomputer"),
        .init(id: 2, title: "Wi-Fi", icon: "wifi"),
        .init(id: 3, title: "参数", icon: "doc.text.fill"),
        .init(id: 4, title: "设置", icon: "gearshape.fill")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selection {
                case 0: HomeView()
                case 1: DevicesView()
                case 2: WifiView()
                case 3: InfoView()
                default: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            GlassTabBar(items: items, selection: $selection)
                .zIndex(20)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}
