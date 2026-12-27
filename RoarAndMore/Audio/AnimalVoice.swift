import AVFoundation
import OSLog

/// Plays an animal's recording or says its name, one at a time.
final class AnimalVoice: NSObject {
    enum Activity: Equatable {
        case sound(String)
        case name(String)
    }

    private let log = Logger(subsystem: "RoarAndMore", category: "audio")
    private let speech = AVSpeechSynthesizer()
    private var players: [String: AVAudioPlayer] = [:]
    private var current: AVAudioPlayer?
    private var utterance: AVSpeechUtterance?

    private(set) var activity: Activity? {
        didSet { if activity != oldValue { onChange?(activity) } }
    }
    /// Called when something starts, and with nil when it ends.
    var onChange: ((Activity?) -> Void)?

    override init() {
        super.init()
        speech.delegate = self
    }

    nonisolated static func hasSound(_ animal: Animal) -> Bool {
        Bundle.main.url(forResource: animal.id, withExtension: "m4a") != nil
    }

    /// Gets a habitat's recordings ready so they start the moment they're pressed.
    func prepare(_ animals: [Animal]) {
        let wanted = Set(animals.map(\.id))
        players = players.filter { wanted.contains($0.key) }
        for animal in animals where players[animal.id] == nil {
            guard let url = Bundle.main.url(forResource: animal.id, withExtension: "m4a") else { continue }
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.delegate = self
                player.prepareToPlay()
                players[animal.id] = player
            } catch {
                log.error("Can't load the sound for \(animal.id): \(error)")
            }
        }
    }

    /// Animals without a recording always say their name.
    func press(_ animal: Animal, mode: PressMode) {
        if mode == .sound, let player = players[animal.id] {
            silence()
            player.currentTime = 0
            if player.play() {
                current = player
                activity = .sound(animal.id)
                return
            }
            log.error("The sound for \(animal.id) didn't start")
        }
        say(animal.name, id: animal.id)
    }

    func say(_ words: String, id: String) {
        silence()
        let line = AVSpeechUtterance(string: words)
        line.voice = Self.voice
        line.rate = 0.4
        line.pitchMultiplier = 1.08
        line.volume = 0.9
        utterance = line
        activity = .name(id)
        speech.speak(line)
    }

    func stop() {
        silence()
        activity = nil
    }

    private func silence() {
        current?.stop()
        current = nil
        utterance = nil
        if speech.isSpeaking { speech.stopSpeaking(at: .immediate) }
    }

    private func finished(_ player: ObjectIdentifier) {
        guard let current, ObjectIdentifier(current) == player else { return }
        self.current = nil
        activity = nil
    }

    private func finishedSpeaking(_ line: ObjectIdentifier) {
        guard let utterance, ObjectIdentifier(utterance) == line else { return }
        self.utterance = nil
        activity = nil
    }

    /// The most natural English voice on this device.
    private static let voice: AVSpeechSynthesisVoice? = {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "en-US" && !$0.voiceTraits.contains(.isNoveltyVoice) && $0.quality != .default }
            .max { $0.quality.rawValue < $1.quality.rawValue }
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }()
}

extension AnimalVoice: AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor in finished(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in finishedSpeaking(id) }
    }
}
