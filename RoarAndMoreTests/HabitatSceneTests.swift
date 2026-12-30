import CoreGraphics
import Foundation
import Testing
@testable import RoarAndMore

/// Choices and turning the device rebuild the screen. The child's place must survive it.
@MainActor
@Suite(.serialized)
struct HabitatSceneTests {
    private let stage: Stage
    private let scene: HabitatScene
    private let upright = CGSize(width: 400, height: 860)
    private let sideways = CGSize(width: 860, height: 400)

    init() throws {
        let name = "HabitatSceneTests"
        let store = try #require(UserDefaults(suiteName: name))
        store.removePersistentDomain(forName: name)
        let preferences = Preferences(store: store)
        preferences.musicOn = false
        stage = Stage(preferences: preferences)
        stage.view.frame = CGRect(origin: .zero, size: upright)
        stage.open(try #require(Catalog.shared.habitats.first { $0.id == "farm" }))
        stage.voice.stop()
        scene = try #require(stage.scene as? HabitatScene)
        resize(to: upright)
    }

    private func resize(to size: CGSize) {
        scene.size = size
        scene.rebuild()
    }

    private func press(_ id: String) throws {
        try #require(scene.targets.first { $0.id == id }).action()
    }

    private func settle() {
        var time: TimeInterval = 1
        for _ in 0..<600 where scene.scroll.isMoving {
            time += 1.0 / 60
            scene.update(time)
        }
    }

    private var middleAnimal: String? {
        scene.targets.first { $0.id.hasPrefix("animal-") && abs($0.frame(in: scene).midX - scene.size.width / 2) < 1 }?.id
    }

    private var shown: [String] { scene.visibleTargets.map(\.id).filter { $0.hasPrefix("animal-") } }

    @Test(arguments: [true, false])
    func namesKeepTheBigAnimal(_ hasSettled: Bool) throws {
        try press("layout-single")
        try press("next")
        settle()
        try press("next")
        if hasSettled { settle() }
        try press("press-name")
        #expect(middleAnimal == "animal-pig")
        try press("press-sound")
        #expect(middleAnimal == "animal-pig")
    }

    @Test func namesDoNotMoveTheGrid() throws {
        scene.wheel(dx: 0, dy: -333, time: 1)
        let before = shown
        try press("press-name")
        #expect(scene.scroll.offset == 333)
        #expect(shown == before)
    }

    @Test func turningKeepsTheBigAnimal() throws {
        try press("layout-single")
        try press("next")
        settle()
        for size in [sideways, upright] {
            resize(to: size)
            #expect(middleAnimal == "animal-horse")
        }
    }

    @Test func turningThereAndBackKeepsTheGridsPlace() throws {
        scene.wheel(dx: 0, dy: -700, time: 1)
        let first = try #require(shown.first)
        for size in [sideways, upright, sideways, upright] {
            resize(to: size)
            #expect(shown.contains(first))
        }
    }

    @Test func theGridRemembersTheBigAnimal() throws {
        try press("layout-single")
        try press("next")
        settle()
        try press("layout-grid")
        #expect(shown.contains("animal-horse"))
        try press("layout-single")
        #expect(middleAnimal == "animal-horse")
    }

    @Test func arrowsWorkAfterAChoiceInterruptsADrag() throws {
        try press("layout-single")
        let finger = ObjectIdentifier(scene)
        scene.pressBegan(finger, at: CGPoint(x: 200, y: -400), time: 1)
        scene.pressMoved(finger, to: CGPoint(x: 160, y: -400), time: 1.1)
        try press("press-name")
        scene.pressEnded(finger, time: 1.2)
        try press("next")
        settle()
        #expect(middleAnimal == "animal-horse")
    }
}
