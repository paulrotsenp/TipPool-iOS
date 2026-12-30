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

    func top() { for _ in 0..<5 { app.swipeDown() } }

    func answer(_ title: String, _ button: String, _ name: String) {
        let alert = app.alerts[title]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), title)
        shot(name)
        alert.buttons[button].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5), title)
    }

    func testNameBox() {
        continueAfterFailure = true
        app.launch()
        let box = app.textFields.matching(NSPredicate(format: "label == %@", "Employee Name")).element(boundBy: 0)
        box.tap()
        for (typed, shown) in [("7", "Enter employee name"), ("..", "Enter employee name"), ("J4o@s", "Jos"), ("99!", "Jos"), (" R..", "Jos R.")] {
            box.typeText(typed)
            sleep(1)
            print("NAMEBOX typed \(typed) shows \(String(describing: box.value))")
            XCTAssertEqual(box.value as? String, shown)
        }
        shot("name")
    }

    func testPrompts() {
        continueAfterFailure = true
        app.launch()

        fill("Total pooled tips", 0, "300")
        fill("Employee Name", 0, "Ana")
        fill("Hours", 0, "5")
        fill("Employee Name", 1, "Ben")
        press("Calculate Tips")
        answer("Enter the hours of work for Ben. If someone didn't work, type 0 or remove them.", "OK", "01-blank-hours")

        top()
        fill("Hours", 1, "0")
        press("Calculate Tips")
        answer("Is this right?", "Go Back", "02-zero-hours")
        XCTAssertFalse(app.buttons["Save Split"].exists)

        press("Calculate Tips")
        answer("Is this right?", "Yes, Continue", "03-zero-hours-again")
        XCTAssertTrue(app.buttons["Save Split"].waitForExistence(timeout: 5))
        shot("04-results")
        press("Save Split")
        XCTAssertTrue(app.buttons["Saved ✓"].waitForExistence(timeout: 3))

        press("Reset Calculator")
        answer("Clear everything?", "Cancel", "05-reset")
        XCTAssertTrue(app.buttons["Saved ✓"].exists)
        press("Reset Calculator")
        answer("Clear everything?", "Clear", "06-reset-again")
        XCTAssertTrue(app.staticTexts["No results yet"].waitForExistence(timeout: 3))
        press("Saved Splits (1)")
        shot("07-saved")
        app.buttons["Done"].firstMatch.tap()

        // Several questions in one pop-up, and more than 24 hours.
        top()
        press("+ Add Employee")
        top()
        for (i, person) in [("Ana", "60", "80"), ("Ana", "0", "0"), ("Ben", "", "6")].enumerated() {
            fill("Employee Name", i, person.0)
            if !person.1.isEmpty { fill("Tips Collected", i, person.1) }
            fill("Hours", i, person.2)
        }
        press("Calculate Tips")
        answer("Check the hours for Ana. One person can't work more than 24 hours in a day.", "OK", "08-too-many-hours")
        top()
        let hours = app.textFields.matching(NSPredicate(format: "label == %@", "Hours")).element(boundBy: 0)
        for _ in 0..<8 where !hours.isHittable { app.swipeUp(velocity: .slow) }
        hours.tap()
        hours.typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue + "8")
        app.buttons["Done"].firstMatch.tap()
        press("Calculate Tips")
        answer("Is this right?", "Yes, Continue", "09-many-questions")
        XCTAssertTrue(app.buttons["Save Split"].waitForExistence(timeout: 5))
        shot("10-results")
    }
}
