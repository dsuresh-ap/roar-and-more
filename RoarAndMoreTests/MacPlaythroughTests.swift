#if os(macOS)
import AppKit
import SpriteKit
import Testing
@testable import RoarAndMore

/// Plays the real app in its own window with real mouse, scroll and key events.
/// They go straight to the window, so the pointer stays free.
@MainActor
@Suite(.serialized)
struct MacPlaythroughTests {
    private let window: NSWindow
    private let view: StageView

    init() async throws {
        var found: (NSWindow, StageView)?
        for _ in 0..<100 where found == nil {
            for window in NSApp.windows {
                if let view = window.contentView.flatMap(Self.stageView), view.scene != nil { found = (window, view) }
            }
            if found == nil { try await Task.sleep(for: .seconds(0.1)) }
        }
        (window, view) = try #require(found, "The app has no window")
        let stage = try #require(view.stage)
        stage.preferences.reset()
        stage.goHome()
        // Home remembers where it was, so go back to the top.
        stage.scene?.scroll.glide(to: 0)
        try await Task.sleep(for: .seconds(1.2))
    }

    private static func stageView(in view: NSView) -> StageView? {
        view as? StageView ?? view.subviews.lazy.compactMap { stageView(in: $0) }.first
    }

    // MARK: Helpers

    private func element(_ id: String) -> StageElement? {
        view.accessibilityChildren()?.compactMap { $0 as? StageElement }.first { $0.accessibilityIdentifier() == id }
    }

    private func eventually(_ what: String, _ condition: () -> Bool) async throws {
        for _ in 0..<120 {
            if condition() { return }
            try await Task.sleep(for: .seconds(0.05))
        }
        Issue.record("Never happened: \(what)")
    }

    private func status(_ id: String) -> String? { element(id)?.accessibilityValue() as? String }

    private func click(_ id: String) async throws {
        try await eventually("\(id) is on screen") { element(id) != nil }
        let frame = try #require(element(id)).accessibilityFrame()
        // The middle of what's showing, as the lower part can be off the window.
        let visible = frame.intersection(window.frame)
        let point = window.convertPoint(fromScreen: CGPoint(x: visible.midX, y: visible.midY))
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = try #require(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                        windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
            window.sendEvent(event)
        }
    }

    private func key(_ code: UInt16) throws {
        let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                  windowNumber: window.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code))
        window.sendEvent(event)
    }

    private func scroll(until id: String) async throws {
        for _ in 0..<60 {
            if let frame = element(id)?.accessibilityFrame(), frame.midY > window.frame.minY + 80 { return }
            let wheel = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -120, wheel2: 0, wheel3: 0))
            // Through the view, as a real mouse or trackpad would.
            view.scrollWheel(with: try #require(NSEvent(cgEvent: wheel)))
            try await Task.sleep(for: .seconds(0.03))
        }
        Issue.record("Couldn't scroll to \(id)")
    }

    // MARK: Tests

    @Test func clicksThroughAHabitat() async throws {
        try await scroll(until: "habitat-farm")
        try await click("habitat-farm")
        try await click("animal-cow")
        try await eventually("the cow is heard") { status("animal-cow") == "Playing sound" }
        try await click("press-name")
        try await click("animal-horse")
        try await eventually("the horse is named") { status("animal-horse") == "Saying name" }
        try await click("back")
        try await eventually("home remembers the farm") { element("habitat-farm") != nil }
    }

    @Test func doublePressOpensAPlaceOnce() async throws {
        try await eventually("home is showing") { element("habitat-ice") != nil }
        let home = try #require(view.stage?.scene)
        let ice = try #require(home.targets.first { $0.id == "habitat-ice" })
        let middle = ice.frame(in: home).insetBy(dx: 100, dy: 100).origin
        func press() {
            home.pressBegan(ObjectIdentifier(self.view), at: middle, time: 0)
            home.pressEnded(ObjectIdentifier(self.view), time: 0.05)
        }
        press()
        let opened = view.stage?.scene
        #expect(opened is HabitatScene)
        press()
        #expect(view.stage?.scene === opened)
    }

    @Test func keyboardWorks() async throws {
        try await click("habitat-ice")
        try await click("layout-single")
        try await eventually("one big animal") { element("next") != nil }
        try key(124)
        try await eventually("the right arrow moves on") { element("previous")?.isAccessibilityEnabled() == true }
        try key(49)
        try await eventually("the space bar presses it") { status("animal-penguin") != nil }
        try key(53)
        try await eventually("escape goes home") { element("habitat-ice") != nil }
    }

    @Test func voiceOverCanPress() async throws {
        try await eventually("home is showing") { element("habitat-ice") != nil }
        #expect(try #require(element("habitat-ice")).accessibilityPerformPress())
        try await eventually("ice opens") { element("animal-polar_bear") != nil }
        #expect(element("animal-polar_bear")?.accessibilityLabel() == "Polar bear")
    }

    /// Takes the App Store pictures. Skipped unless Tools/make_screenshots.sh asks for it.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["STORE_SHOTS"] == "1", "Only for the App Store pictures"))
    func storePictures() async throws {
        let before = window.frame
        defer { window.setFrame(before, display: true) }
        // The App Store takes 1280 x 800, or twice that from a Retina screen.
        window.setContentSize(CGSize(width: 1280, height: 800))
        try await eventually("the scene is resized") { view.bounds.size == CGSize(width: 1280, height: 800) && view.scene?.size == view.bounds.size }
        try await take("1-world")

        // From the top of the world to the bottom, so it only ever scrolls down.
        for (habitat, animal, name) in [("jungle", "tiger", "4-jungle"), ("dinosaur", "t_rex", "3-dinosaurs"), ("grassland", "lion", "6-lion"),
                                        ("farm", "cow", "2-farm"), ("ocean", "dolphin", "5-ocean")] {
            try await scroll(until: "habitat-\(habitat)")
            try await click("habitat-\(habitat)")
            try await eventually("\(habitat) opens") { element("back") != nil }
            if animal == "lion" { try await click("layout-single") }
            try await take(name, hearing: "animal-\(animal)")
            if animal == "lion" { try await click("layout-grid") }
            try await click("back")
            try await eventually("home is showing") { element("habitat-\(habitat)") != nil }
        }
    }

    /// Waits for the photos to fade in, and for the ring around the animal being heard.
    private func take(_ name: String, hearing animal: String? = nil) async throws {
        try await Task.sleep(for: .seconds(1.5))
        if let animal {
            try await click(animal)
            try await Task.sleep(for: .seconds(0.5))
        }
        // What SpriteKit draws, without the window's round corners, as the App Store refuses transparency.
        let scene = try #require(view.scene)
        let shown = CGRect(x: 0, y: -scene.size.height, width: scene.size.width, height: scene.size.height)
        let picture = try #require(view.texture(from: scene, crop: shown)).cgImage()
        let png = try #require(NSBitmapImageRep(cgImage: picture).representation(using: .png, properties: [:]))
        Attachment.record(png, named: "\(name).png")
        if let animal { try await click(animal) }
    }

    @Test(arguments: [CGSize(width: 420, height: 560), CGSize(width: 1500, height: 820)])
    func fitsAnyWindow(_ size: CGSize) async throws {
        let before = window.frame
        defer { window.setFrame(before, display: true) }
        try await click("habitat-ice")
        try await eventually("ice opens") { element("back") != nil }
        window.setContentSize(size)
        for layout in ["layout-single", "layout-grid"] {
            try await eventually("the scene is resized") { view.scene?.size == view.bounds.size }
            try await click(layout)
            for id in ["back", "press-sound", "press-name", "layout-grid", "layout-single"] {
                try await eventually("\(id) is inside the window") { element(id).map { window.frame.contains($0.accessibilityFrame()) } ?? false }
            }
        }
    }
}
#endif
