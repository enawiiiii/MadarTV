import SwiftUI

struct BrowseView: View {
    @EnvironmentObject private var catalog: CatalogStore

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                BrandHeader(compact: true)
                    .padding(.horizontal, 16)

                sourceStrip
                categoryStrip
            }
            .padding(.top, 10)
            .padding(.bottom, 10)
            .background(Color.madarPanel)

            content
        }
        .background(Color.madarBackground)
        .navigationBarHidden(true)
        .searchable(text: $catalog.searchText, prompt: "ابحث داخل القنوات")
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
                        .foregroundStyle(catalog.selectedSource?.id == source.id ? Color.madarBackground : .white)
                        .background(
                            catalog.selectedSource?.id == source.id ? Color.madarAccent : Color.madarPanelRaised,
                            in: RoundedRectangle(cornerRadius: 13)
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
                            .foregroundStyle(catalog.selectedCategory?.id == category.id ? Color.madarBackground : .secondary)
                            .background(
                                catalog.selectedCategory?.id == category.id ? Color.madarLime : Color.white.opacity(0.06),
                                in: Capsule()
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
                ProgressView().tint(Color.madarAccent).scaleEffect(1.2)
                Text("جارٍ تحميل القنوات...").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !catalog.errorMessage.isEmpty && catalog.channels.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 42))
                    .foregroundStyle(Color.madarAccent)
                Text("تعذر التحميل").font(.title3.weight(.bold))
                Text(catalog.errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                if let source = catalog.selectedSource {
                    Button("إعادة المحاولة") { Task { await catalog.selectSource(source) } }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.madarAccent)
                        .foregroundStyle(Color.madarBackground)
                }
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                Section {
                    ForEach(catalog.filteredChannels) { channel in
                        ChannelRow(
                            channel: channel,
                            isFavorite: catalog.isFavorite(channel),
                            onPlay: { catalog.play(channel) },
                            onFavorite: { catalog.toggleFavorite(channel) }
                        )
                        .listRowBackground(Color.madarBackground)
                    }
                } header: {
                    HStack {
                        Text(catalog.selectedCategory?.categoryName ?? "القنوات")
                        Spacer()
                        Text("\(catalog.filteredChannels.count) قناة")
                    }
                    .textCase(nil)
                } footer: {
                    RightsFooter()
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .refreshable {
                if let category = catalog.selectedCategory { await catalog.selectCategory(category) }
            }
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
                    .foregroundStyle(isFavorite ? Color.madarLime : .secondary)
                    .frame(width: 32, height: 44)
            }
            .buttonStyle(.plain)

            Button(action: onPlay) {
                HStack(spacing: 12) {
                    ChannelLogo(urlString: channel.icon, name: channel.name)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(channel.name)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Text(channel.streamExtension.uppercased())
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.madarAccent)
                    }
                    Spacer()
                    Image(systemName: "play.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.madarAccent)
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
            if let url = URL(string: urlString), !urlString.isEmpty {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit().padding(5)
                } placeholder: {
                    Image(systemName: "tv").foregroundStyle(.secondary)
                }
            } else {
                Image(systemName: "tv.fill").foregroundStyle(Color.madarAccent)
            }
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
                .foregroundStyle(Color.madarAccent)
            Text("© 2026 enawi. All rights reserved.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}
