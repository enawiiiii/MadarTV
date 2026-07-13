import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: ServerSettings

    var body: some View {
        Group {
            if settings.isConfigured {
                PlayerScreen()
            } else {
                SetupView()
            }
        }
        .background(Color.madarBackground.ignoresSafeArea())
    }
}

private struct PlayerScreen: View {
    @EnvironmentObject private var settings: ServerSettings
    @State private var reloadToken = 0
    @State private var connectionMessage = ""
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                BrandMark(size: 30)

                VStack(alignment: .leading, spacing: 1) {
                    Text("مـدار")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text(connectionMessage.isEmpty ? "متصل بالخادم المحلي" : connectionMessage)
                        .font(.caption2)
                        .foregroundStyle(connectionMessage.isEmpty ? Color.madarAccent : .orange)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    connectionMessage = "إعادة الاتصال..."
                    reloadToken += 1
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("إعادة تحميل")

                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                }
                .accessibilityLabel("إعدادات الخادم")
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 52)
            .background(Color.madarPanel)

            if let url = settings.configuredURL {
                WebPlayerView(url: url, reloadToken: reloadToken, statusMessage: $connectionMessage)
                    .ignoresSafeArea(.container, edges: .bottom)
            }
        }
        .sheet(isPresented: $showingSettings) {
            SetupView(isEditing: true) {
                showingSettings = false
                reloadToken += 1
            }
            .environmentObject(settings)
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
                        colors: [Color(red: 0.09, green: 0.25, blue: 0.18), Color.madarBackground],
                        center: .center,
                        startRadius: 1,
                        endRadius: size * 0.7
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                        .stroke(Color.madarAccent.opacity(0.45), lineWidth: 1)
                }

            Ellipse()
                .stroke(Color.madarAccent, lineWidth: max(1.2, size * 0.045))
                .frame(width: size * 0.73, height: size * 0.45)
                .rotationEffect(.degrees(-28))

            Image(systemName: "play.fill")
                .font(.system(size: size * 0.32, weight: .bold))
                .foregroundStyle(Color.madarLime)
                .offset(x: size * 0.04)
        }
        .frame(width: size, height: size)
    }
}

extension Color {
    static let madarBackground = Color(red: 0.025, green: 0.055, blue: 0.042)
    static let madarPanel = Color(red: 0.04, green: 0.09, blue: 0.067)
    static let madarAccent = Color(red: 0.35, green: 0.94, blue: 0.68)
    static let madarLime = Color(red: 0.84, green: 1.0, blue: 0.40)
}

