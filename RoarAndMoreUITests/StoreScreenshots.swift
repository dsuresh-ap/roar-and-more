#if os(iOS)
import XCTest

/// Takes the App Store pictures. Skipped unless Tools/make_screenshots.sh asks for it.
final class StoreScreenshots: XCTestCase {
    @MainActor private lazy var app = XCUIApplication()

    @MainActor func testStorePictures() throws {
        let environment = ProcessInfo.processInfo.environment
        try XCTSkipUnless(environment["STORE_SHOTS"] == "1", "Only for the App Store pictures")
        continueAfterFailure = false
        XCUIDevice.shared.orientation = environment["STORE_LANDSCAPE"] == "1" ? .landscapeLeft : .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launchArguments = ["-resetChoices", "-skipAgeSignal"]
        app.launch()
        XCTAssertTrue(app.buttons["habitat-ice"].waitForExistence(timeout: 10))
        take("1-world")

        // From the top of the world to the bottom, so it only ever scrolls down.
        open("jungle")
        take("4-jungle", hearing: "tiger")
        app.buttons["back"].tap()
        open("dinosaur")
        take("3-dinosaurs", hearing: "t_rex")
        app.buttons["back"].tap()
        open("grassland")
        app.buttons["layout-single"].tap()
        take("6-lion", hearing: "lion")
        app.buttons["layout-grid"].tap()
        app.buttons["back"].tap()
        open("farm")
        take("2-farm", hearing: "cow")
        app.buttons["back"].tap()
        open("ocean")
        take("5-ocean", hearing: "dolphin")
    }

    @MainActor private func open(_ habitat: String) {
        let place = app.buttons["habitat-\(habitat)"]
        let window = app.windows.firstMatch.frame
        for _ in 0..<40 {
            if place.exists, place.frame.midY > window.minY + 110, place.frame.midY < window.maxY - 70 { break }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: 500, thenHoldForDuration: 0.2)
        }
        place.tap()
        XCTAssertTrue(app.buttons["back"].waitForExistence(timeout: 5))
    }

    /// Waits for the photos to fade in, and for the ring around the animal being heard.
    @MainActor private func take(_ name: String, hearing animal: String? = nil) {
        Thread.sleep(forTimeInterval: 1.5)
        if let animal {
            app.buttons["animal-\(animal)"].tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        // The screen's own picture, drawn upright: on a turned iPad the app's one is cut off.
        let screen = XCUIScreen.main.screenshot().image
        let format = UIGraphicsImageRendererFormat()
        format.scale = screen.scale
        format.opaque = true
        let upright = UIGraphicsImageRenderer(size: screen.size, format: format).image { _ in screen.draw(at: .zero) }
        let picture = XCTAttachment(image: upright)
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
        if let animal { app.buttons["animal-\(animal)"].tap() }
    }
}
#endif
