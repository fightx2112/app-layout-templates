import SwiftUI

struct ChannelGridView: View {
    @EnvironmentObject private var store: ChannelStore
    @State private var playing: Channel?
    @State private var showingSettings = false

    private let columns = [GridItem(.adaptive(minimum: 340), spacing: 40)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 50) {
                HStack {
                    Text("ทีวีไทยสด").font(.largeTitle.bold())
                    Spacer()
                    if store.isLoading { ProgressView() }
                    Button("ตั้งค่า") { showingSettings = true }
                }
                .focusSection()

                if let message = store.errorMessage {
                    Text(message).foregroundStyle(.red)
                }

                ForEach(store.sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 24) {
                        Text(section.title).font(.title3.bold())
                        LazyVGrid(columns: columns, spacing: 40) {
                            ForEach(section.channels) { channel in
                                card(for: channel)
                            }
                        }
                    }
                    .focusSection()
                }
            }
            .padding(60)
        }
        .fullScreenCover(item: $playing) { channel in
            PlayerView(channels: store.channels, start: channel)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }

    private func card(for channel: Channel) -> some View {
        Button {
            playing = channel
        } label: {
            VStack(spacing: 12) {
                AsyncImage(url: channel.logo) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Image(systemName: "tv").font(.system(size: 60))
                }
                .frame(height: 110)
                Text(channel.name).lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .buttonStyle(.card)
        .contextMenu {
            Button(store.favorites.contains(channel.id) ? "นำออกจากรายการโปรด" : "เพิ่มในรายการโปรด") {
                store.toggleFavorite(channel)
            }
        }
    }
}
