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

    func addShift(_ name: String) {
        let now = Date()
        let hour = Calendar.current.component(.hour, from: now)
        let day = hour < 5 ? now.addingTimeInterval(-6 * 3600) : now
        press("Add shift on " + day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
        let field = app.textFields["New name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText(name + "\n")
        row("Start").tap(); sleep(1)
        press("Set"); sleep(1)
        shot("08-shift-\(name)")
        press("Save"); sleep(1)
    }

    func testPro() {
        launch([])
        shot("01-free-main")
        press("Settings", up: true); sleep(1); shot("02-free-settings")
        press("Get TipSera Pro"); sleep(6); shot("03-paywall")

        launch(["-unlockPro"])
        press("Settings", up: true); sleep(1); shot("04-pro-settings")
        press("Split rules"); sleep(1)
        addRole("Server", "10"); addRole("Busser", "5")
        press("Points"); sleep(1); shot("06-rules")
        press("Percentages"); sleep(1); shot("07-rules-percent")
        press("Points"); back()
        press("Shift schedule"); sleep(1)
        addShift("Maya"); addShift("Jordan")
        shot("09-schedule"); back(); back()

        type("Total pooled tips", "862.50"); done()
        shot("10-main-schedule")
        press("Add 2 from the schedule"); sleep(1)
        for (name, role, end) in [("Maya", "Server", "1:00?AM"), ("Jordan", "Busser", "10:30?PM")] {
            press("Edit " + name); sleep(1)
            press("Role"); sleep(1); press(role); sleep(1)
            press(end); sleep(1)
            if name == "Maya" { shot("11-editor") }
            press("Save"); sleep(1)
        }
        top(); shot("12-main-filled")
        press("Calculate Tip Split"); sleep(2); shot("13-breakdown")
        press("Save Split"); sleep(1); back()
        press("Settings", up: true); sleep(1)
        press("Payday report"); sleep(2); shot("14-payday")
        press("Share PDF"); sleep(4); shot("15-share")

        launch(["-unlockPro", "-appearance", "Dark"])
        press("Settings", up: true); press("Payday report"); sleep(2); shot("16-payday-dark"); back()
        press("Shift schedule"); sleep(2); shot("17-schedule-dark"); back()
        press("Split rules"); sleep(2); shot("18-rules-dark")
    }
}
