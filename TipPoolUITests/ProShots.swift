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

    func testMyTips() {
        launch([])
        let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        shot("01-main")
        press("My Tips"); sleep(1); shot("02-empty")

        // The reminder, set a few minutes from now.
        row("Reminder").tap(); sleep(1); shot("03-reminder-off")
        app.switches["Remind me to log my tips"].firstMatch.switches.firstMatch.tap(); sleep(2)
        let allow = phone.buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 120) { shot("04-permission"); allow.tap() }
        sleep(1); shot("05-reminder-on")
        app.datePickers.firstMatch.buttons.firstMatch.tap(); sleep(1); shot("06-time")
        let soon = Date().addingTimeInterval(240)
        let parts = DateFormatter(); parts.locale = Locale(identifier: "en_US")
        for (index, format) in ["h", "mm", "a"].enumerated() {
            parts.dateFormat = format
            let wheel = app.pickerWheels.element(boundBy: index)
            XCTAssertTrue(wheel.exists, format)
            if wheel.exists { wheel.adjust(toPickerWheelValue: parts.string(from: soon)) }
        }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap(); sleep(1)
        shot("07-reminder-set")
        let notice = phone.otherElements.matching(NSPredicate(format: "label CONTAINS[c] %@", "Log your tips")).firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 330), "reminder shows up")
        shot("08-notice")
        if notice.exists { notice.tap() }
        sleep(2); shot("09-after-tap")
        if app.navigationBars.buttons.firstMatch.exists, !app.textFields["Took home"].exists { back() }

        // Type an amount.
        type("Took home", "55.25"); done(); shot("10-typed")
        app.buttons["Add to My Tips"].firstMatch.tap(); sleep(1); shot("11-added")
        back()

        // Save a share from a split.
        type("Total pooled tips", "862.50"); done()
        person("Edit Employee 1", "Maya", "9")
        person("Edit Employee 2", "Jordan", "6", "30")
        press("Calculate Tip Split"); sleep(2)
        press("Add to My Tips"); sleep(1); shot("12-who")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Maya ·")).firstMatch.tap(); sleep(1)
        shot("13-already")
        app.alerts.buttons["Add Another"].firstMatch.tap(); sleep(1); shot("14-added-share")
        back(); top(); press("My Tips", up: true); sleep(1); shot("15-month")

        // Saved after a restart, in dark mode with large text.
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL", "-appearance", "Dark"])
        shot("16-large-main")
        press("My Tips"); sleep(1); shot("17-large")
        app.swipeUp(); sleep(1); shot("18-large-list")
        app.swipeDown(); row("Reminder").tap(); sleep(1); shot("19-large-reminder")
    }
}
