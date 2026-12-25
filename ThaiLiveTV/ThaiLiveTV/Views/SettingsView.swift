import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ChannelStore
    @Environment(\.dismiss) private var dismiss
    @State private var address = ""

    var body: some View {
        VStack(spacing: 40) {
            Text("เพลย์ลิสต์ M3U").font(.title2.bold())
            Text("ใส่ที่อยู่เพลย์ลิสต์ของคุณ หรือเว้นว่างเพื่อใช้รายการที่มากับแอป")
                .foregroundStyle(.secondary)
            TextField("https://…", text: $address)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            if let message = store.errorMessage {
                Text(message).foregroundStyle(.red)
            }
            Button("บันทึกและโหลด") {
                Task {
                    await store.load(address)
                    if store.errorMessage == nil { dismiss() }
                }
            }
            .disabled(store.isLoading)
        }
        .padding(80)
        .onAppear {
            address = store.playlistURL
            store.errorMessage = nil
        }
    }
}
