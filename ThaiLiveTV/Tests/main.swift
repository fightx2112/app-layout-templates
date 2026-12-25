import Foundation

let sample = "\u{FEFF}#EXTM3U\r\n#EXTINF:-1 tvg-logo=\"https://example.com/a.png\" group-title=\"ข่าว\",ช่องหนึ่ง\r\nhttps://example.com/1.m3u8\r\n"
    + "#EXTINF:-1 group-title=\"A, B\",Two, HD\n#EXTVLCOPT:http-user-agent=x\nhttp://example.com/2.m3u8\n"
    + "#EXTINF:-1,Three\n#EXTGRP:กีฬา\nhttps://example.com/3.m3u8\n"
    + "#EXTINF:-1,Bad\nfile:///etc/passwd\nhttps://example.com/orphan.m3u8\n"
    + "#EXTINF:-1,Three\nhttps://example.com/3.m3u8\n"

let channels = M3UParser.parse(sample)
precondition(channels.map(\.name) == ["ช่องหนึ่ง", "Two, HD", "Three"], "names: \(channels.map(\.name))")
precondition(channels.map(\.group) == ["ข่าว", "A, B", "กีฬา"], "groups: \(channels.map(\.group))")
precondition(channels[0].logo?.absoluteString == "https://example.com/a.png")
precondition(M3UParser.parse("<html>not a playlist</html>").isEmpty)
print("M3UParser: all checks passed")
