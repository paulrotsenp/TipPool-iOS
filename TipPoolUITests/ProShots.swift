import XCTest

final class ProShots: XCTestCase {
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
        let button = app.buttons.matching(NSPredicate(format: "label LIKE %@", label)).firstMatch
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

    func row(_ start: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    func back() { app.navigationBars.buttons.firstMatch.tap(); sleep(1) }

    func launch(_ arguments: [String]) {
        app.terminate()
        app.launchArguments = arguments
        app.launch()
        sleep(1)
    }

    func testTipOut() {
        launch([])
        shot("01-main")
        type("Total pooled tips", "862.50"); done()
        row("Shift Start").tap(); sleep(1); press("Set"); sleep(1)
        for (number, name, end) in [("1", "Maya", "1:00?AM"), ("2", "Jordan", "10:30?PM")] {
            press("Edit Employee " + number); sleep(1)
            type("Employee Name", name + "\n")
            press(end); sleep(1)
            press("Save"); sleep(1)
        }
        top()
        row("Tip Out").tap(); sleep(1); shot("02-tip-out-off")
        app.switches["Bussers"].firstMatch.switches.firstMatch.tap(); sleep(1)
        type("Bussers percentage", "3")
        app.switches["Bartender"].firstMatch.switches.firstMatch.tap(); sleep(1)
        press("Save"); sleep(1); shot("03-blank-message")
        app.alerts.buttons["OK"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label == %@", "$")).element(boundBy: 1).tap()
        type("Bartender amount", "40"); sleep(1)
        shot("04-tip-out")
        press("Save"); sleep(1); top(); shot("05-main-tip-out")
        press("Calculate Tip Split"); sleep(2); shot("06-breakdown")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "$796.62")).firstMatch.exists)
        press("Save Split"); sleep(1); app.swipeDown(); back()
        press("Settings", up: true); sleep(1); row("Saved splits").tap(); sleep(2); shot("07-saved")

        // The tip out is remembered.
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL", "-appearance", "Dark"])
        for _ in 0..<8 where !row("Tip Out").isHittable { app.swipeUp(velocity: .slow) }
        shot("08-large-main")
        row("Tip Out").tap(); sleep(1); shot("09-large-tip-out")
    }
}
