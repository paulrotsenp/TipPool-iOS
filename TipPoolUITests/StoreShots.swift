import XCTest

final class StoreShots: XCTestCase {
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

    func choose(_ setting: String, _ choice: String) {
        press(setting)
        let item = app.buttons[choice].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), choice)
        item.tap()
    }

    func testStore() {
        app.launch()
        type("Total pooled tips", "862.50"); done()
        person("Edit Employee 1", "Maya", "6", "30")
        person("Edit Employee 2", "Jordan", "5")
        person("Add employee", "Sam", "7", "15")
        top(); sleep(3)
        shot("main")
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["All tips accounted for"].waitForExistence(timeout: 5))
        sleep(3)
        shot("breakdown")
        press("Save Split")
        press("Start New Calculation")
        answer("Clear everything?", "Clear", "x-clear")
        press("Individual Tips")
        person("Edit Employee 1", "Maya", tips: "342.50", "6", "30")
        person("Edit Employee 2", "Jordan", tips: "198", "5")
        person("Add employee", "Sam", tips: "286.25", "7", "15")
        top(); sleep(3)
        shot("individual")
        press("Settings", up: true)
        sleep(3)
        shot("settings")
        choose("Appearance", "Dark")
        sleep(2)
        shot("settings-dark")
        app.navigationBars.buttons.firstMatch.tap()
        press("Calculate Tip Split")
        XCTAssertTrue(app.staticTexts["All tips accounted for"].waitForExistence(timeout: 5))
        sleep(3)
        shot("breakdown-dark")
    }
}
