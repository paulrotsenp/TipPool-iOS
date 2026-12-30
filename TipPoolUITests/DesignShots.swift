import XCTest

final class DesignShots: XCTestCase {
    let app = XCUIApplication()
    var folder: String { ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp/shots-out" }

    override func setUp() { continueAfterFailure = true }

    func shot(_ name: String) {
        sleep(1)
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
    }

    func box(_ label: String) -> XCUIElement {
        app.textFields.matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    func type(_ label: String, _ text: String) {
        let field = box(label)
        XCTAssertTrue(field.waitForExistence(timeout: 5), label)
        for _ in 0..<5 where !field.isHittable { app.swipeUp(velocity: .slow) }
        field.tap()
        if let old = field.value as? String, !old.isEmpty, old != "Hours", old != "Minutes", !old.hasPrefix("0.00"), !old.hasPrefix("Enter") {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(text)
    }

    func done() {
        let button = app.buttons["Done"].firstMatch
        if button.waitForExistence(timeout: 2) { button.tap() }
    }

    func press(_ label: String, up: Bool = false) {
        let button = app.buttons.matching(NSPredicate(format: "label == %@", label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), label)
        for _ in 0..<14 where !button.isHittable { up ? app.swipeDown(velocity: .slow) : app.swipeUp(velocity: .slow) }
        button.tap()
    }

    func top() { for _ in 0..<4 { app.swipeDown() } }

    func person(_ button: String, _ name: String, tips: String = "", _ hours: String, _ minutes: String = "") {
        press(button)
        type("Employee Name", name)
        if !tips.isEmpty { type("Tips Collected", tips) }
        type("Hours", hours)
        if !minutes.isEmpty { type("Minutes", minutes) }
        done()
        press("Save")
        XCTAssertTrue(box("Hours").waitForNonExistence(timeout: 5), "sheet closes for \(name)")
    }

    func answer(_ title: String, _ button: String, _ name: String) {
        let alert = app.alerts[title]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), title)
        shot(name)
        guard alert.exists else { return }
        alert.buttons[button].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5), title)
    }

    func testMain() {
        app.launch()
        shot("main-1-empty")
        type("Total pooled tips", "1000")
        shot("main-2-keyboard")
        done()
        person("Edit Employee 1", "Ruby", "6", "30")
        person("Edit Employee 2", "Mae", "5")
        press("Add employee")
        shot("main-3-sheet")
        type("Employee Name", "Alex")
        shot("main-4-sheet-keyboard")
        type("Hours", "7"); type("Minutes", "30"); done()
        press("Save")
        top()
        shot("main-5-filled")
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["All tips accounted for"].waitForExistence(timeout: 5))
        shot("main-6-breakdown")
        app.swipeUp()
        shot("main-7-breakdown-bottom")
        press("Save Split")
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Ruby"].waitForExistence(timeout: 3))
        press("Calculate Tip Split")
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 5), "still saved after going back")
        press("Start New Calculation")
        answer("Clear everything?", "Clear", "main-8-clear")
        shot("main-9-after-clear")
        press("Settings", up: true)
        press("Saved splits (1)")
        shot("main-B-saved")
    }

    func testIndividual() {
        app.launch()
        press("Individual Tips")
        person("Edit Employee 1", "Ruby", tips: "650", "6", "30")
        person("Edit Employee 2", "Mae", tips: "450.50", "5")
        top()
        shot("individual-1")
        press("Edit Ruby")
        shot("individual-2-sheet")
        press("Cancel")
        press("Pooled Tips")
        shot("individual-3-switched")
        press("Individual Tips")
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["$1,100.50"].waitForExistence(timeout: 5))
        shot("individual-4-breakdown")
    }

    func testPopups() {
        app.launch()
        press("Calculate Tip Split")
        answer("Enter the total tips, or the tips each employee collected.", "OK", "popup-1-no-tips")
        top()
        type("Total pooled tips", "300"); done()
        person("Edit Employee 1", "Ana", "5")
        press("Calculate Tip Split")
        answer("Enter the hours of work for Employee 2. If someone didn't work, type 0 or remove them.", "OK", "popup-2-blank-hours")
        press("Edit Employee 2")
        type("Employee Name", "Ben"); type("Hours", "80"); done()
        press("Save")
        answer("Check the hours for Ben. One person can't work more than 24 hours in a day.", "OK", "popup-3-too-many")
        type("Hours", "0"); done()
        press("Save")
        press("Calculate Tip Split")
        answer("Is this right?", "Go Back", "popup-4-zero")
        XCTAssertFalse(app.staticTexts["All tips accounted for"].exists)
        press("Calculate Tip Split")
        answer("Is this right?", "Yes, Continue", "popup-5-zero")
        XCTAssertTrue(app.staticTexts["All tips accounted for"].waitForExistence(timeout: 5))
        shot("popup-6-breakdown")
        app.navigationBars.buttons.firstMatch.tap()
        press("Remove Ben")
        answer("Remove this employee?", "Cancel", "popup-7-remove")
        XCTAssertTrue(app.staticTexts["Ben"].exists)
        press("Remove Ben")
        answer("Remove this employee?", "Remove", "popup-8-remove")
        XCTAssertTrue(app.staticTexts["Ben"].waitForNonExistence(timeout: 3))
        press("Remove Ana")
        answer("At least one employee is required", "OK", "popup-9-last")
        press("Settings", up: true)
        press("Reset calculator")
        answer("Clear everything?", "Clear", "popup-A-reset")
        XCTAssertTrue(app.staticTexts["Employee 2"].waitForExistence(timeout: 3))
    }

    func testLong() {
        app.launch()
        type("Total pooled tips", "1000000"); done()
        person("Edit Employee 1", "Maria Alejandra Fernandez-Castellanos de la Cruz", "24")
        person("Edit Employee 2", "Bartholomew Featherstonehaugh", "8", "45")
        for name in ["Cy", "Dee", "Eli", "Fay", "Gus", "Hal"] { person("Add employee", name, "6", "15") }
        top()
        shot("long-1")
        app.swipeUp()
        shot("long-2")
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["All tips accounted for"].waitForExistence(timeout: 5))
        shot("long-3-breakdown")
        for _ in 0..<4 { app.swipeUp() }
        shot("long-4-breakdown-bottom")
    }

    func testLargeText() {
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        shot("text-1-main")
        type("Total pooled tips", "1000"); done()
        person("Edit Employee 1", "Ruby", "6", "30")
        person("Edit Employee 2", "Mae", "5")
        shot("text-2-list")
        press("Edit Ruby", up: true)
        shot("text-3-sheet")
        press("Cancel")
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["All tips accounted for"].waitForExistence(timeout: 5))
        shot("text-4-breakdown")
        app.swipeUp()
        shot("text-5-payouts")
        for _ in 0..<4 { app.swipeUp() }
        shot("text-6-buttons")
        back()
        press("Settings", up: true)
        shot("text-7-settings")
    }

    func choose(_ setting: String, _ choice: String) {
        press(setting)
        let item = app.buttons[choice].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), choice)
        item.tap()
    }

    func back() { app.navigationBars.buttons.firstMatch.tap() }

    func testSettings() {
        app.launch()
        type("Total pooled tips", "1000"); done()
        person("Edit Employee 1", "Ruby", "6", "30")
        person("Edit Employee 2", "Mae", "5")
        press("Settings", up: true)
        sleep(1)
        shot("settings-1-top")
        app.swipeUp()
        shot("settings-2-bottom")
        app.swipeDown()
        choose("Currency", "PHP (₱)")
        choose("Appearance", "Dark")
        shot("settings-3-dark")
        press("How to use TipSera")
        shot("settings-4-how-to")
        back()
        press("About TipSera")
        shot("settings-5-about")
        back()
        press("Contact support")
        sleep(2)
        shot("settings-6-support")
        app.activate()
        if app.alerts["Email us"].exists { app.alerts["Email us"].buttons["OK"].tap() }
        back()
        shot("settings-7-main-dark")
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["₱1,000.00"].waitForExistence(timeout: 5))
        shot("settings-8-breakdown-dark")
        press("Save Split")
        back()
        top()
        press("Edit Ruby")
        shot("settings-9-sheet-dark")
        press("Cancel")

        // The choices stay after a restart, and a saved split keeps its own currency.
        app.terminate()
        app.launch()
        shot("settings-A-restarted")
        press("Settings", up: true)
        choose("Currency", "USD ($)")
        choose("Appearance", "Light")
        shot("settings-B-light")
        choose("Appearance", "System")
        shot("settings-C-system")
        app.swipeDown()
        press("Saved splits (1)")
        XCTAssertTrue(app.staticTexts["Total: ₱1,000.00"].waitForExistence(timeout: 5))
        shot("settings-D-saved")
    }
}
