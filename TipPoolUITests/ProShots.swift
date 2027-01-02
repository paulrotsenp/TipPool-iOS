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
        app.launchEnvironment["DUMP"] = folder + "/pending.txt"
        launch([])
        let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        press("My Tips"); sleep(1)
        row("Reminder").tap(); sleep(1)
        app.switches["Remind me to log my tips"].firstMatch.switches.firstMatch.tap(); sleep(2)
        let allow = phone.buttons["Allow"].firstMatch
        // A new simulator can show this pop-up very late, sometimes only on the Home Screen.
        for _ in 0..<5 where !allow.exists {
            if allow.waitForExistence(timeout: 40) { break }
            XCUIDevice.shared.press(.home)
            if allow.waitForExistence(timeout: 20) { break }
            app.activate()
        }
        sleep(2); shot("00-permission")
        XCTAssertTrue(allow.exists, "permission pop-up")
        if allow.exists { allow.tap() }
        sleep(2); app.activate(); sleep(1)
        sleep(1)

        // Tap one reminder while the app is in the background, and one after it was closed.
        for isClosed in [false, true] {
            app.datePickers.firstMatch.buttons.firstMatch.tap(); sleep(1)
            let soon = Date().addingTimeInterval(200)
            let parts = DateFormatter(); parts.locale = Locale(identifier: "en_US")
            for (index, format) in ["h", "mm", "a"].enumerated() {
                parts.dateFormat = format
                app.pickerWheels.element(boundBy: index).adjust(toPickerWheelValue: parts.string(from: soon))
            }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap(); sleep(3)
            shot(isClosed ? "04-set-again" : "01-reminder-set")
            if !isClosed { back(); back() }
            XCUIDevice.shared.press(.home)

            let notice = phone.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Log your tips")).firstMatch
            // The banner is short, so look in Notification Center when it was missed.
            let sawBanner = notice.waitForExistence(timeout: 250)
            if !sawBanner {
                phone.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.0)).press(forDuration: 0.1, thenDragTo: phone.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.9)))
                sleep(3)
            }
            XCTAssertTrue(notice.exists, "reminder, closed \(isClosed)")
            let log = folder + "/found.txt"
            let old = (try? String(contentsOfFile: log, encoding: .utf8)) ?? ""
            try? (old + "\(Date()) closed \(isClosed) banner \(sawBanner) found \(notice.exists)\n").write(toFile: log, atomically: true, encoding: .utf8)
            shot(isClosed ? "05-notice-closed" : "02-notice")
            for _ in 0..<4 where app.state != .runningForeground {
                if notice.exists { notice.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
                _ = app.wait(for: .runningForeground, timeout: 15)
            }
            sleep(6); shot(isClosed ? "06-opened" : "03-opened")
            XCTAssertTrue(app.textFields["Took home"].waitForExistence(timeout: 10), "My Tips, closed \(isClosed)")
            XCTAssertFalse(app.switches["Remind me to log my tips"].exists)
            if !app.textFields["Took home"].exists { app.activate(); sleep(2) }
            if !isClosed, app.textFields["Took home"].exists { row("Reminder").tap(); sleep(1) }
        }
        type("Took home", "55.25"); done()
        app.buttons["Add to My Tips"].firstMatch.tap(); sleep(1); shot("07-added")
    }
}
