import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: ServerSettings
    @EnvironmentObject private var catalog: CatalogStore
    let baseURL: URL

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                BrandHeader()
                    .padding(.top, 14)

                VStack(alignment: .leading, spacing: 12) {
                    Label("الخادم الحالي", systemImage: "server.rack")
                        .font(.headline)
                    Text(settings.serverURL)
                        .font(.footnote.monospaced())
                        .foregroundStyle(Color.madarAccent)
                        .textSelection(.enabled)
                        .environment(\.layoutDirection, .leftToRight)

                    NavigationLink {
                        SetupView(isEditing: true) {
                            if let newURL = settings.configuredURL {
                                Task { await catalog.reload(baseURL: newURL) }
                            }
                        }
                    } label: {
                        Label("تغيير عنوان الخادم", systemImage: "network")
                    }

                    Button {
                        Task { await catalog.reload(baseURL: baseURL) }
                    } label: {
                        Label("اختبار الاتصال وتحديث البيانات", systemImage: "arrow.clockwise")
                    }
                }
                .settingsCard()

                VStack(alignment: .leading, spacing: 12) {
                    Label("حول التطبيق", systemImage: "info.circle.fill")
                        .font(.headline)
                    Text("مدار — مشغل رياضي محلي لأجهزة iPhone وiPad.")
                        .foregroundStyle(.secondary)
                    Divider().overlay(Color.white.opacity(0.1))
                    Text("Developed by enawi")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.madarAccent)
                        .environment(\.layoutDirection, .leftToRight)
                    Text("© 2026 enawi. All rights reserved.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .environment(\.layoutDirection, .leftToRight)
                    Text("الإصدار 1.0.0")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .settingsCard()

                RightsFooter()
            }
            .padding(.horizontal, 18)
        }
        .background(Color.madarBackground)
        .navigationTitle("الإعدادات")
    }
}

private extension View {
    func settingsCard() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color.madarPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.madarAccent.opacity(0.12), lineWidth: 1)
            }
    }
}

