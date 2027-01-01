import SwiftUI
import XCTest
@testable import TipPool

final class EmployeeNameTests: XCTestCase {
    func testKeepsRealNames() {
        for name in ["Ana", "José", "Zoë Nuñez", "O'Brien", "O’Brien", "Anne-Marie", "Sam Jr.", "J.R. Cruz", "Mary-Ann O'Brien", "李明", "Мария"] {
            XCTAssertEqual(InputParser.nameOnly(name), name)
        }
    }

    func testRemovesNumbersAndSymbols() {
        XCTAssertEqual(InputParser.nameOnly("An4a"), "Ana")
        XCTAssertEqual(InputParser.nameOnly("12345"), "")
        XCTAssertEqual(InputParser.nameOnly("@B#e$n!_"), "Ben")
        XCTAssertEqual(InputParser.nameOnly("Ana😀🅰️1️⃣"), "Ana")
    }

    func testLimitsMarksAndSpaces() {
        XCTAssertEqual(InputParser.nameOnly("...."), "")
        XCTAssertEqual(InputParser.nameOnly("  -Ana"), "Ana")
        XCTAssertEqual(InputParser.nameOnly("Ana...."), "Ana.")
        XCTAssertEqual(InputParser.nameOnly("Ana-'.-"), "Ana-")
        XCTAssertEqual(InputParser.nameOnly("Ana . . ."), "Ana ")
        XCTAssertEqual(InputParser.nameOnly("Ana   Cruz"), "Ana Cruz")
    }

    /// Types into the real name box, to check the removed characters also leave the screen.
    @MainActor
    func testNameBoxDropsNumbersWhileTyping() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: EmployeeEditor(model: TipPoolModel(), team: TeamStore(), entry: EmployeeEntry()))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await Task.sleep(for: .seconds(1))

        let nameBox = try XCTUnwrap(findNameBox(in: window))
        XCTAssertTrue(nameBox.becomeFirstResponder())

        for (typed, shown) in [("7", ""), (".", ""), (".", ""), ("J", "J"), ("4", "J"), ("5", "J"), ("o", "Jo"), ("@", "Jo"), ("sé 99!", "José "), ("R.", "José R."), (".", "José R."), (".", "José R.")] {
            nameBox.insertText(typed)
            try await Task.sleep(for: .milliseconds(300))
            XCTAssertEqual(nameBox.text, shown)
        }
    }

    @MainActor
    private func findNameBox(in view: UIView) -> UITextField? {
        if let box = view as? UITextField, box.textContentType == .name { return box }
        return view.subviews.lazy.compactMap { self.findNameBox(in: $0) }.first
    }
}
