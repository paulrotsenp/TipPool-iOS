import XCTest
@testable import TipPool

final class ShiftTests: XCTestCase {
    private let fourPM = ShiftTime(hour: 16)
    private let tenThirty = ShiftTime(hour: 22, minute: 30)
    private let oneAM = ShiftTime(hour: 1)

    private func makeFile() -> URL {
        let fileURL = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        addTeardownBlock { try? FileManager.default.removeItem(at: fileURL) }
        return fileURL
    }

    // MARK: - Times

    func testShiftLength() {
        XCTAssertEqual(fourPM.minutesUntil(tenThirty), 6 * 60 + 30)
        XCTAssertEqual(fourPM.minutesUntil(ShiftTime(hour: 0)), 8 * 60)
        XCTAssertEqual(fourPM.minutesUntil(oneAM), 9 * 60)
        XCTAssertEqual(fourPM.minutesUntil(fourPM), 0)
    }

    func testEveryTimeSurvivesTheTimePicker() {
        for minute in 0..<(24 * 60) {
            let time = ShiftTime(hour: minute / 60, minute: minute % 60)
            XCTAssertEqual(ShiftTime(date: time.date), time)
        }
    }

    func testTheFirstStartTimeCountsForEveryone() throws {
        let model = TipPoolModel()
        var ana = model.employees[0]
        ana.name = "Ana"
        ana.endTime = oneAM

        // An end alone is not enough.
        XCTAssertThrowsError(try model.check(ana)) { XCTAssertEqual($0 as? TipError, .missingStartTime) }

        ana.startTime = fourPM
        ana.fillHours(shiftStart: model.shiftStart)
        try model.check(ana)
        model.save(ana)
        XCTAssertEqual(model.shiftStart, fourPM)
        XCTAssertEqual(model.employees[0].hours, "9")
        XCTAssertEqual(model.employees[0].minutes, "0")
        XCTAssertEqual(model.details(of: model.employees[0]), "9h 00m\n\(fourPM.text) – \(oneAM.text)")

        // Ben came in an hour later than everyone else.
        var ben = model.employees[1]
        ben.startTime = ShiftTime(hour: 17)
        ben.endTime = tenThirty
        ben.fillHours(shiftStart: model.shiftStart)
        model.save(ben)
        XCTAssertEqual(model.employees[1].hours, "5")
        XCTAssertEqual(model.employees[1].minutes, "30")

        // A new shared start changes Ana, but not Ben.
        model.setShiftStart(ShiftTime(hour: 15))
        XCTAssertEqual(model.employees[0].hours, "10")
        XCTAssertEqual(model.employees[1].hours, "5")
    }

    func testTypedHoursReplaceTheTimes() {
        let model = TipPoolModel()
        model.setShiftStart(fourPM)
        var ana = model.employees[0]
        ana.endTime = oneAM
        ana.fillHours(shiftStart: fourPM)

        // Tapping the box without a change keeps the times.
        ana.typeHours("9")
        XCTAssertEqual(ana.endTime, oneAM)

        ana.typeHours("7")
        XCTAssertNil(ana.endTime)
        model.save(ana)
        model.setShiftStart(ShiftTime(hour: 12))
        XCTAssertEqual(model.employees[0].hours, "7")
    }

    func testAsksAboutVeryLongShifts() {
        let model = TipPoolModel()
        model.removeEmployee(model.employees[1].id)
        model.setTotalTips("100")
        model.setShiftStart(fourPM)
        var ana = model.employees[0]
        ana.name = "Ana"
        ana.endTime = ShiftTime(hour: 15)
        ana.fillHours(shiftStart: fourPM)
        model.save(ana)

        model.calculate()
        XCTAssertNil(model.result)
        XCTAssertEqual(model.questions, ["Ana worked 23h 00m. Check the start and end times."])
        model.confirmQuestions()
        XCTAssertEqual(model.result?.totalMinutes, 23 * 60)
    }

    func testResetClearsTheStartTime() {
        let model = TipPoolModel()
        model.setShiftStart(fourPM)
        XCTAssertTrue(model.hasInput)
        model.reset()
        XCTAssertNil(model.shiftStart)
        XCTAssertFalse(model.hasInput)
    }

    // MARK: - Saved names

    func testNamesSurviveRestartAndDelete() {
        let fileURL = makeFile()
        let team = TeamStore(fileURL: fileURL)
        for name in ["Ben", "  Ana ", "ben", " "] { team.add(name) }

        // A new store is like restarting the app.
        let restarted = TeamStore(fileURL: fileURL)
        XCTAssertEqual(restarted.members.map(\.name), ["Ana", "Ben"])

        restarted.delete(TeamMember(name: "Ana"))
        XCTAssertEqual(TeamStore(fileURL: fileURL).members.map(\.name), ["Ben"])
    }

    func testFailedSaveIsReported() {
        // The folder doesn't exist, so nothing can be written.
        let team = TeamStore(fileURL: makeFile().appending(path: "missing/team.json"))
        team.add("Ana")
        XCTAssertTrue(team.members.isEmpty)
        XCTAssertNotNil(team.errorMessage)
    }

    func testChosenNamesFillEmptyRowsFirst() {
        let model = TipPoolModel()
        model.save(EmployeeEntry(name: "Ana ", hours: "5"))
        XCTAssertTrue(model.isInShift("ana"))

        // Two empty rows, then a new one. Ana is already there.
        model.addEmployees(["Ana", "Ben", "Cleo", "Dan"].map { TeamMember(name: $0) })
        XCTAssertEqual(model.employees.map(\.name), ["Ben", "Cleo", "Ana ", "Dan"])
    }
}
