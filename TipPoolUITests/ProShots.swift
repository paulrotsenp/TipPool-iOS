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

    func addRole(_ name: String, _ points: String) {
        press("Add role")
        let field = box("Role name")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText(name + "\n")
        row("Points per hour").tap(); sleep(1)
        press(points); sleep(1)
        if name == "Server" { shot("05-role") }
        press("Save"); sleep(1)
    }

    func testRulesAndReport() {
        launch([])
        press("Settings", up: true); sleep(1); shot("01-settings")
        press("Split rules"); sleep(1); shot("02-rules-empty")
        addRole("Server", "10"); addRole("Busser", "5")
        press("Percentages"); sleep(1); shot("06-rules-percent")
        press("Points"); sleep(1); shot("07-rules")
        back(); back()

        type("Total pooled tips", "862.50"); done()
        row("Shift Start").tap(); sleep(1); press("Set"); sleep(1)
        for (number, name, role, end) in [("1", "Maya", "Server", "1:00?AM"), ("2", "Jordan", "Busser", "10:30?PM")] {
            press("Edit Employee " + number); sleep(1)
            type("Employee Name", name + "\n")
            press("Role"); sleep(1); press(role); sleep(1)
            press(end); sleep(1)
            if name == "Maya" { shot("08-editor") }
            press("Save"); sleep(1)
        }
        top(); shot("09-main")
        press("Calculate Tip Split"); sleep(2); shot("10-breakdown")
        press("Save Split"); sleep(1); back()
        press("Settings", up: true); sleep(1)
        press("Tip report"); sleep(2); shot("11-report")
        press("Share PDF"); sleep(4); shot("12-share")

        launch(["-appearance", "Dark"])
        press("Settings", up: true); press("Tip report"); sleep(2); shot("13-report-dark"); back()
        press("Split rules"); sleep(2); shot("14-rules-dark")
    }
}
