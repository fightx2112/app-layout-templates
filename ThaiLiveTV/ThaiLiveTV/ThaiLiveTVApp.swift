import SwiftUI

@main
struct ThaiLiveTVApp: App {
    @StateObject private var store = ChannelStore()

    var body: some Scene {
        WindowGroup {
            ChannelGridView()
                .environmentObject(store)
                .task { await store.refresh() }
        }
    }
}
