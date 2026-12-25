import Foundation

struct Channel: Identifiable, Hashable {
    let name: String
    let url: URL
    let logo: URL?
    let group: String

    var id: String { "\(name)|\(url.absoluteString)" }
}

enum M3UParser {
    static let defaultGroup = "ทั่วไป"

    static func parse(_ text: String) -> [Channel] {
        var channels: [Channel] = []
        var seen = Set<String>()
        var info: (name: String, logo: URL?, group: String?)?
        var extGroup: String?

        // isNewline also matches "\r\n", which Swift treats as one Character.
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\u{FEFF}")))
            if line.hasPrefix("#EXTINF:") {
                info = (title(of: line),
                        attribute("tvg-logo", in: line).flatMap(webURL),
                        attribute("group-title", in: line))
                extGroup = nil
            } else if line.hasPrefix("#EXTGRP:") {
                extGroup = String(line.dropFirst("#EXTGRP:".count)).trimmingCharacters(in: .whitespaces)
            } else if !line.isEmpty, !line.hasPrefix("#") {
                if let entry = info, let url = webURL(line) {
                    let group = [entry.group, extGroup].compactMap { $0 }.first { !$0.isEmpty } ?? defaultGroup
                    let name = entry.name.isEmpty ? (url.host ?? line) : entry.name
                    let channel = Channel(name: name, url: url, logo: entry.logo, group: group)
                    if seen.insert(channel.id).inserted { channels.append(channel) }
                }
                info = nil
                extGroup = nil
            }
        }
        return channels
    }

    private static func webURL(_ string: String) -> URL? {
        guard let url = URL(string: string),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else { return nil }
        return url
    }

    /// The display name follows the first comma that is not inside a quoted attribute.
    private static func title(of line: String) -> String {
        var quoted = false
        for index in line.indices {
            if line[index] == "\"" { quoted.toggle() }
            if line[index] == ",", !quoted {
                return String(line[line.index(after: index)...]).trimmingCharacters(in: .whitespaces)
            }
        }
        return ""
    }

    private static func attribute(_ key: String, in line: String) -> String? {
        guard let start = line.range(of: "\(key)=\""),
              let end = line[start.upperBound...].firstIndex(of: "\"") else { return nil }
        return String(line[start.upperBound..<end])
    }
}
