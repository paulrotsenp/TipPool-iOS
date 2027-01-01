import XCTest
@testable import TipPool

final class ProTests: XCTestCase {
    private let server = Role(name: "Server", points: 10, percent: 70)
    private let busser = Role(name: "Busser", points: 5, percent: 20)
    private let host = Role(name: "Host", points: 0, percent: 10)
    private let friday = ShiftDay(date: Date(timeIntervalSince1970: 1_767_960_000)) // January 9, 2026

    private func makeFile() -> URL {
        let fileURL = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        addTeardownBlock { try? FileManager.default.removeItem(at: fileURL) }
        return fileURL
    }

    private func worker(_ name: String, _ hours: Int, _ minutes: Int = 0) -> Employee {
        Employee(name: name, hours: hours, minutes: minutes)
    }

    private func date(_ day: Int, hour: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 1, day: day, hour: hour))!
    }

    private func split(_ day: Int, hour: Int = 23, cents: Int, _ staff: [Employee], _ currency: Currency = .usd) throws -> SavedSplit {
        let result = try TipCalculator.distribute(totalCents: cents, among: staff, currency: currency)
        return SavedSplit(id: UUID(), date: date(day, hour: hour), result: result)
    }

    // MARK: - Split rules

    private func cents(_ total: Int, _ method: SplitMethod, _ staff: [Employee], _ roles: [Role?]) throws -> [Int] {
        try TipCalculator.distribute(totalCents: total, among: staff, method: method, roles: roles).payouts.map(\.cents)
    }

    func testPointsCountDouble() throws {
        let staff = [worker("Ana", 6), worker("Ben", 6)]
        XCTAssertEqual(try cents(9_000, .points, staff, [server, busser]), [6_000, 3_000])
        XCTAssertEqual(try cents(9_000, .hours, staff, [server, busser]), [4_500, 4_500])
    }

    func testPercentagesSplitEachPartByHours() throws {
        let staff = [worker("Ana", 6), worker("Cleo", 2), worker("Ben", 5), worker("Dan", 4)]
        let roles = [server, server, busser, host]
        XCTAssertEqual(try cents(10_000, .percentages, staff, roles), [5_250, 1_750, 2_000, 1_000])

        // Nobody worked as a host, so the other roles share that part.
        XCTAssertEqual(try cents(9_000, .percentages, Array(staff.prefix(3)), Array(roles.prefix(3))), [5_250, 1_750, 2_000])
    }

    func testEveryCentIsPaidOut() throws {
        let staff = [worker("Ana", 6, 7), worker("Ben", 3, 11), worker("Cleo", 5, 59), worker("Dan", 1)]
        for total in [1, 2, 99, 10_001, 86_253] {
            for method in SplitMethod.allCases {
                let shares = try cents(total, method, staff, [server, busser, server, host])
                XCTAssertEqual(shares.reduce(0, +), total)
                XCTAssertTrue(shares.allSatisfy { $0 >= 0 })
            }
        }
    }

    func testEveryoneWhoWorkedNeedsARole() {
        let staff = [worker("Ana", 6), worker("Ben", 5), worker("Cleo", 0)]
        XCTAssertThrowsError(try cents(100, .points, staff, [server, nil, nil])) {
            XCTAssertEqual($0 as? TipError, .missingRoles(names: ["Ben"]))
        }
        XCTAssertThrowsError(try cents(100, .points, [worker("Dan", 4)], [host])) {
            XCTAssertEqual($0 as? TipError, .noShares)
        }
    }

    func testModelUsesTheRules() {
        let model = TipPoolModel()
        model.setRules(SplitRules(method: .percentages, roles: [server, busser]))
        model.setTotalTips("90")
        model.addEmployees([TeamMember(name: "Ana", roleID: server.id), TeamMember(name: "Ben", roleID: busser.id)])
        for var entry in model.employees {
            entry.hours = "5"
            model.save(entry)
        }

        model.calculate()
        XCTAssertEqual(model.errorMessage, TipError.rolePercentages(total: 90).message)

        model.setRules(SplitRules(method: .points, roles: [server, busser]))
        model.calculate()
        XCTAssertEqual(model.result?.payouts.map(\.cents), [6_000, 3_000])
        XCTAssertEqual(model.result?.payouts.map(\.employee.role), ["Server", "Busser"])
        XCTAssertEqual(model.details(of: model.employees[0]), "Server · 5h 00m")

        // Without Pro there are no rules, and the split is by hours again.
        model.setRules(SplitRules())
        XCTAssertNil(model.result)
        model.calculate()
        XCTAssertEqual(model.result?.payouts.map(\.cents), [4_500, 4_500])
    }

    func testAsksBeforePayingAManager() {
        let model = TipPoolModel()
        let manager = Role(name: "Shift lead", isManager: true)
        model.setRules(SplitRules(roles: [manager]))
        model.removeEmployee(model.employees[1].id)
        model.setTotalTips("50")
        model.addEmployees([TeamMember(name: "Ana", roleID: manager.id)])
        var ana = model.employees[0]
        ana.hours = "5"
        model.save(ana)

        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions.count, 1)
        XCTAssertTrue(model.questions[0].hasPrefix("Ana is a manager."))
    }

    func testRulesSurviveRestart() {
        let fileURL = makeFile()
        let store = RulesStore(fileURL: fileURL)
        store.saveRole(server)
        store.setMethod(.points)
        XCTAssertTrue(store.isNameTaken("server", by: busser))
        XCTAssertFalse(store.isNameTaken("server", by: server))
        XCTAssertEqual(RulesStore(fileURL: fileURL).rules, SplitRules(method: .points, roles: [server]))

        // Without roles, only hours can count.
        store.deleteRole(server)
        XCTAssertEqual(RulesStore(fileURL: fileURL).rules, SplitRules())
    }

    func testNamesSavedBeforeRolesStillOpen() throws {
        let fileURL = makeFile()
        try Data(#"[{"name":"Ana"}]"#.utf8).write(to: fileURL)
        let team = TeamStore(fileURL: fileURL)
        XCTAssertEqual(team.members, [TeamMember(name: "Ana")])

        // The role is remembered, also when the name is used again without one.
        team.add("ana", roleID: server.id)
        team.add("Ana")
        XCTAssertEqual(TeamStore(fileURL: fileURL).members, [TeamMember(name: "Ana", roleID: server.id)])
    }

    func testSplitsSavedBeforeRolesStillOpen() throws {
        let old = #"{"name":"Ana","hours":5,"minutes":0}"#
        XCTAssertEqual(try JSONDecoder().decode(Employee.self, from: Data(old.utf8)), worker("Ana", 5))
    }

    // MARK: - Days

    func testAfterMidnightIsStillTheNightBefore() {
        XCTAssertEqual(ShiftDay.working(at: date(10, hour: 1)), ShiftDay(date: date(9, hour: 12)))
        XCTAssertEqual(ShiftDay.working(at: date(10, hour: 5)), ShiftDay(date: date(10, hour: 12)))
        XCTAssertEqual(ShiftDay.working(at: date(1, hour: 1)), ShiftDay(date: date(0, hour: 12)))
    }

    func testAWeekHasSevenDaysInARow() {
        let week = friday.week
        XCTAssertEqual(week.count, 7)
        XCTAssertTrue(week.contains(friday))
        XCTAssertEqual(Calendar.current.component(.weekday, from: week[0].date), Calendar.current.firstWeekday)
        for index in 1..<7 {
            XCTAssertEqual(week[index], week[index - 1].adding(days: 1))
        }
    }

    // MARK: - Payday report

    func testReportAddsUpShifts() throws {
        let reports = PaydayReport.make(from: [
            try split(9, cents: 10_000, [worker("Ana", 6), worker("Ben", 4)]),
            try split(10, cents: 5_000, [worker("ana", 5, 30)]),
            try split(10, cents: 700, [worker("Ben", 2)], .eur),
        ])

        XCTAssertEqual(reports.map(\.currency), [.usd, .eur])
        XCTAssertEqual(reports[0].rows, [
            PaydayRow(name: "Ana", shifts: 2, minutes: 11 * 60 + 30, cents: 11_000),
            PaydayRow(name: "Ben", shifts: 1, minutes: 4 * 60, cents: 4_000),
        ])
        XCTAssertEqual(reports[0].totalCents, 15_000)
        XCTAssertEqual(reports[1].totalCents, 700)

        XCTAssertEqual(PaydayFiles.spreadsheet(reports), """
        Name,Shifts,Hours,Tips,Currency\r
        "Ana",2,11.50,110.00,USD\r
        "Ben",1,4.00,40.00,USD\r
        "Ben",1,2.00,7.00,EUR\r

        """)
    }

    func testReportFiles() throws {
        let staff = (1...60).map { worker("Person" + String(repeating: "x", count: $0), 1) }
        let reports = PaydayReport.make(from: [try split(9, cents: 60_000, staff)])
        let files = try PaydayFiles.write(reports, title: "Test", name: "Payday Test")

        // 60 people don't fit on one page.
        let pdf = try XCTUnwrap(CGPDFDocument(files.pdf as CFURL))
        XCTAssertEqual(pdf.numberOfPages, 3)
        XCTAssertEqual(try String(contentsOf: files.spreadsheet, encoding: .utf8).components(separatedBy: "\r\n").count, 62)
    }

    // MARK: - Schedule

    func testScheduleSurvivesRestartAndMakesAMessage() {
        let fileURL = makeFile()
        let store = ScheduleStore(fileURL: fileURL)
        let late = PlannedShift(name: "Ben", day: friday, start: ShiftTime(hour: 17))
        var early = PlannedShift(name: "Ana", day: friday, start: ShiftTime(hour: 15), end: ShiftTime(hour: 22))
        store.save([late, early])

        early.start = ShiftTime(hour: 16)
        store.save([early])
        XCTAssertEqual(store.shifts(on: friday), [early, late])
        XCTAssertTrue(store.hasShift("ana", on: friday))
        XCTAssertFalse(store.hasShift("ana", on: friday, except: early.id))
        XCTAssertFalse(store.hasShift("ana", on: friday.adding(days: 1)))

        let week = friday.week
        XCTAssertEqual(store.message(for: week), """
        Schedule, \(week[0].shortText) – \(week[6].shortText)

        \(friday.longText)
        Ana: \(early.start.text) – \(ShiftTime(hour: 22).text)
        Ben: \(late.start.text) – close
        """)

        store.delete(early)
        XCTAssertEqual(ScheduleStore(fileURL: fileURL).shifts, [late])
    }

    func testScheduleFillsInTheSplit() {
        let model = TipPoolModel()
        model.setRules(SplitRules(roles: [server]))
        model.save(EmployeeEntry(name: "Dan", hours: "3"))
        let four = ShiftTime(hour: 16)
        model.addShifts([
            PlannedShift(name: "Ana", day: friday, start: four, end: ShiftTime(hour: 1)),
            PlannedShift(name: "Ben", day: friday, start: ShiftTime(hour: 17)),
            PlannedShift(name: "dan", day: friday, start: four, end: ShiftTime(hour: 23)),
        ], team: [TeamMember(name: "Ana", roleID: server.id)])

        XCTAssertEqual(model.employees.map(\.name), ["Ana", "Ben", "Dan"])
        XCTAssertEqual(model.employees.map(\.hours), ["9", "", "3"])
        XCTAssertEqual(model.employees[0].roleID, server.id)
        XCTAssertEqual(model.shiftStart, four)

        // Ben's end is tapped at closing time, and his own start still counts.
        var ben = model.employees[1]
        ben.endTime = ShiftTime(hour: 23)
        ben.fillHours(shiftStart: model.shiftStart)
        XCTAssertEqual(ben.hours, "6")
    }
}
