import SwiftUI
import AVKit
import Combine

struct TutorialView: View {
    // Placeholder until a FoodGuard tutorial is recorded.
    @State private var player = AVPlayer(url: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8")!)
    @State private var failed = false
    var body: some View {
        VStack(spacing: 16) {
            VideoPlayer(player: player)
                .frame(minHeight: 220, maxHeight: 320)
            Text("Przykładowy film — materiał instruktażowy FoodGuard pojawi się tutaj w przyszłości.")
                .font(.caption).foregroundColor(.secondary)
            if failed {
                Text("Nie udało się odtworzyć filmu. Sprawdź połączenie z internetem.")
                Button("Spróbuj ponownie") {
                    failed = false
                    player.replaceCurrentItem(with: AVPlayerItem(url: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8")!))
                    player.play()
                }
            }
            Spacer()
        }
        .padding().navigationTitle("Jak używać?")
        .onAppear { player.play() }
        .onDisappear { player.pause() }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime)) { event in
            if let item = event.object as? AVPlayerItem, item === player.currentItem { failed = true }
        }
    }
}
