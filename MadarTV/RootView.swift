import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: ServerSettings
    @StateObject private var catalog = CatalogStore()

    var body: some View {
        Group {
            if let baseURL = settings.configuredURL {
                MainTabs(baseURL: baseURL)
                    .environmentObject(catalog)
                    .onAppear {
                        Task { await catalog.bootstrap(baseURL: baseURL) }
                    }
            } else {
                SetupView()
            }
        }
        .background(Color.madarBackground.ignoresSafeArea())
    }
}

private struct MainTabs: View {
    @EnvironmentObject private var catalog: CatalogStore
    let baseURL: URL

    var body: some View {
        TabView {
            NavigationView {
                BrowseView()
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("القنوات", systemImage: "play.tv.fill") }

            NavigationView {
                FavoritesView()
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("المفضلة", systemImage: "star.fill") }

            NavigationView {
                SettingsView(baseURL: baseURL)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .accentColor(Color.madarAccent)
        .fullScreenCover(item: $catalog.playRequest) { request in
            NativePlayerView(baseURL: baseURL, request: request)
                .environmentObject(catalog)
        }
    }
}

struct BrandHeader: View {
    var compact = false

    var body: some View {
        HStack(spacing: 12) {
            BrandMark(size: compact ? 38 : 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("مـدار")
                    .font(.system(size: compact ? 21 : 26, weight: .bold, design: .rounded))
                Text("Developed by enawi")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(Color.madarAccent)
                    .environment(\.layoutDirection, .leftToRight)
            }
            Spacer()
        }
    }
}

struct BrandMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [Color(red: 0.09, green: 0.25, blue: 0.18), Color.madarBackground]),
                        center: .center,
                        startRadius: 1,
                        endRadius: size * 0.7
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                        .stroke(Color.madarAccent.opacity(0.45), lineWidth: 1)
                )
            Ellipse()
                .stroke(Color.madarAccent, lineWidth: max(1.2, size * 0.045))
                .frame(width: size * 0.73, height: size * 0.45)
                .rotationEffect(.degrees(-28))
            Image(systemName: "play.fill")
                .font(.system(size: size * 0.32, weight: .bold))
                .foregroundColor(Color.madarLime)
                .offset(x: size * 0.04)
        }
        .frame(width: size, height: size)
    }
}

extension Color {
    static let madarBackground = Color(red: 0.025, green: 0.055, blue: 0.042)
    static let madarPanel = Color(red: 0.04, green: 0.09, blue: 0.067)
    static let madarPanelRaised = Color(red: 0.065, green: 0.13, blue: 0.10)
    static let madarAccent = Color(red: 0.35, green: 0.94, blue: 0.68)
    static let madarLime = Color(red: 0.84, green: 1.0, blue: 0.40)
}
