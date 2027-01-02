import XCTest
@testable import TipPool

final class MyTipsTests: XCTestCase {
    private func makeFile() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        return folder.appending(path: "myTips.json")
    }

    private func tip(_ month: Int, _ day: Int, _ cents: Int, _ currency: Currency = .usd, year: Int = 2027) -> MyTip {
        MyTip(day: Day(year: year, month: month, day: day), cents: cents, currency: currency)
    }

    private func date(_ day: Int, hour: Int, minute: Int = 0) throws -> Date {
        let parts = DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute)
        return try XCTUnwrap(Calendar(identifier: .gregorian).date(from: parts))
    }

    func testTipsSurviveRestartAndDelete() throws {
        let file = try makeFile()
        let first = tip(1, 2, 4_050)
        XCTAssertTrue(MyTipsStore(fileURL: file).add(first))

        // A new store is like restarting the app.
        let restarted = MyTipsStore(fileURL: file)
        XCTAssertEqual(restarted.tips, [first])

        restarted.delete(first)
        XCTAssertTrue(MyTipsStore(fileURL: file).tips.isEmpty)
    }

    func testMonthsAreAddedUpNewestFirst() throws {
        let store = MyTipsStore(fileURL: try makeFile())
        store.add(tip(1, 2, 10_000))
        store.add(tip(12, 31, 5_000, year: 2026))
        store.add(tip(1, 9, 2_525))
        store.add(tip(1, 5, 1))

        XCTAssertEqual(store.months.map(\.id), [Day(year: 2027, month: 1, day: 1), Day(year: 2026, month: 12, day: 1)])
        XCTAssertEqual(store.months.map(\.total), ["$125.26", "$50.00"])
        XCTAssertEqual(store.months.first?.tips.map(\.day.day), [9, 5, 2])
    }

    func testCurrenciesAreNotAddedTogether() throws {
        let store = MyTipsStore(fileURL: try makeFile())
        store.add(tip(1, 2, 1_000))
        store.add(tip(1, 3, 500, .eur))

        XCTAssertEqual(store.months.first?.total, "$10.00 USD + €5.00 EUR")
    }

    func testTwoShiftsOnOneDayAndReplacing() throws {
        let store = MyTipsStore(fileURL: try makeFile())
        let lunch = tip(1, 2, 3_000)
        let dinner = tip(1, 2, 8_000)
        store.add(lunch)
        store.add(dinner)
        XCTAssertEqual(store.tips(on: lunch.day), [dinner, lunch])

        let corrected = tip(1, 2, 8_100)
        store.add(corrected, replacing: dinner)
        XCTAssertEqual(store.tips, [corrected, lunch])
    }

    func testAfterMidnightCountsForTheDayBefore() throws {
        XCTAssertEqual(Day.ofShift(at: try date(2, hour: 1)), Day(year: 2027, month: 1, day: 1))
        XCTAssertEqual(Day.ofShift(at: try date(1, hour: 0, minute: 30)), Day(year: 2026, month: 12, day: 31))
        XCTAssertEqual(Day.ofShift(at: try date(2, hour: 5)), Day(year: 2027, month: 1, day: 2))
        XCTAssertEqual(Day.ofShift(at: try date(2, hour: 23)), Day(year: 2027, month: 1, day: 2))
    }

    func testDayAndDateMatch() {
        let day = Day(year: 2027, month: 2, day: 28)
        XCTAssertEqual(Day(day.date), day)
    }

    func testDamagedFileUsesTheSecondCopy() throws {
        let file = try makeFile()
        let saved = tip(1, 2, 4_050)
        MyTipsStore(fileURL: file).add(saved)
        try Data("damaged".utf8).write(to: file)

        XCTAssertEqual(MyTipsStore(fileURL: file).tips, [saved])
    }

    func testDamagedFilesAreKeptAndExplained() throws {
        let file = try makeFile()
        try Data("damaged".utf8).write(to: file)

        let store = MyTipsStore(fileURL: file)
        XCTAssertNotNil(store.errorMessage)
        XCTAssertTrue(store.add(tip(1, 2, 100)))

        let names = try FileManager.default.contentsOfDirectory(atPath: file.deletingLastPathComponent().path)
        XCTAssertTrue(names.contains { $0.contains("damaged-") })
    }

    func testFailedSaveChangesNothing() {
        let store = MyTipsStore(fileURL: URL(filePath: "/no-such-folder/myTips.json"))

        XCTAssertFalse(store.add(tip(1, 2, 100)))
        XCTAssertTrue(store.tips.isEmpty)
        XCTAssertNotNil(store.errorMessage)
    }

    func testBussersCanChooseTheirShareToo() throws {
        let busser = TipOut(name: "Bussers", cents: 3_000, people: [.init(name: "Cleo", minutes: 420, cents: 3_000)])
        let result = try TipCalculator.distribute(
            totalCents: 10_000,
            among: [Employee(name: "Maya", hours: 5, minutes: 0)],
            tipOuts: [busser]
        )

        XCTAssertEqual(result.shares, [.init(name: "Maya", cents: 7_000), .init(name: "Cleo", cents: 3_000)])
    }
}
