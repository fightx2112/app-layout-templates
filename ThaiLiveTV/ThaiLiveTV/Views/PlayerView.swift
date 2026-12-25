import AVKit
import SwiftUI

/// Full-screen system player. The remote's skip buttons change channel.
struct PlayerView: UIViewControllerRepresentable {
    let channels: [Channel]
    let start: Channel

    func makeCoordinator() -> Coordinator {
        Coordinator(channels: channels, start: start)
    }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = context.coordinator.player
        controller.delegate = context.coordinator
        controller.skippingBehavior = .skipItem
        context.coordinator.controller = controller
        context.coordinator.play()
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {}

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: Coordinator) {
        coordinator.stop()
    }

    @MainActor
    final class Coordinator: NSObject, AVPlayerViewControllerDelegate {
        let player = AVPlayer()
        weak var controller: AVPlayerViewController?
        private let channels: [Channel]
        private var index: Int
        private var statusObservation: NSKeyValueObservation?
        private let errorLabel = UILabel()

        init(channels: [Channel], start: Channel) {
            self.channels = channels
            index = channels.firstIndex(of: start) ?? 0
        }

        func play() {
            guard channels.indices.contains(index) else { return }
            let channel = channels[index]
            let item = AVPlayerItem(url: channel.url)
            let title = AVMutableMetadataItem()
            title.identifier = .commonIdentifierTitle
            title.value = channel.name as NSString
            title.extendedLanguageTag = "und"
            item.externalMetadata = [title]

            showError(nil)
            statusObservation = item.observe(\.status) { [weak self] item, _ in
                guard item.status == .failed else { return }
                Task { @MainActor in
                    self?.showError("เล่นช่อง \(channel.name) ไม่ได้\nกดข้ามเพื่อเปลี่ยนช่อง")
                }
            }
            player.replaceCurrentItem(with: item)
            player.play()
        }

        func stop() {
            statusObservation = nil
            player.replaceCurrentItem(with: nil)
        }

        func skipToNextItem(for playerViewController: AVPlayerViewController) {
            step(1)
        }

        func skipToPreviousItem(for playerViewController: AVPlayerViewController) {
            step(-1)
        }

        private func step(_ offset: Int) {
            guard !channels.isEmpty else { return }
            index = (index + offset + channels.count) % channels.count
            play()
        }

        private func showError(_ message: String?) {
            errorLabel.text = message
            guard message != nil, errorLabel.superview == nil,
                  let overlay = controller?.contentOverlayView else { return }
            errorLabel.numberOfLines = 0
            errorLabel.textAlignment = .center
            errorLabel.textColor = .white
            errorLabel.font = .preferredFont(forTextStyle: .title2)
            errorLabel.translatesAutoresizingMaskIntoConstraints = false
            overlay.addSubview(errorLabel)
            NSLayoutConstraint.activate([
                errorLabel.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
                errorLabel.centerYAnchor.constraint(equalTo: overlay.centerYAnchor)
            ])
        }
    }
}
