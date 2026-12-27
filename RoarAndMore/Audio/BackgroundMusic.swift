import AVFoundation
import OSLog

/// Quiet looping music that makes room whenever an animal is heard.
final class BackgroundMusic {
    private static let volume: Float = 0.22
    private static let duckedVolume: Float = 0.05

    private let player: AVAudioPlayer?
    private var ducked = false
    private(set) var isOn = false

    init() {
        let url = Bundle.main.url(forResource: "quiet-meadow", withExtension: "m4a")
        player = url.flatMap { try? AVAudioPlayer(contentsOf: $0) }
        if player == nil { Logger(subsystem: "RoarAndMore", category: "audio").error("Can't load the background music") }
        player?.numberOfLoops = -1
        player?.volume = 0
        player?.prepareToPlay()
    }

    var isPlaying: Bool { player?.isPlaying ?? false }

    func turn(on: Bool) {
        isOn = on
        if on {
            player?.play()
            player?.setVolume(level, fadeDuration: 2.5)
        } else {
            player?.setVolume(0, fadeDuration: 0.6)
            Task {
                try? await Task.sleep(for: .seconds(0.7))
                if !isOn { player?.pause() }
            }
        }
    }

    func duck(_ down: Bool) {
        guard ducked != down else { return }
        ducked = down
        if isOn { player?.setVolume(level, fadeDuration: down ? 0.15 : 1.2) }
    }

    /// Stops at once when the app leaves the screen, without forgetting the choice.
    func suspend() { player?.pause() }
    func resume() { if isOn { player?.play() } }

    private var level: Float { ducked ? Self.duckedVolume : Self.volume }
}
