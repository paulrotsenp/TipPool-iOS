import Foundation

/// A day on the calendar, without a time.
struct ShiftDay: Codable, Hashable, Comparable {
    let year: Int
    let month: Int
    let day: Int

    init(date: Date) {
        let parts = ShiftDay.calendar.dateComponents([.year, .month, .day], from: date)
        year = parts.year ?? 2000
        month = parts.month ?? 1
        day = parts.day ?? 1
    }

    /// The working day at this moment. Until 5 AM it is still the night before,
    /// because a shift can end after midnight.
    static func working(at date: Date = Date()) -> ShiftDay {
        let day = ShiftDay(date: date)
        return calendar.component(.hour, from: date) < 5 ? day.adding(days: -1) : day
    }

    /// Noon, so a clock change never moves it to another day.
    var date: Date {
        ShiftDay.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
    }

    func adding(days: Int) -> ShiftDay {
        ShiftDay(date: ShiftDay.calendar.date(byAdding: .day, value: days, to: date) ?? date)
    }

    /// The seven days of this day's week, starting the way the phone's region does.
    var week: [ShiftDay] {
        let weekday = ShiftDay.calendar.component(.weekday, from: date)
        let daysSinceStart = (weekday - Calendar.current.firstWeekday + 7) % 7
        return (0..<7).map { adding(days: $0 - daysSinceStart) }
    }

    /// Like Jan 4.
    var shortText: String { date.formatted(.dateTime.month(.abbreviated).day()) }

    /// Like Monday, Jan 4.
    var longText: String { date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) }

    static func < (first: ShiftDay, second: ShiftDay) -> Bool {
        (first.year, first.month, first.day) < (second.year, second.month, second.day)
    }

    // Saved days must mean the same after the phone's calendar setting changes.
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
}
