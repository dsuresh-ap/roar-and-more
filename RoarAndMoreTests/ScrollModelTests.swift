import CoreGraphics
import Foundation
import Testing
@testable import RoarAndMore

struct ScrollModelTests {
    private func settle(_ model: inout ScrollModel) {
        for _ in 0..<1200 where model.isMoving { model.step(1.0 / 60) }
    }

    @Test func glidesAfterRelease() {
        var model = ScrollModel()
        model.limit = 2000
        model.beginDrag()
        model.drag(by: 100)
        model.endDrag(velocity: 900)
        settle(&model)
        #expect(model.offset > 300 && model.offset < 600)
        #expect(!model.isMoving)
    }

    @Test(arguments: [-300, 5000] as [CGFloat])
    func comesBackFromPastTheEnds(_ pull: CGFloat) {
        var model = ScrollModel()
        model.limit = 1000
        model.beginDrag()
        model.drag(by: pull)
        model.endDrag(velocity: 0)
        settle(&model)
        #expect(model.offset == (pull < 0 ? 0 : 1000))
    }

    @Test(arguments: [(140, 0, 0), (160, 0, 1), (20, 900, 1), (20, 20000, 1)] as [(CGFloat, CGFloat, Int)])
    func movesAtMostOnePage(drag: CGFloat, velocity: CGFloat, page: Int) {
        var model = ScrollModel()
        model.limit = 3000
        model.page = 300
        model.beginDrag()
        model.drag(by: drag)
        model.endDrag(velocity: velocity)
        settle(&model)
        #expect(model.pageIndex == page)
        #expect(model.offset == CGFloat(page) * 300)
    }

    @Test func slowsDownBeforeItStops() {
        var model = ScrollModel()
        model.limit = 5000
        model.beginDrag()
        model.endDrag(velocity: 1000)
        model.step(1.0 / 60)
        #expect(model.speed > 900)
        settle(&model)
        #expect(model.speed == 0)
    }

    @Test func stopsAtTheLastPage() {
        var model = ScrollModel()
        model.limit = 600
        model.page = 300
        model.glide(to: 1200)
        settle(&model)
        #expect(model.pageIndex == 2)
    }

    @Test func shortContentDoesNotScroll() {
        var model = ScrollModel()
        model.limit = 0
        model.wheel(by: 400)
        #expect(model.offset == 0)
    }
}

struct PreferencesTests {
    @Test func remembersChoices() throws {
        let name = "PreferencesTests"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        store.removePersistentDomain(forName: name)

        let first = Preferences(store: store)
        #expect(first.pressMode == .sound && first.layout == .grid && first.musicOn)
        first.pressMode = .name
        first.layout = .single
        first.musicOn = false

        let second = Preferences(store: store)
        #expect(second.pressMode == .name && second.layout == .single && !second.musicOn)
        second.reset()
        #expect(second.pressMode == .sound && second.layout == .grid && second.musicOn)
    }
}

@MainActor
struct AnimalVoiceTests {
    private let cow = Animal(id: "cow", name: "Cow")
    private let giraffe = Animal(id: "giraffe", name: "Giraffe")

    @Test func playsTheRecordingThenGoesQuiet() async throws {
        let voice = AnimalVoice()
        voice.prepare([cow])
        voice.press(cow, mode: .sound)
        #expect(voice.activity == .sound("cow"))
        for _ in 0..<100 where voice.activity != nil { try await Task.sleep(for: .seconds(0.1)) }
        #expect(voice.activity == nil)
    }

    @Test func saysTheNameWhenAsked() {
        let voice = AnimalVoice()
        voice.prepare([cow])
        voice.press(cow, mode: .name)
        #expect(voice.activity == .name("cow"))
        voice.stop()
        #expect(voice.activity == nil)
    }

    @Test func animalsWithoutARecordingSayTheirName() {
        let voice = AnimalVoice()
        voice.prepare([giraffe])
        voice.press(giraffe, mode: .sound)
        #expect(voice.activity == .name("giraffe"))
        voice.stop()
    }

    @Test func aNewPressReplacesTheOldOne() {
        let voice = AnimalVoice()
        voice.prepare([cow, giraffe])
        voice.press(cow, mode: .sound)
        voice.press(giraffe, mode: .sound)
        #expect(voice.activity == .name("giraffe"))
        voice.press(cow, mode: .sound)
        #expect(voice.activity == .sound("cow"))
        voice.stop()
    }
}
