import Foundation

struct IPTVSource: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let expires: String
    let note: String
    let preferredCategory: String
    let forceCompat: Bool
    let core: Bool
    let role: String

    enum CodingKeys: String, CodingKey {
        case id, name, expires, note, core, role
        case preferredCategory = "preferred_category"
        case forceCompat = "force_compat"
    }

    var expiryDate: Date? {
        ISO8601DateFormatter().date(from: expires)
    }
}

struct IPTVCategory: Codable, Identifiable, Hashable {
    let categoryID: String
    let categoryName: String
    let parentID: Int

    var id: String { categoryID }

    enum CodingKeys: String, CodingKey {
        case categoryID = "category_id"
        case categoryName = "category_name"
        case parentID = "parent_id"
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        categoryID = try values.flexibleString(forKey: .categoryID)
        categoryName = try values.decodeIfPresent(String.self, forKey: .categoryName) ?? "بدون اسم"
        parentID = (try? values.decode(Int.self, forKey: .parentID)) ?? 0
    }
}

struct IPTVChannel: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let epgID: String
    let streamExtension: String

    enum CodingKeys: String, CodingKey {
        case id, name, icon
        case epgID = "epg_id"
        case streamExtension = "extension"
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.flexibleString(forKey: .id)
        name = try values.decodeIfPresent(String.self, forKey: .name) ?? "قناة"
        icon = try values.decodeIfPresent(String.self, forKey: .icon) ?? ""
        epgID = try values.decodeIfPresent(String.self, forKey: .epgID) ?? ""
        streamExtension = try values.decodeIfPresent(String.self, forKey: .streamExtension) ?? "ts"
    }
}

struct TranscodeStartResponse: Codable {
    let status: String
    let playlist: String?
    let mode: String?
}

struct TranscodeStatus: Codable {
    let status: String
    let code: Int?
    let current: String?
    let playlistAge: Double?
    let targetDuration: Double?

    enum CodingKeys: String, CodingKey {
        case status, code, current
        case playlistAge = "playlist_age"
        case targetDuration = "target_duration"
    }
}

struct PlayRequest: Identifiable, Hashable {
    let source: IPTVSource
    let category: IPTVCategory
    let channel: IPTVChannel
    let playlist: [IPTVChannel]

    var id: String { "\(source.id):\(channel.id)" }
}

struct FavoriteChannel: Codable, Identifiable, Hashable {
    let source: IPTVSource
    let category: IPTVCategory
    let channel: IPTVChannel

    var id: String { "\(source.id):\(category.id):\(channel.id)" }

    init(source: IPTVSource, category: IPTVCategory, channel: IPTVChannel) {
        self.source = source
        self.category = category
        self.channel = channel
    }
}

private extension KeyedDecodingContainer {
    func flexibleString(forKey key: Key) throws -> String {
        if let value = try? decode(String.self, forKey: key) { return value }
        if let value = try? decode(Int.self, forKey: key) { return String(value) }
        if let value = try? decode(Double.self, forKey: key) { return String(Int(value)) }
        throw DecodingError.typeMismatch(
            String.self,
            DecodingError.Context(codingPath: codingPath + [key], debugDescription: "Expected string or number")
        )
    }
}

