import Foundation

actor MadarAPI {
    enum APIError: LocalizedError {
        case invalidURL
        case server(String)
        case unavailable
        case playlistTimeout

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "عنوان الخادم غير صحيح"
            case .server(let message): return message
            case .unavailable: return "الخادم غير متاح"
            case .playlistTimeout: return "لم يجهز البث خلال الوقت المحدد"
            }
        }
    }

    private struct ServerError: Codable { let error: String }
    private let baseURL: URL
    private let decoder = JSONDecoder()

    init(baseURL: URL) {
        self.baseURL = baseURL
    }

    func sources() async throws -> [IPTVSource] {
        try await request(path: "api/sources")
    }

    func categories(sourceID: String) async throws -> [IPTVCategory] {
        try await request(path: "api/categories", query: ["source": sourceID])
    }

    func channels(sourceID: String, categoryID: String) async throws -> [IPTVChannel] {
        try await request(path: "api/channels", query: ["source": sourceID, "category": categoryID])
    }

    func startPlayback(sourceID: String, channelID: String, force: Bool) async throws -> TranscodeStartResponse {
        try await request(
            path: "api/transcode/start",
            query: ["source": sourceID, "id": channelID, "mode": "auto", "force": force ? "1" : "0"],
            method: "POST"
        )
    }

    func transcodeStatus() async throws -> TranscodeStatus {
        try await request(path: "api/transcode/status")
    }

    func stopPlayback() async {
        _ = try? await rawRequest(path: "api/transcode/stop", method: "POST")
    }

    func playlistReady() async -> Bool {
        guard let data = try? await rawRequest(
            path: "hls/live.m3u8",
            query: ["t": String(Int(Date().timeIntervalSince1970 * 1_000))]
        ), let text = String(data: data, encoding: .utf8) else { return false }
        return text.contains("#EXTINF") && text.contains(".ts")
    }

    func playlistURL() throws -> URL {
        try makeURL(path: "hls/live.m3u8", query: ["t": String(Int(Date().timeIntervalSince1970 * 1_000))])
    }

    private func request<T: Decodable>(
        path: String,
        query: [String: String] = [:],
        method: String = "GET"
    ) async throws -> T {
        let data = try await rawRequest(path: path, query: query, method: method)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.server("استجابة غير مفهومة من الخادم")
        }
    }

    private func rawRequest(
        path: String,
        query: [String: String] = [:],
        method: String = "GET"
    ) async throws -> Data {
        let url = try makeURL(path: path, query: query)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 15
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.compatibleData(for: request)
        } catch {
            throw APIError.unavailable
        }

        guard let http = response as? HTTPURLResponse else { throw APIError.unavailable }
        guard (200...299).contains(http.statusCode) else {
            let message = (try? decoder.decode(ServerError.self, from: data).error) ?? "خطأ من الخادم (\(http.statusCode))"
            throw APIError.server(message)
        }
        return data
    }

    private func makeURL(path: String, query: [String: String] = [:]) throws -> URL {
        let cleanPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = baseURL.appendingPathComponent(cleanPath)
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query.sorted(by: { $0.key < $1.key }).map {
                URLQueryItem(name: $0.key, value: $0.value)
            }
        }
        guard let finalURL = components.url else { throw APIError.invalidURL }
        return finalURL
    }
}

private extension URLSession {
    func compatibleData(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await withCheckedThrowingContinuation { continuation in
            let task = dataTask(with: request) { data, response, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let data, let response else {
                    continuation.resume(throwing: URLError(.badServerResponse))
                    return
                }
                continuation.resume(returning: (data, response))
            }
            task.resume()
        }
    }
}
