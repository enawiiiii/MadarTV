import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var settings: ServerSettings
    @Environment(\.dismiss) private var dismiss

    var isEditing = false
    var onConnected: (() -> Void)?

    @State private var address = ""
    @State private var message = ""
    @State private var isTesting = false
    @FocusState private var addressFocused: Bool

    var body: some View {
        ZStack {
            Color.madarBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    BrandMark(size: 86)
                        .padding(.top, isEditing ? 18 : 70)

                    VStack(spacing: 6) {
                        Text("مـدار")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Text("البث الرياضي على أجهزتك")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 11) {
                        Text("عنوان خادم مدار")
                            .font(.headline)

                        TextField("http://192.168.1.123:8099", text: $address)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .multilineTextAlignment(.leading)
                            .environment(\.layoutDirection, .leftToRight)
                            .focused($addressFocused)
                            .padding(.horizontal, 14)
                            .frame(height: 52)
                            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                            }

                        Text("يجب أن يكون الآيفون والكمبيوتر على شبكة Wi‑Fi نفسها أثناء التجربة المحلية.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if !message.isEmpty {
                            Text(message)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(message.hasPrefix("تم") ? Color.madarAccent : .orange)
                        }

                        Button(action: testAndSave) {
                            HStack {
                                if isTesting {
                                    ProgressView().tint(Color.madarBackground)
                                }
                                Text(isTesting ? "جارٍ اختبار الخادم..." : "اتصال وتشغيل")
                                    .fontWeight(.bold)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.madarBackground)
                        .background(Color.madarAccent, in: RoundedRectangle(cornerRadius: 14))
                        .disabled(isTesting)
                    }
                    .padding(20)
                    .background(Color.madarPanel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.madarAccent.opacity(0.14), lineWidth: 1)
                    }
                    .padding(.horizontal, 20)
                    .frame(maxWidth: 520)

                    if isEditing {
                        Button("إلغاء") { dismiss() }
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 4) {
                        Text("Developed by enawi")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.madarAccent)
                        Text("© 2026 enawi. All rights reserved.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(.bottom, 22)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            address = settings.serverURL.isEmpty ? ServerSettings.suggestedURL : settings.serverURL
        }
    }

    private func testAndSave() {
        guard let baseURL = ServerSettings.normalizedURL(from: address) else {
            message = "أدخل عنوانًا صحيحًا يبدأ بـ http:// أو https://"
            return
        }

        isTesting = true
        message = ""
        addressFocused = false

        Task {
            do {
                var request = URLRequest(url: baseURL.appendingPathComponent("api/sources"))
                request.timeoutInterval = 10
                request.cachePolicy = .reloadIgnoringLocalCacheData
                let (_, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    throw URLError(.badServerResponse)
                }
                guard settings.save(address) else { throw URLError(.badURL) }
                message = "تم الاتصال بنجاح"
                isTesting = false
                if let onConnected {
                    onConnected()
                }
            } catch {
                message = "تعذر الوصول إلى الخادم. تأكد أن مدار يعمل وأن العنوان صحيح."
                isTesting = false
            }
        }
    }
}
