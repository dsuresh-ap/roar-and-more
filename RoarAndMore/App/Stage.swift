import SpriteKit
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

struct SafeInsets: Equatable {
    var top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0
}

/// Owns the view, the audio and the child's choices, and moves between screens.
@Observable
final class Stage {
    @ObservationIgnored let preferences: Preferences
    @ObservationIgnored let voice = AnimalVoice()
    @ObservationIgnored let music = BackgroundMusic()
    @ObservationIgnored let view = StageView()
    /// The screen the child is on or moving to. While two screens cross-fade,
    /// `view.scene` is still the one that's leaving.
    @ObservationIgnored private(set) var scene: StageScene?
    @ObservationIgnored private var worldOffset: CGFloat = 0
    var isShowingAbout = false

    init(preferences: Preferences = Preferences()) {
        self.preferences = preferences
        view.stage = self
        voice.onChange = { [weak self] activity in
            self?.music.duck(activity != nil)
            self?.scene?.activityChanged()
            self?.targetsChanged()
        }
        let world = WorldScene(stage: self, offset: 0)
        scene = world
        view.presentScene(world)
        music.turn(on: preferences.musicOn)
    }

    // MARK: Screens

    func open(_ habitat: Habitat) {
        worldOffset = scene?.scroll.offset ?? 0
        voice.prepare(habitat.animals)
        show(HabitatScene(stage: self, habitat: habitat))
        voice.say(habitat.name, id: "habitat-\(habitat.id)")
    }

    func goHome() {
        voice.stop()
        show(WorldScene(stage: self, offset: worldOffset))
    }

    func showAbout() {
        voice.stop()
        isShowingAbout = true
    }

    private func show(_ scene: StageScene) {
        self.scene = scene
        scene.size = view.bounds.size
        view.presentScene(scene, transition: .crossFade(withDuration: reduceMotion ? 0.01 : 0.45))
    }

    // MARK: Choices

    func press(_ animal: Animal) {
        voice.press(animal, mode: preferences.pressMode)
    }

    func choose(_ mode: PressMode) {
        guard preferences.pressMode != mode else { return }
        preferences.pressMode = mode
        voice.stop()
        scene?.rebuild()
    }

    func toggleMusic() {
        preferences.musicOn.toggle()
        music.turn(on: preferences.musicOn)
        scene?.rebuild()
    }

    func appBecameActive(_ active: Bool) {
        if active {
            music.resume()
        } else {
            voice.stop()
            music.suspend()
        }
    }

    // MARK: Environment

    var insets: SafeInsets {
        #if canImport(UIKit)
        let i = view.safeAreaInsets
        #else
        let i = view.safeAreaInsets
        #endif
        return SafeInsets(top: i.top, left: i.left, bottom: i.bottom, right: i.right)
    }

    var pixelScale: CGFloat {
        #if canImport(UIKit)
        max(1, view.traitCollection.displayScale)
        #else
        view.window?.backingScaleFactor ?? 2
        #endif
    }

    var reduceMotion: Bool {
        #if canImport(UIKit)
        UIAccessibility.isReduceMotionEnabled
        #else
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #endif
    }

    func targetsChanged(newScreen: Bool = false) {
        #if canImport(UIKit)
        UIAccessibility.post(notification: newScreen ? .screenChanged : .layoutChanged, argument: nil)
        #else
        NSAccessibility.post(element: view, notification: .layoutChanged)
        #endif
    }
}
