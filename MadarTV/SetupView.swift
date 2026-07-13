import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var settings: ServerSettings
    @Environment(\.presentationMode) private var presentationMode

    var isEditing = false
    var onConnected: (() -> Void)?

    @State private var address = ""
    @State private var message = ""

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
                            .foregroundColor(.gray)
                    }

                    VStack(alignment: .leading, spacing: 11) {
                        Text("عنوان خادم مدار")
                            .font(.headline)

                        TextField("http://192.168.1.123:8099", text: $address)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .keyboardType(.URL)
                            .multilineTextAlignment(.leading)
                            .environment(\.layoutDirection, .leftToRight)
                            .padding(.horizontal, 14)
                            .frame(height: 52)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                            )

                        Text("يجب أن يكون الآيفون والكمبيوتر على شبكة Wi‑Fi نفسها أثناء التجربة المحلية.")
                            .font(.caption)
                            .foregroundColor(.gray)

                        if !message.isEmpty {
                            Text(message)
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(message.hasPrefix("تم") ? Color.madarAccent : .orange)
                        }

                        Button(action: saveAndOpen) {
                            HStack(spacing: 9) {
                                Image(systemName: "arrow.left.circle.fill")
                                Text(isEditing ? "حفظ عنوان الخادم" : "دخول إلى مدار")
                                    .fontWeight(.bold)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PlainButtonStyle())
                        .foregroundColor(Color.madarBackground)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.madarAccent))
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.madarPanel))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.madarAccent.opacity(0.14), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)
                    .frame(maxWidth: 520)

                    if isEditing {
                        Button("إلغاء") { presentationMode.wrappedValue.dismiss() }
                            .foregroundColor(.gray)
                    }

                    VStack(spacing: 4) {
                        Text("Developed by enawi")
                            .font(.caption.weight(.bold))
                            .foregroundColor(Color.madarAccent)
                        Text("© 2026 enawi. All rights reserved.")
                            .font(.caption2)
                            .foregroundColor(.gray)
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

    private func saveAndOpen() {
        guard settings.save(address) else {
            message = "أدخل عنوانًا صحيحًا يبدأ بـ http:// أو https://"
            return
        }
        message = "تم حفظ العنوان"
        onConnected?()
    }
}
