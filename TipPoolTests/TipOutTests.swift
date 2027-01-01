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

    private func role(_ name: String, _ kind: TipOutKind, _ value: Int, isOn: Bool = true) -> TipOutRole {
        TipOutRole(name: name, kind: kind, value: value, isOn: isOn)
    }

    func testTipOutComesBeforeTheSplit() {
        let model = makeModel([
            role("Bussers", .foodSales, 100), // 1%
            role("Bartender", .liquorSales, 250), // 2.5%
            role("Host", .amount, 500), // $5
            role("Barback", .tips, 5_000, isOn: false),
        ])
        XCTAssertEqual(model.tipOutSummary, "Bussers, Bartender, Host")
        model.setSales(food: "500", liquor: "400")
        XCTAssertEqual(model.tipOutSummary, "$20.00")
        model.calculate()

        let result = model.result
        XCTAssertEqual(result?.totalCents, 20_000)
        XCTAssertEqual(result?.tipOuts.map(\.name), ["Bussers", "Bartender", "Host"])
        XCTAssertEqual(result?.tipOuts.map(\.cents), [500, 1_000, 500])
        XCTAssertEqual(result?.splitCents, 18_000)
        XCTAssertEqual(result?.payouts.map(\.cents), [10_800, 7_200])
        XCTAssertEqual(result?.payouts.map(\.percentHundredths), [6_000, 4_000])
        XCTAssertEqual(result?.centsPerHour, 1_800)
    }

    func testEachKindOfTipOut() throws {
        let amounts = ShiftAmounts(tips: 20_000, foodSales: 100_000, liquorSales: 50_000)
        XCTAssertEqual(try TipOutKind.allCases.map { try role("A", $0, 200).cents(from: amounts) }, [2_000, 1_000, 3_000, 400, 200])

        // 3% of $862.50 is $25.875.
        XCTAssertEqual(try role("A", .tips, 300).cents(from: ShiftAmounts(tips: 86_250)), 2_588)
    }

    func testTwoBussersShareByHours() {
        let bussers = role("Bussers", .foodSales, 300)
        let model = makeModel([bussers])
        model.setSales(food: "1000", liquor: "")
        model.addEmployees([
            TeamMember(name: "Cleo", tipOutRoleID: bussers.id),
            TeamMember(name: "Dan", tipOutRoleID: bussers.id),
        ])
        for (index, hours) in [(2, "5"), (3, "4")] {
            var entry = model.employees[index]
            entry.hours = hours
            model.save(entry)
        }
        XCTAssertEqual(model.details(of: model.employees[2]), "Bussers · 5h 00m")

        model.calculate()
        XCTAssertEqual(model.result?.tipOuts, [TipOut(name: "Bussers", cents: 3_000, people: [
            TipOut.Share(name: "Cleo", minutes: 300, cents: 1_667),
            TipOut.Share(name: "Dan", minutes: 240, cents: 1_333),
        ])])

        // Bussers don't get a share of the rest too.
        XCTAssertEqual(model.result?.payouts.map(\.employee.name), ["Ana", "Ben"])
        XCTAssertEqual(model.result?.payouts.map(\.cents), [10_200, 6_800])
        XCTAssertEqual(model.result?.totalMinutes, 600)
    }

    func testTipOutErrors() {
        let bussers = role("Bussers", .foodSales, 300)
        let model = makeModel([bussers])

        func check(_ expected: TipError, line: UInt = #line) {
            model.errorMessage = nil
            model.calculate()
            XCTAssertNil(model.result, line: line)
            XCTAssertEqual(model.errorMessage, expected.message, line: line)
        }

        check(.missingSales(kind: "food", role: "Bussers"))
        model.setSales(food: "10000", liquor: "")
        check(.tipOutTooLarge(tipOut: "$300.00", tips: "$200.00"))

        model.setSales(food: "1000", liquor: "")
        model.addEmployees([TeamMember(name: "Cleo", tipOutRoleID: bussers.id)])
        check(.missingHours(names: ["Cleo"]))
        var cleo = model.employees[2]
        cleo.hours = "0"
        model.save(cleo)
        check(.noTipOutHours(role: "Bussers"))

        // Cleo would get nothing if the role were ignored.
        model.setTipOutRoles([TipOutRole(id: bussers.id, name: "Bussers", kind: .foodSales, value: 300)])
        check(.tipOutIsOff(name: "Cleo"))
    }

    func testEveryCentIsPaidOut() throws {
        for total in [0, 1, 99, 10_001, 86_253] {
            let cents = try role("Bussers", .tips, 333).cents(from: ShiftAmounts(tips: total))
            let result = try TipCalculator.distribute(totalCents: total, among: staff, tipOuts: [TipOut(name: "Bussers", cents: cents)])
            XCTAssertEqual(result.payouts.reduce(cents) { $0 + $1.cents }, total)
            XCTAssertEqual(TipCalculator.share(cents, byMinutes: [301, 244, 60]).reduce(0, +), cents)
        }
    }

    func testAsksWhenNothingIsLeft() {
        let model = makeModel([role("Host", .tips, 10_000)])
        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["The tip out takes all the tips, so nothing is left to split."])
        model.confirmQuestions()
        XCTAssertEqual(model.result?.payouts.map(\.cents), [0, 0])
    }

    func testResetClearsTheSalesAndKeepsThePercentages() {
        let model = makeModel([role("Bussers", .foodSales, 300)])
        model.setSales(food: "1000", liquor: "500")
        model.reset()
        XCTAssertFalse(model.hasInput)
        XCTAssertEqual(model.tipOutRoles.count, 1)
        XCTAssertEqual(makeModel([]).tipOutSummary, "None")
    }

    func testSavedNamesRememberTheTipOut() {
        let fileURL = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let id = UUID()

        let team = TeamStore(fileURL: fileURL)
        team.add("Cleo")
        team.add("cleo", tipOutRoleID: id)
        XCTAssertEqual(TeamStore(fileURL: fileURL).members, [TeamMember(name: "Cleo", tipOutRoleID: id)])

        // Cleo worked as a server this time.
        team.add("Cleo")
        XCTAssertEqual(TeamStore(fileURL: fileURL).members, [TeamMember(name: "Cleo")])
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
            totalCents: 20_000, among: staff, tipOuts: [TipOut(
                name: "Bussers", cents: 2_000, people: [TipOut.Share(name: "Cleo", minutes: 300, cents: 2_000)]
            )]
        )
        XCTAssertEqual(ResultFormatter.shareMessage(result), """
        TipSera - Tip Distribution

        TOTAL DISTRIBUTED
        $200.00

        Total working time: 10h 00m
        Tips per hour: $18.00

        Tip Out

        Bussers: $20.00
        - Cleo: $20.00 (5h 00m)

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
