# ทีวีไทยสด (Thai Live TV) for Apple TV

A tvOS app that plays live HLS channels from an M3U playlist.

- Channel grid grouped by `group-title`, with logos
- Long-press a channel to add it to favourites
- The remote's skip buttons change channel during playback
- Load your own playlist by URL under ตั้งค่า (Settings)

No Thai channel streams are included. Add ones you are licensed to watch to
`ThaiLiveTV/Resources/channels.m3u`, or load a playlist URL in the app.
Only HLS (`.m3u8`) and other formats AVPlayer supports will play; DRM-protected
broadcaster apps cannot be replaced by this.

## Run

1. Open `ThaiLiveTV.xcodeproj` in Xcode 16 or later (tvOS 17+).
2. Under Signing & Capabilities, pick your team and change the bundle identifier.
3. Choose an Apple TV simulator or a paired Apple TV and press Run.

To sell the app, see [SELLING.md](SELLING.md). Before TestFlight or the App Store, add a tvOS App Icon & Top Shelf asset and
review the `NSAllowsArbitraryLoads` setting in `Info.plist`.

## Test the playlist parser

    swiftc ThaiLiveTV/Core/M3UParser.swift Tests/main.swift -o /tmp/m3utest && /tmp/m3utest
