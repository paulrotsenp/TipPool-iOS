import XCTest
@testable import TipPool

// January 1, 2027 is a Friday.
final class ReminderTests: XCTestCase {
    private func january(_ day: Int) -> Day {
        Day(year: 2027, month: 1, day: day)
    }

    private func date(_ day: Int, hour: Int, minute: Int = 0) throws -> Date {
        let parts = DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute)
        return try XCTUnwrap(Calendar(identifier: .gregorian).date(from: parts))
    }

    func testOffByDefault() throws {
        XCTAssertFalse(Reminder().isOn)
        XCTAssertEqual(Reminder().nextShifts(after: try date(1, hour: 12), skipping: []), [])
    }

    func testStartsTonightOrTomorrow() throws {
        let reminder = Reminder(isOn: true)

        XCTAssertEqual(
            reminder.nextShifts(after: try date(1, hour: 12), skipping: [], count: 2),
            [january(1), january(2)]
        )
        XCTAssertEqual(
            reminder.nextShifts(after: try date(1, hour: 23, minute: 30), skipping: [], count: 2),
            [january(2), january(3)]
        )
    }

    func testAfterMidnightIsForTheShiftBefore() throws {
        // Fridays only, at 1:00 AM.
        let reminder = Reminder(isOn: true, minutes: 60, weekdays: [6])

        let time = reminder.time(for: january(1))
        XCTAssertEqual([time.day, time.hour, time.minute], [2, 1, 0])

        // At 12:30 AM on Saturday, Friday's reminder still has to come.
        XCTAssertEqual(
            reminder.nextShifts(after: try date(2, hour: 0, minute: 30), skipping: [], count: 2),
            [january(1), january(8)]
        )
    }

    func testEndOfMonth() {
        let time = Reminder(isOn: true, minutes: 30).time(for: january(31))
        XCTAssertEqual([time.month, time.day], [2, 1])
    }

    func testSkipsLoggedDaysAndDaysOff() throws {
        // Fridays and Saturdays.
        let reminder = Reminder(isOn: true, weekdays: [6, 7])

        XCTAssertEqual(
            reminder.nextShifts(after: try date(1, hour: 12), skipping: [january(1), january(8)], count: 3),
            [january(2), january(9), january(15)]
        )
    }

    func testOneDayAWeekStillFillsTheList() throws {
        let reminder = Reminder(isOn: true, weekdays: [6])
        XCTAssertEqual(reminder.nextShifts(after: try date(1, hour: 12), skipping: []).count, 30)
    }

    func testTheLastDayCantBeRemoved() {
        var reminder = Reminder(weekdays: [6, 7])
        reminder.toggle(7)
        reminder.toggle(6)
        XCTAssertEqual(reminder.weekdays, [6])

        reminder.toggle(1)
        XCTAssertEqual(reminder.weekdays, [1, 6])
    }

    func testReminderSurvivesRestart() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let file = JSONFile<Reminder>(url: url)
        let reminder = Reminder(isOn: true, minutes: 60, weekdays: [2, 6])
        try file.save(reminder)
        XCTAssertEqual(file.load(), reminder)
    }
}
