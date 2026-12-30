import XCTest
@testable import TipPool

final class TipPoolTests: XCTestCase {
    private func worker(_ hours: Int, _ minutes: Int = 0) -> Employee {
        Employee(name: "A", hours: hours, minutes: minutes)
    }

    func testSplitsByTimeWorked() throws {
        let result = try TipCalculator.distribute(totalCents: 10_000, among: [worker(6), worker(4)])
        XCTAssertEqual(result.payouts.map(\.cents), [6_000, 4_000])
        XCTAssertEqual(result.payouts.map(\.percentHundredths), [6_000, 4_000])
        XCTAssertEqual(result.centsPerHour, 1_000)
    }

    func testLeftoverPenniesAreAllHandedOut() throws {
        let result = try TipCalculator.distribute(totalCents: 10_000, among: [worker(1), worker(1), worker(1)])
        XCTAssertEqual(result.payouts.map(\.cents), [3_334, 3_333, 3_333])
    }

    func testSomeoneWithNoHoursGetsNothing() throws {
        let result = try TipCalculator.distribute(totalCents: 101, among: [worker(0), worker(1), worker(1)])
        XCTAssertEqual(result.payouts.map(\.cents), [0, 51, 50])
    }

    func testZeroTips() throws {
        let result = try TipCalculator.distribute(totalCents: 0, among: [worker(5)])
        XCTAssertEqual(result.payouts[0].percentHundredths, 0)
    }

    func testRejectsBadInput() {
        func check(_ expected: TipError, line: UInt = #line, _ body: () throws -> Void) {
            XCTAssertThrowsError(try body(), line: line) { XCTAssertEqual($0 as? TipError, expected, line: line) }
        }
        check(.noWorkingTime) { _ = try TipCalculator.distribute(totalCents: 1, among: [worker(0)]) }
        check(.tooManyHours(names: ["A"])) { _ = try TipCalculator.distribute(totalCents: 1, among: [worker(24, 1)]) }
        check(.tooManyHours(names: ["A"])) { _ = try TipCalculator.distribute(totalCents: 1, among: [worker(Int.max)]) }
        check(.invalidWorkingTime) { _ = try TipCalculator.distribute(totalCents: 1, among: [worker(-1)]) }
        check(.invalidWorkingTime) { _ = try TipCalculator.distribute(totalCents: 1, among: [worker(1, 60)]) }
        check(.invalidTipAmount) { _ = try InputParser.cents(from: "1000000.01", decimalSeparator: ".") }
        for text in [".", "abc", "1.2.3", "-5", "1e3", "nan"] {
            check(.invalidNumber) { _ = try InputParser.cents(from: text, decimalSeparator: ".") }
        }
        check(.missingTips) { _ = try InputParser.cents(from: " ", decimalSeparator: ".") }
        for text in ["$", "$25.50", "25.50$"] {
            check(.dollarSign) { _ = try InputParser.cents(from: text, decimalSeparator: ".") }
        }
        check(.invalidWorkingTime) { _ = try InputParser.wholeNumber(from: "1.5") }
    }

    func testReadsAmounts() throws {
        XCTAssertEqual(try InputParser.cents(from: " 250.75 ", decimalSeparator: "."), 25_075)
        XCTAssertEqual(try InputParser.cents(from: ".5", decimalSeparator: "."), 50)
        XCTAssertEqual(try InputParser.cents(from: "5.", decimalSeparator: "."), 500)
        XCTAssertEqual(try InputParser.cents(from: "250,75", decimalSeparator: ","), 25_075)
        XCTAssertEqual(try InputParser.cents(from: "1000000", decimalSeparator: "."), 100_000_000)
        XCTAssertEqual(try InputParser.wholeNumber(from: ""), 0)
        XCTAssertEqual(try InputParser.wholeNumber(from: "٤٠"), 40)
    }

    func testShareMessage() throws {
        let staff = [Employee(name: "Ana", hours: 4, minutes: 40), Employee(name: "Ben", hours: 0, minutes: 5)]
        let result = try TipCalculator.distribute(totalCents: 5_705, among: staff)
        XCTAssertEqual(ResultFormatter.shareMessage(result), """
        TipSera - Tip Distribution

        TOTAL DISTRIBUTED
        $57.05

        Total working time: 4h 45m
        Tips per hour: $12.01

        Employee Payouts

        Ana: $56.05 (4h 40m)
        Ben: $1.00 (0h 5m)
        """)
    }

    func testModelFlow() {
        let model = TipPoolModel()
        XCTAssertEqual(model.employees.count, 2)

        model.setTotalTips("100")
        model.setField(\.hours, of: model.employees[0].id, to: "3")
        model.setField(\.hours, of: model.employees[1].id, to: "1")
        model.setField(\.name, of: model.employees[1].id, to: "  Ben ")
        model.calculate()
        XCTAssertEqual(model.result?.payouts.map(\.employee.name), ["Employee 1", "Ben"])
        XCTAssertEqual(model.result?.payouts.map(\.cents), [7_500, 2_500])

        // Same text again, as a text field does when it loses focus, keeps the results.
        model.setTotalTips("100")
        XCTAssertNotNil(model.result)
        model.setTotalTips("101")
        XCTAssertNil(model.result)

        model.removeEmployee(model.employees[0].id)
        XCTAssertEqual(model.employees.map(\.name), ["  Ben "])
        model.removeEmployee(model.employees[0].id)
        XCTAssertEqual(model.employees.count, 1)
        XCTAssertEqual(model.errorMessage, "At least one employee is required")

        model.reset()
        XCTAssertEqual(model.totalTips, "")
        XCTAssertEqual(model.employees.count, 2)
    }

    func testAddsEmployeeTipsThenSplitsByHours() {
        let model = TipPoolModel()
        model.setTotalTips("5")
        XCTAssertFalse(model.hasEmployeeTips)

        model.setField(\.tips, of: model.employees[0].id, to: "650")
        model.setField(\.tips, of: model.employees[1].id, to: "450")
        model.setField(\.hours, of: model.employees[0].id, to: "6")
        model.setField(\.hours, of: model.employees[1].id, to: "4")
        model.calculate()

        // $650 + $450 = $1,100, used instead of the typed total.
        XCTAssertTrue(model.hasEmployeeTips)
        XCTAssertEqual(model.result?.totalCents, 110_000)
        XCTAssertEqual(model.result?.payouts.map(\.cents), [66_000, 44_000])
    }

    private func fill(_ model: TipPoolModel, _ index: Int, name: String = "", tips: String = "", hours: String = "", minutes: String = "") {
        let id = model.employees[index].id
        model.setField(\.name, of: id, to: name)
        model.setField(\.tips, of: id, to: tips)
        model.setField(\.hours, of: id, to: hours)
        model.setField(\.minutes, of: id, to: minutes)
    }

    func testAsksBeforeCountingEmptyTipsAsZero() {
        let model = TipPoolModel()
        fill(model, 0, name: "Ana", tips: "650", hours: "1")
        fill(model, 1, name: "Ben", hours: "1")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["Ben has no tips typed in, so they count as $0.00."])

        // Going back calculates nothing.
        model.dismissQuestions()
        XCTAssertNil(model.result)

        model.calculate()
        model.confirmQuestions()
        XCTAssertTrue(model.questions.isEmpty)
        XCTAssertEqual(model.result?.payouts.map(\.cents), [32_500, 32_500])

        // Changing an employee's tips clears the old results.
        model.setField(\.tips, of: model.employees[0].id, to: "abc")
        XCTAssertNil(model.result)
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.errorMessage, "Type tips using numbers only, like 25.50.")
    }

    func testAsksForBlankHours() {
        let model = TipPoolModel()
        model.setTotalTips("300")
        fill(model, 0, name: "Ana", hours: "5")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertTrue(model.questions.isEmpty)
        XCTAssertEqual(
            model.errorMessage,
            "Enter the hours of work for Employee 2. If someone didn't work, type 0 or remove them."
        )

        // Minutes alone are enough.
        model.errorMessage = nil
        fill(model, 1, minutes: "30")
        model.calculate()
        XCTAssertNil(model.errorMessage)
        XCTAssertEqual(model.result?.totalCents, 30_000)
    }

    func testAsksBeforePayingNothingForZeroHours() {
        let model = TipPoolModel()
        fill(model, 0, name: "Ana", tips: "60", hours: "4")
        fill(model, 1, name: "Ben", tips: "40", hours: "0")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["Ben worked 0 hours but collected $40.00. They will get $0.00."])

        model.confirmQuestions()
        XCTAssertEqual(model.result?.payouts.map(\.cents), [10_000, 0])

        // Asks again after a change.
        fill(model, 1, name: "Ben", tips: "0", hours: "0")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["Ben worked 0 hours. They will get $0.00.", "Ben collected $0.00 in tips."])

        // Nobody worked, so there is nothing to split.
        fill(model, 0, name: "Ana", tips: "60", hours: "0")
        model.calculate()
        XCTAssertTrue(model.questions.isEmpty)
        XCTAssertEqual(model.errorMessage, TipError.noWorkingTime.message)
    }

    func testAsksBeforeSplittingZeroTips() {
        let model = TipPoolModel()
        model.setTotalTips("0")
        fill(model, 0, hours: "4")
        fill(model, 1, hours: "4")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["The total tips are $0.00, so everyone gets $0.00."])
    }

    func testAsksAboutTheSameNameOnce() {
        let model = TipPoolModel()
        model.addEmployee()
        model.setTotalTips("90")
        for (index, name) in ["Ana", "ana ", "Ana"].enumerated() {
            fill(model, index, name: name, hours: "1")
        }
        model.calculate()
        XCTAssertEqual(model.questions.count, 1)
        model.confirmQuestions()
        XCTAssertEqual(model.result?.payouts.map(\.cents), [3_000, 3_000, 3_000])
    }

    func testOnePersonCanWorkAtMostOneDay() {
        let model = TipPoolModel()
        model.setTotalTips("300")
        fill(model, 0, name: "Ana", hours: "80")
        fill(model, 1, name: "Ben", hours: "24")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.errorMessage, "Check the hours for Ana. One person can't work more than 24 hours in a day.")

        model.errorMessage = nil
        fill(model, 0, name: "Ana", hours: "24", minutes: "0")
        model.calculate()
        XCTAssertNil(model.errorMessage)
        XCTAssertEqual(model.result?.payouts.map(\.cents), [15_000, 15_000])
    }

    func testExplainsDecimalHours() {
        XCTAssertThrowsError(try InputParser.hours(from: "7.5")) {
            XCTAssertEqual(($0 as? TipError)?.message, "Type 7.5 hours as 7 hours and 30 minutes.")
        }
        XCTAssertThrowsError(try InputParser.hours(from: ".")) {
            XCTAssertEqual($0 as? TipError, .invalidWorkingTime)
        }
        XCTAssertEqual(try InputParser.hours(from: " 7 "), 7)
    }

    func testKnowsWhenThereIsSomethingToClear() {
        let model = TipPoolModel()
        XCTAssertFalse(model.hasInput)
        fill(model, 1, minutes: "5")
        XCTAssertTrue(model.hasInput)
        model.reset()
        XCTAssertFalse(model.hasInput)
    }

    func testExplainsTheDollarSign() {
        let model = TipPoolModel()
        model.setField(\.tips, of: model.employees[0].id, to: "$60")
        model.setField(\.hours, of: model.employees[0].id, to: "4")
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.errorMessage, "Leave out the $ sign. Type only the number, like 25.50.")
    }
}
