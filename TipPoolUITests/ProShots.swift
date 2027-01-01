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

    func turnOn(_ role: String) {
        app.switches[role].firstMatch.switches.firstMatch.tap(); sleep(1)
    }

    func testTipOut() {
        launch([])
        shot("01-main")
        type("Total pooled tips", "862.50"); done()
        row("Shift Start").tap(); sleep(1); press("Set"); sleep(1)

        row("Tip Out").tap(); sleep(1); shot("02-tip-out-off")
        type("Food sales", "2400"); done()
        type("Liquor sales", "900"); done()
        turnOn("Bussers")
        press("Save"); sleep(1); shot("03-blank-message")
        app.alerts.buttons["OK"].firstMatch.tap(); sleep(1)
        type("Bussers percentage", "3"); done()
        turnOn("Bartender")
        type("Bartender percentage", "5"); done()
        sleep(1); shot("04-tip-out")
        row("Bartender is based on").tap(); sleep(1); shot("05-based-on")
        press("% of liquor sales"); sleep(1)
        press("Save"); sleep(1)

        for (button, name, role, end) in [
            ("Edit Employee 1", "Maya", "", "1:00?AM"),
            ("Edit Employee 2", "Jordan", "", "10:30?PM"),
            ("Add employee", "Cleo", "Tip out: Bussers", "11:00?PM"),
            ("Add employee", "Dan", "Tip out: Bussers", "10:30?PM"),
        ] {
            press(button); sleep(1)
            type("Employee Name", name + "\n")
            if !role.isEmpty { press("Gets"); sleep(1); press(role); sleep(1) }
            press(end); sleep(1)
            if name == "Cleo" { shot("06-busser") }
            press("Save"); sleep(1)
        }
        top(); shot("07-main")
        app.swipeUp(); sleep(1); shot("08-main-list")
        press("Calculate Tip Split"); sleep(2); shot("09-breakdown")
        app.swipeUp(); sleep(1); shot("10-breakdown-end")
        press("Save Split"); sleep(1); back()
        press("Settings", up: true); sleep(1); row("Saved splits").tap(); sleep(2); shot("11-saved")

        // The percentages are remembered.
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL", "-appearance", "Dark"])
        for _ in 0..<8 where !row("Tip Out").isHittable { app.swipeUp(velocity: .slow) }
        row("Tip Out").tap(); sleep(1); shot("12-large-tip-out")
        app.swipeUp(); sleep(1); shot("13-large-tip-out-2")
    }
}
