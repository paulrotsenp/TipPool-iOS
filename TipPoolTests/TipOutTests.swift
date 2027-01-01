import XCTest
@testable import TipPool

final class TipOutTests: XCTestCase {
    private let staff = [Employee(name: "Ana", hours: 6, minutes: 0), Employee(name: "Ben", hours: 4, minutes: 0)]

    private func makeModel(_ roles: [TipOutRole], tips: String = "200") -> TipPoolModel {
        let model = TipPoolModel()
        model.setTotalTips(tips)
        model.setTipOutRoles(roles)
        for (index, hours) in ["6", "4"].enumerated() {
            var entry = model.employees[index]
            entry.name = ["Ana", "Ben"][index]
            entry.hours = hours
            model.save(entry)
        }
        return model
    }

    func testTipOutComesBeforeTheSplit() {
        let model = makeModel([
            TipOutRole(name: "Bussers", value: 300, isOn: true), // 3%
            TipOutRole(name: "Bartender", kind: .amount, value: 1_400, isOn: true), // $14
            TipOutRole(name: "Host", value: 5_000, isOn: false),
        ])
        XCTAssertEqual(model.tipOutSummary, "$20.00")
        model.calculate()

        let result = model.result
        XCTAssertEqual(result?.totalCents, 20_000)
        XCTAssertEqual(result?.tipOuts, [TipOut(name: "Bussers", cents: 600), TipOut(name: "Bartender", cents: 1_400)])
        XCTAssertEqual(result?.splitCents, 18_000)
        XCTAssertEqual(result?.payouts.map(\.cents), [10_800, 7_200])
        XCTAssertEqual(result?.payouts.map(\.percentHundredths), [6_000, 4_000])
        XCTAssertEqual(result?.centsPerHour, 1_800)
    }

    func testEveryCentIsPaidOut() throws {
        let roles = [TipOutRole(name: "Bussers", value: 333, isOn: true), TipOutRole(name: "Host", value: 125, isOn: true)]
        for total in [0, 1, 99, 10_001, 86_253] {
            let tipOuts = roles.map { TipOut(name: $0.name, cents: $0.cents(from: total)) }
            let result = try TipCalculator.distribute(totalCents: total, among: staff, tipOuts: tipOuts)
            XCTAssertEqual(result.payouts.reduce(0) { $0 + $1.cents } + tipOuts.reduce(0) { $0 + $1.cents }, total)
        }
    }

    func testRoundsToTheNearestCent() {
        // 3% of $862.50 is $25.875.
        XCTAssertEqual(TipOutRole(name: "Bussers", value: 300).cents(from: 86_250), 2_588)
    }

    func testTipOutCannotBeMoreThanTheTips() {
        let model = makeModel([TipOutRole(name: "Host", kind: .amount, value: 20_001, isOn: true)])
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.errorMessage, TipError.tipOutTooLarge.message)
    }

    func testAsksWhenNothingIsLeft() {
        let model = makeModel([TipOutRole(name: "Host", value: 10_000, isOn: true)])
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["The tip out takes all the tips, so nothing is left to split."])
        model.confirmQuestions()
        XCTAssertEqual(model.result?.payouts.map(\.cents), [0, 0])
    }

    func testSummaryWithoutATotal() {
        let roles = [TipOutRole(name: "Bussers", value: 300, isOn: true), TipOutRole(name: "Host", value: 100)]
        XCTAssertEqual(makeModel(roles, tips: "").tipOutSummary, "Bussers")
        XCTAssertEqual(makeModel([], tips: "").tipOutSummary, "None")
    }

    func testTipOutIsRememberedForNextTime() {
        let fileURL = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let store = TipOutStore(fileURL: fileURL)
        XCTAssertEqual(store.roles.map(\.name), ["Bussers", "Bartender", "Host"])
        XCTAssertFalse(store.roles.contains(where: \.isOn))

        var roles = store.roles
        roles[0].value = 250
        roles[0].isOn = true
        roles.removeLast()
        store.save(roles)
        XCTAssertEqual(TipOutStore(fileURL: fileURL).roles, roles)
    }

    func testSharedMessageListsTheTipOut() throws {
        let result = try TipCalculator.distribute(
            totalCents: 20_000, among: staff, tipOuts: [TipOut(name: "Bussers", cents: 2_000)]
        )
        XCTAssertEqual(ResultFormatter.shareMessage(result), """
        TipSera - Tip Distribution

        TOTAL DISTRIBUTED
        $200.00

        Total working time: 10h 00m
        Tips per hour: $18.00

        Tip Out

        Bussers: $20.00

        Left to split: $180.00

        Employee Payouts

        Ana: $108.00 (6h 00m)
        Ben: $72.00 (4h 00m)
        """)
    }

    func testSplitsSavedBeforeTipOutsStillOpen() throws {
        let old = #"{"totalCents":100,"totalMinutes":60,"centsPerHour":100,"payouts":[],"currency":"USD"}"#
        XCTAssertEqual(try JSONDecoder().decode(TipDistribution.self, from: Data(old.utf8)).tipOuts, [])

        let result = try TipCalculator.distribute(totalCents: 500, among: staff, tipOuts: [TipOut(name: "Host", cents: 100)])
        XCTAssertEqual(try JSONDecoder().decode(TipDistribution.self, from: JSONEncoder().encode(result)), result)
    }

    func testNumbersAreShownTheWayTheyWereTyped() {
        for (value, text) in [(300, "3"), (250, "2.5"), (5_025, "50.25"), (105, "1.05")] {
            XCTAssertEqual(InputParser.text(fromHundredths: value, decimalSeparator: "."), text)
        }
        XCTAssertEqual(InputParser.text(fromHundredths: 250, decimalSeparator: ","), "2,5")
    }
}
