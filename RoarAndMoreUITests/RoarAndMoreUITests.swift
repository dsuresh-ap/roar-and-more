import XCTest

/// Plays through the whole app the way a child and a grown-up would.
final class RoarAndMoreUITests: XCTestCase {
    @MainActor private lazy var app = XCUIApplication()

    /// Every habitat, top to bottom, with an animal near the top of its grid.
    private static let habitats = [
        ("ice", "polar_bear"), ("mountain", "snow_leopard"), ("forest", "owl"), ("jungle", "tiger"),
        ("dinosaur", "t_rex"), ("grassland", "lion"), ("desert", "camel"), ("farm", "cow"), ("city", "dog"), ("wetland", "frog"), ("ocean", "dolphin"),
    ]

    /// Starts the app fresh. Every test calls this first.
    @MainActor private func launch() {
        continueAfterFailure = false
        // The pair goes first, or macOS takes "YES" for a file to open and shows no window.
        app.launchArguments = ["-ApplePersistenceIgnoreState", "YES", "-resetChoices", "-skipAgeSignal"]
        app.launch()
    }

    // MARK: Helpers

    @MainActor private func button(_ id: String) -> XCUIElement { app.buttons[id].firstMatch }

    @MainActor private func scroll(up: Bool, by distance: CGFloat = 0.35) {
        #if os(macOS)
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).scroll(byDeltaX: 0, deltaY: up ? 220 : -220)
        #else
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.45 : 0.45 + distance))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.45 + distance : 0.45))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: 500, thenHoldForDuration: 0.2)
        #endif
    }

    /// Scrolls down until the element is well inside the window.
    @MainActor private func find(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element = button(id)
        let window = app.windows.firstMatch.frame
        for _ in 0..<30 {
            if element.exists, element.frame.midY > window.minY + 110, element.frame.midY < window.maxY - 70 { return element }
            scroll(up: false)
        }
        XCTFail("Couldn't scroll to \(id)", file: file, line: line)
        return element
    }

    @MainActor private func press(_ element: XCUIElement) {
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }

    @MainActor private func openHabitat(_ id: String) {
        press(find("habitat-\(id)"))
        XCTAssertTrue(button("back").waitForExistence(timeout: 5), "\(id) didn't open")
    }

    /// Checks many times a second, because a spoken name can be over in one.
    @MainActor private func eventually(within seconds: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date(timeIntervalSinceNow: seconds)
        repeat {
            if condition() { return true }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
        } while Date() < deadline
        return false
    }

    @MainActor private func status(_ element: XCUIElement) -> String { element.exists ? element.value as? String ?? "" : "" }

    @MainActor private func wait(for element: XCUIElement, status wanted: String..., file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(eventually(within: 5) { wanted.contains(status(element)) }, "\(element) never showed “\(wanted.joined(separator: " or "))”", file: file, line: line)
    }

    @MainActor private func waitUntilQuiet(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(eventually(within: 12) { status(element).isEmpty }, "\(element) never went quiet", file: file, line: line)
    }

    @MainActor private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: Tests

    @MainActor func testEveryHabitatOpensAndItsAnimalsRespond() {
        launch()
        for (habitat, animal) in Self.habitats {
            openHabitat(habitat)
            let card = button("animal-\(animal)")
            XCTAssertTrue(card.waitForExistence(timeout: 5), "\(animal) isn't in \(habitat)")
            press(card)
            wait(for: card, status: "Playing sound", "Saying name")
            snapshot(habitat)
            press(button("back"))
            XCTAssertTrue(button("habitat-\(habitat)").waitForExistence(timeout: 5), "Going back lost the place in the world")
        }
    }

    @MainActor func testPressingPlaysTheSoundThenGoesQuiet() {
        launch()
        openHabitat("farm")
        let cow = button("animal-cow")
        press(cow)
        wait(for: cow, status: "Playing sound")
        waitUntilQuiet(cow)
    }

    @MainActor func testAnotherAnimalTakesOver() {
        launch()
        openHabitat("farm")
        press(button("animal-cow"))
        wait(for: button("animal-cow"), status: "Playing sound")
        press(button("animal-horse"))
        wait(for: button("animal-horse"), status: "Playing sound")
        XCTAssertNotEqual(button("animal-cow").value as? String, "Playing sound")
    }

    @MainActor func testNamesInsteadOfSounds() {
        launch()
        openHabitat("farm")
        press(button("press-name"))
        XCTAssertTrue(button("press-name").isSelected)
        press(button("animal-cow"))
        wait(for: button("animal-cow"), status: "Saying name")
        press(button("press-sound"))
        press(button("animal-cow"))
        wait(for: button("animal-cow"), status: "Playing sound")
    }

    @MainActor func testAnimalWithoutARecordingSaysItsName() {
        launch()
        openHabitat("grassland")
        let rhino = find("animal-rhino")
        press(rhino)
        wait(for: rhino, status: "Saying name")
    }

    @MainActor func testGridScrollsToTheLastAnimal() {
        launch()
        openHabitat("farm")
        XCTAssertFalse(button("animal-honeybee").exists)
        let bee = find("animal-honeybee")
        press(bee)
        wait(for: bee, status: "Playing sound", "Saying name")
    }

    @MainActor func testOneAnimalAtATime() {
        launch()
        openHabitat("farm")
        press(button("layout-single"))
        XCTAssertFalse(button("previous").isEnabled, "There's nothing before the first animal")
        press(button("animal-cow"))
        wait(for: button("animal-cow"), status: "Playing sound")
        snapshot("single")

        press(button("next"))
        expectToBeCentred("animal-horse")
        #if os(iOS)
        app.swipeLeft()
        expectToBeCentred("animal-pig")
        app.swipeRight()
        #else
        app.typeKey(.rightArrow, modifierFlags: [])
        expectToBeCentred("animal-pig")
        app.typeKey(.leftArrow, modifierFlags: [])
        #endif
        expectToBeCentred("animal-horse")
        press(button("animal-horse"))
        wait(for: button("animal-horse"), status: "Playing sound")

        press(button("press-name"))
        expectToBeCentred("animal-horse")
        press(button("animal-horse"))
        wait(for: button("animal-horse"), status: "Saying name")

        press(button("layout-grid"))
        XCTAssertTrue(button("animal-horse").waitForExistence(timeout: 5), "The grid should keep the same animal in view")
    }

    @MainActor private func expectToBeCentred(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let element = button(id)
        let window = app.windows.firstMatch
        let centred = eventually(within: 6) { element.exists && abs(element.frame.midX - window.frame.midX) < 6 }
        XCTAssertTrue(centred, "\(id) isn't in the middle", file: file, line: line)
    }

    @MainActor func testChoicesAreRemembered() {
        launch()
        openHabitat("ice")
        press(button("press-name"))
        press(button("layout-single"))
        press(button("back"))
        XCTAssertTrue(button("music").waitForExistence(timeout: 5))
        press(button("music"))
        wait(for: button("music"), status: "Off")

        app.terminate()
        app.launchArguments.removeAll { $0 == "-resetChoices" }
        app.launch()
        XCTAssertTrue(button("music").waitForExistence(timeout: 10))
        XCTAssertEqual(button("music").value as? String, "Off")
        openHabitat("ice")
        XCTAssertTrue(button("press-name").isSelected)
        XCTAssertTrue(button("layout-single").isSelected)
    }

    @MainActor func testGrownUpsCanReadTheCredits() {
        launch()
        press(find("about"))
        XCTAssertTrue(app.staticTexts["For grown-ups"].firstMatch.waitForExistence(timeout: 5), "The page for grown-ups didn't open")
        XCTAssertEqual(app.links.count, 0, "Nothing should lead a child out of the app")
        let credit = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'inaturalist.org' OR value CONTAINS 'inaturalist.org'")).firstMatch
        XCTAssertFalse(credit.exists, "Credits belong on their own page")
        snapshot("about")

        press(button("about-credits"))
        XCTAssertTrue(credit.waitForExistence(timeout: 5), "The credits didn't open")
        XCTAssertEqual(app.links.count, 0, "Nothing should lead a child out of the app")
        snapshot("credits")
        #if os(iOS)
        press(app.navigationBars["Credits"].buttons.firstMatch)
        #else
        press(app.sheets.buttons.firstMatch)
        #endif
        XCTAssertTrue(button("about-done").waitForExistence(timeout: 5), "Back should return to the page for grown-ups")
        press(button("about-done"))
        XCTAssertTrue(button("about").waitForExistence(timeout: 5))
    }

    @MainActor func testGrownUpsCanReadThePrivacyPolicy() {
        launch()
        press(find("about"))
        XCTAssertTrue(button("about-privacy").waitForExistence(timeout: 5), "The page for grown-ups didn't open")
        press(button("about-privacy"))
        XCTAssertTrue(app.staticTexts["Roar and More collects nothing."].waitForExistence(timeout: 5), "The policy didn't open")
        XCTAssertEqual(app.links.count, 0, "Nothing should lead a child out of the app")
        snapshot("privacy")
    }

    #if os(iOS)
    @MainActor func testTurningTheDeviceKeepsEverythingReachable() {
        launch()
        defer { XCUIDevice.shared.orientation = .portrait }
        openHabitat("farm")
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            for id in ["back", "press-name", "layout-single", "animal-cow"] {
                XCTAssertTrue(button(id).waitForExistence(timeout: 5), "\(id) is missing after turning")
                XCTAssertTrue(app.frame.contains(button(id).frame.insetBy(dx: 2, dy: 2)) || id == "animal-cow", "\(id) is off screen")
            }
            snapshot(orientation == .portrait ? "portrait" : "landscape")
        }

        press(button("layout-single"))
        press(button("next"))
        expectToBeCentred("animal-horse")
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let window = app.windows.firstMatch
            XCTAssertTrue(eventually(within: 6) { (window.frame.width > window.frame.height) == orientation.isLandscape }, "The screen didn't turn")
            expectToBeCentred("animal-horse")
        }
    }
    #endif
}
