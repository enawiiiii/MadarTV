import SwiftUI
import UIKit

struct BrowseView: View {
    @EnvironmentObject private var catalog: CatalogStore

    init() {
        UITableView.appearance().backgroundColor = .clear
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                BrandHeader(compact: true)
                    .padding(.horizontal, 16)

                sourceStrip
                categoryStrip
                searchField
            }
            .padding(.top, 10)
            .padding(.bottom, 10)
            .background(Color.madarPanel)

            content
        }
        .background(Color.madarBackground)
        .navigationBarHidden(true)
    }

    private var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
            TextField("ابحث داخل القنوات", text: $catalog.searchText)
                .disableAutocorrection(true)
            if !catalog.searchText.isEmpty {
                Button(action: { catalog.searchText = "" }) {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.gray)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
        .padding(.horizontal, 14)
    }

    private var sourceStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(catalog.sources) { source in
                    Button {
                        Task { await catalog.selectSource(source) }
                    } label: {
                        VStack(spacing: 2) {
                            Text(source.name)
                                .font(.subheadline.weight(.bold))
                                .lineLimit(1)
                            if source.core, !source.role.isEmpty {
                                Text(source.role)
                                    .font(.system(size: 9, weight: .semibold))
                                    .opacity(0.76)
                            }
                        }
                        .padding(.horizontal, 13)
                        .frame(height: 45)
                        .foregroundColor(catalog.selectedSource?.id == source.id ? Color.madarBackground : .white)
                        .background(
                            RoundedRectangle(cornerRadius: 13)
                                .fill(catalog.selectedSource?.id == source.id ? Color.madarAccent : Color.madarPanelRaised)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
        }
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(catalog.categories) { category in
                    Button {
                        Task { await catalog.selectCategory(category) }
                    } label: {
                        Text(category.categoryName)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .frame(height: 34)
                            .foregroundColor(catalog.selectedCategory?.id == category.id ? Color.madarBackground : .gray)
                            .background(
                                Capsule().fill(
                                    catalog.selectedCategory?.id == category.id ? Color.madarLime : Color.white.opacity(0.06)
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
        }
    }

    @ViewBuilder
    private var content: some View {
        if catalog.isLoading && catalog.channels.isEmpty {
            VStack(spacing: 14) {
                ProgressView().accentColor(Color.madarAccent).scaleEffect(1.2)
                Text("جارٍ تحميل القنوات...").foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !catalog.errorMessage.isEmpty && catalog.channels.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 42))
                    .foregroundColor(Color.madarAccent)
                Text("تعذر التحميل").font(.title3.weight(.bold))
                Text(catalog.errorMessage)
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                if let source = catalog.selectedSource {
                    Button("إعادة المحاولة") { Task { await catalog.selectSource(source) } }
                        .font(.headline)
                        .foregroundColor(Color.madarBackground)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.madarAccent))
                }
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                Section(
                    header:
                        HStack {
                            Text(catalog.selectedCategory?.categoryName ?? "القنوات")
                            Spacer()
                            Text("\(catalog.filteredChannels.count) قناة")
                        }
                        .textCase(nil),
                    footer: RightsFooter()
                ) {
                    ForEach(catalog.filteredChannels) { channel in
                        ChannelRow(
                            channel: channel,
                            isFavorite: catalog.isFavorite(channel),
                            onPlay: { catalog.play(channel) },
                            onFavorite: { catalog.toggleFavorite(channel) }
                        )
                        .listRowBackground(Color.madarBackground)
                    }
                }
            }
            .listStyle(PlainListStyle())
        }
    }
}

struct ChannelRow: View {
    let channel: IPTVChannel
    let isFavorite: Bool
    let onPlay: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundColor(isFavorite ? Color.madarLime : .gray)
                    .frame(width: 32, height: 44)
            }
            .buttonStyle(.plain)

            Button(action: onPlay) {
                HStack(spacing: 12) {
                    ChannelLogo(urlString: channel.icon, name: channel.name)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(channel.name)
                            .font(.body.weight(.semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                        Text(channel.streamExtension.uppercased())
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(Color.madarAccent)
                    }
                    Spacer()
                    Image(systemName: "play.circle.fill")
                        .font(.title2)
                        .foregroundColor(Color.madarAccent)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 5)
    }
}

private struct ChannelLogo: View {
    let urlString: String
    let name: String

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12).fill(Color.madarPanelRaised)
            LegacyRemoteImage(urlString: urlString)
        }
        .frame(width: 50, height: 50)
        .accessibilityLabel(name)
    }
}

struct RightsFooter: View {
    var body: some View {
        VStack(spacing: 3) {
            Text("Developed by enawi")
                .font(.caption.weight(.bold))
                .foregroundColor(Color.madarAccent)
            Text("© 2026 enawi. All rights reserved.")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}

private final class LegacyImageLoader: ObservableObject {
    @Published var image: UIImage?
    private var task: URLSessionDataTask?

    func load(_ value: String) {
        task?.cancel()
        guard let url = URL(string: value), !value.isEmpty else { return }
        task = URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, let result = UIImage(data: data) else { return }
            DispatchQueue.main.async { self?.image = result }
        }
        task?.resume()
    }

    deinit { task?.cancel() }
}

private struct LegacyRemoteImage: View {
    let urlString: String
    @StateObject private var loader = LegacyImageLoader()

    var body: some View {
        Group {
            if let image = loader.image {
                Image(uiImage: image).resizable().scaledToFit().padding(5)
            } else {
                Image(systemName: "tv.fill").foregroundColor(Color.madarAccent)
            }
        }
        .onAppear { loader.load(urlString) }
    }
}
