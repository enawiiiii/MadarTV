import Foundation

@MainActor
final class CatalogStore: ObservableObject {
    @Published private(set) var sources: [IPTVSource] = []
    @Published private(set) var categories: [IPTVCategory] = []
    @Published private(set) var channels: [IPTVChannel] = []
    @Published private(set) var selectedSource: IPTVSource?
    @Published private(set) var selectedCategory: IPTVCategory?
    @Published private(set) var favorites: [FavoriteChannel] = []
    @Published var searchText = ""
    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var playRequest: PlayRequest?

    private static let favoritesKey = "madar.nativeFavorites"
    private static let lastSourceKey = "madar.nativeLastSource"
    private var api: MadarAPI?
    private var generation = UUID()

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.favoritesKey),
           let saved = try? JSONDecoder().decode([FavoriteChannel].self, from: data) {
            favorites = saved
        }
    }

    var filteredChannels: [IPTVChannel] {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return channels }
        return channels.filter { $0.name.localizedCaseInsensitiveContains(term) }
    }

    func bootstrap(baseURL: URL, force: Bool = false) async {
        if !force, !sources.isEmpty { return }
        generation = UUID()
        let token = generation
        isLoading = true
        errorMessage = ""
        let client = MadarAPI(baseURL: baseURL)
        api = client
        do {
            let loadedSources = try await client.sources()
            guard token == generation else { return }
            sources = loadedSources
            let savedID = UserDefaults.standard.string(forKey: Self.lastSourceKey)
            let initial = loadedSources.first(where: { $0.id == savedID })
                ?? loadedSources.first(where: { $0.core })
                ?? loadedSources.first
            if let initial { await selectSource(initial) }
        } catch {
            guard token == generation else { return }
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }

    func reload(baseURL: URL) async {
        sources = []
        categories = []
        channels = []
        selectedSource = nil
        selectedCategory = nil
        await bootstrap(baseURL: baseURL, force: true)
    }

    func selectSource(_ source: IPTVSource) async {
        guard let api else { return }
        generation = UUID()
        let token = generation
        selectedSource = source
        selectedCategory = nil
        categories = []
        channels = []
        searchText = ""
        isLoading = true
        errorMessage = ""
        UserDefaults.standard.set(source.id, forKey: Self.lastSourceKey)
        do {
            let loaded = try await api.categories(sourceID: source.id)
            guard token == generation else { return }
            categories = loaded
            let savedCategory = UserDefaults.standard.string(forKey: categoryStorageKey(source.id))
            let preferred = loaded.first(where: { $0.id == savedCategory })
                ?? loaded.first(where: { $0.id == source.preferredCategory })
                ?? loaded.first(where: { $0.categoryName.range(of: "ARAB|عرب|BEIN|SSC|رياض", options: .regularExpression) != nil })
                ?? loaded.first
            if let preferred { await selectCategory(preferred) }
            else {
                isLoading = false
                errorMessage = "لا توجد فئات في هذا المصدر"
            }
        } catch {
            guard token == generation else { return }
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }

    func selectCategory(_ category: IPTVCategory) async {
        guard let api, let source = selectedSource else { return }
        generation = UUID()
        let token = generation
        selectedCategory = category
        channels = []
        searchText = ""
        isLoading = true
        errorMessage = ""
        UserDefaults.standard.set(category.id, forKey: categoryStorageKey(source.id))
        do {
            let loaded = try await api.channels(sourceID: source.id, categoryID: category.id)
            guard token == generation else { return }
            channels = loaded
            isLoading = false
        } catch {
            guard token == generation else { return }
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }

    func play(_ channel: IPTVChannel) {
        guard let source = selectedSource, let category = selectedCategory else { return }
        playRequest = PlayRequest(source: source, category: category, channel: channel, playlist: channels)
    }

    func playFavorite(_ favorite: FavoriteChannel) {
        playRequest = PlayRequest(
            source: favorite.source,
            category: favorite.category,
            channel: favorite.channel,
            playlist: [favorite.channel]
        )
    }

    func isFavorite(_ channel: IPTVChannel) -> Bool {
        guard let source = selectedSource, let category = selectedCategory else { return false }
        let key = "\(source.id):\(category.id):\(channel.id)"
        return favorites.contains(where: { $0.id == key })
    }

    func toggleFavorite(_ channel: IPTVChannel) {
        guard let source = selectedSource, let category = selectedCategory else { return }
        let favorite = FavoriteChannel(source: source, category: category, channel: channel)
        if let index = favorites.firstIndex(where: { $0.id == favorite.id }) {
            favorites.remove(at: index)
        } else {
            favorites.append(favorite)
            favorites.sort { $0.channel.name.localizedCompare($1.channel.name) == .orderedAscending }
        }
        persistFavorites()
    }

    func removeFavorite(_ favorite: FavoriteChannel) {
        favorites.removeAll { $0.id == favorite.id }
        persistFavorites()
    }

    func dismissPlayer() {
        playRequest = nil
    }

    private func categoryStorageKey(_ sourceID: String) -> String {
        "madar.nativeCategory.\(sourceID)"
    }

    private func persistFavorites() {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: Self.favoritesKey)
        }
    }
}
