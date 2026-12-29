import XCTest

final class StoreShots: XCTestCase {
    let app = XCUIApplication()
    var folder: String { ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp/shots-out" }

    func shot(_ name: String) {
        sleep(1)
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
    }

    func fill(_ label: String, _ index: Int, _ text: String) {
        let box = app.textFields.matching(NSPredicate(format: "label == %@", label)).element(boundBy: index)
        XCTAssertTrue(box.waitForExistence(timeout: 5), "\(label) \(index)")
        for _ in 0..<8 where !box.isHittable { app.swipeUp(velocity: .slow) }
        box.tap()
        box.typeText(text)
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap() }
    }

    func press(_ name: String) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), name)
        for _ in 0..<10 where !button.isHittable { app.swipeUp(velocity: .slow) }
        button.tap()
    }

    func testFlow() {
        continueAfterFailure = true
        app.launch()
        shot("01-start")

        // First split: one total.
        fill("Total pooled tips", 0, "312.50")
        fill("Enter employee name", 0, "Maya")
        fill("Hours", 0, "6")
        fill("Enter employee name", 1, "Jordan")
        fill("Hours", 1, "4")
        fill("Minutes", 1, "30")
        for _ in 0..<4 { app.swipeDown() }
        shot("02-total")
        press("Calculate Tips")
        shot("03-results-one-total")
        press("Save Split")
        XCTAssertTrue(app.buttons["Saved ✓"].waitForExistence(timeout: 3))
        press("Reset Calculator")
        for _ in 0..<5 { app.swipeDown() }
        shot("04-after-reset")
        XCTAssertTrue(app.staticTexts["No results yet"].exists)
        XCTAssertTrue(app.textFields["Total pooled tips"].exists)

        // Second split: each employee's tips.
        press("+ Add Employee")
        for _ in 0..<5 { app.swipeDown() }
        let staff = [("Maya", "142.50", "6", "30"), ("Jordan", "98", "5", "0"), ("Sam", "86.25", "4", "15")]
        for (i, person) in staff.enumerated() {
            fill("Enter employee name", i, person.0)
            fill("Tips Collected", i, person.1)
            fill("Hours", i, person.2)
            fill("Minutes", i, person.3)
        }
        for _ in 0..<5 { app.swipeDown() }
        shot("05-employee-tips")
        app.swipeUp(velocity: .slow)
        shot("06-scrolled")
        press("Calculate Tips")
        shot("07-results")
        app.swipeUp(velocity: .slow)
        shot("08-results-lower")
        press("Save Split")
        press("Share Results")
        sleep(3)
        shot("09-share")
        let close = app.buttons["Close"].firstMatch
        if close.exists { close.tap() } else { app.swipeDown(velocity: .fast) }
        sleep(1)
        for _ in 0..<4 { app.swipeUp() }
        shot("10-bottom")
        XCTAssertTrue(app.links["Privacy Policy"].exists || app.buttons["Privacy Policy"].exists)
        press("Saved Splits")
        shot("11-saved")
        app.buttons["Done"].firstMatch.tap()

        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        for _ in 0..<6 { app.swipeDown() }
        shot("12-landscape")
        XCUIDevice.shared.orientation = .portrait
    }
}
