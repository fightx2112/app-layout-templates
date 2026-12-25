import Foundation

@MainActor
final class ChannelStore: ObservableObject {
    @Published private(set) var channels: [Channel] = []
    @Published private(set) var favorites: Set<String>
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var playlistURL: String

    private let defaults = UserDefaults.standard
    private let cacheFile = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("playlist.m3u")

    init() {
        favorites = Set(defaults.stringArray(forKey: "favorites") ?? [])
        playlistURL = defaults.string(forKey: "playlistURL") ?? ""
        let cached = playlistURL.isEmpty ? nil : try? String(contentsOf: cacheFile, encoding: .utf8)
        channels = M3UParser.parse(cached ?? Self.bundledPlaylist)
    }

    /// Favourites first, then groups in the order the playlist lists them.
    var sections: [(title: String, channels: [Channel])] {
        var order: [String] = []
        var grouped: [String: [Channel]] = [:]
        for channel in channels {
            if grouped[channel.group] == nil { order.append(channel.group) }
            grouped[channel.group, default: []].append(channel)
        }
        var result = order.map { (title: $0, channels: grouped[$0] ?? []) }
        let starred = channels.filter { favorites.contains($0.id) }
        if !starred.isEmpty { result.insert((title: "★ รายการโปรด", channels: starred), at: 0) }
        return result
    }

    func toggleFavorite(_ channel: Channel) {
        if favorites.remove(channel.id) == nil { favorites.insert(channel.id) }
        defaults.set(Array(favorites), forKey: "favorites")
    }

    func refresh() async {
        guard !playlistURL.isEmpty else { return }
        await load(playlistURL)
    }

    /// Saves the address only after it has produced at least one channel.
    func load(_ address: String) async {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            playlistURL = ""
            defaults.removeObject(forKey: "playlistURL")
            try? FileManager.default.removeItem(at: cacheFile)
            channels = M3UParser.parse(Self.bundledPlaylist)
            errorMessage = nil
            return
        }
        guard let url = URL(string: trimmed), url.scheme?.hasPrefix("http") == true else {
            errorMessage = "ที่อยู่ไม่ถูกต้อง (ต้องขึ้นต้นด้วย http:// หรือ https://)"
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                errorMessage = "โหลดเพลย์ลิสต์ไม่สำเร็จ (HTTP \(http.statusCode))"
                return
            }
            let text = String(decoding: data, as: UTF8.self)
            let parsed = M3UParser.parse(text)
            guard !parsed.isEmpty else {
                errorMessage = "ไม่พบช่องในเพลย์ลิสต์นี้"
                return
            }
            channels = parsed
            playlistURL = trimmed
            defaults.set(trimmed, forKey: "playlistURL")
            try? text.write(to: cacheFile, atomically: true, encoding: .utf8)
            errorMessage = nil
        } catch {
            errorMessage = "โหลดเพลย์ลิสต์ไม่สำเร็จ: \(error.localizedDescription)"
        }
    }

    private static var bundledPlaylist: String {
        guard let url = Bundle.main.url(forResource: "channels", withExtension: "m3u") else { return "" }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }
}
