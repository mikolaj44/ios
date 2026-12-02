import AVFoundation

@MainActor
final class ProductSoundPlayer {
    static let shared = ProductSoundPlayer()

    private var player: AVAudioPlayer?

    private init() {}

    func play(for status: ProductStatus) {
        let sound: String
        switch status {
        case .consumed:
            sound = "consume"
        case .discarded:
            sound = "discard"
        case .active:
            return
        }

        guard let url = Bundle.main.url(forResource: sound, withExtension: "wav") else {
            print("Missing product sound: \(sound).wav")
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: url)
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            player?.stop()
            player = nextPlayer
            if !nextPlayer.play() {
                print("Could not play product sound: \(sound).wav")
            }
        } catch {
            print("Could not play product sound \(sound).wav: \(error.localizedDescription)")
        }
    }
}
