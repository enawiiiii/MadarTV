import Foundation

@MainActor
final class ServerSettings: ObservableObject {
    private static let storageKey = "madar.serverURL"
    static let suggestedURL = "http://192.168.1.123:8099"

    @Published private(set) var serverURL: String

    init() {
        serverURL = UserDefaults.standard.string(forKey: Self.storageKey) ?? ""
    }

    var configuredURL: URL? {
        Self.normalizedURL(from: serverURL)
    }

    var isConfigured: Bool {
        configuredURL != nil
    }

    @discardableResult
    func save(_ rawValue: String) -> Bool {
        guard let url = Self.normalizedURL(from: rawValue) else { return false }
        let normalized = url.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        serverURL = normalized
        UserDefaults.standard.set(normalized, forKey: Self.storageKey)
        return true
    }

    func clear() {
        serverURL = ""
        UserDefaults.standard.removeObject(forKey: Self.storageKey)
    }

    static func normalizedURL(from rawValue: String) -> URL? {
        var value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if !value.lowercased().hasPrefix("http://") && !value.lowercased().hasPrefix("https://") {
            value = "http://\(value)"
        }
        guard var components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              components.host != nil else { return nil }
        components.path = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        components.query = nil
        components.fragment = nil
        return components.url
    }
}

