import Foundation

/// When to ask for the tips of a shift. Off until someone turns it on.
struct Reminder: Codable, Equatable {
    var isOn = false

    /// Counted from midnight. 1:00 AM is 60.
    var minutes = 23 * 60 + 30

    /// The days someone works. 1 is Sunday and 7 is Saturday.
    var weekdays = Set(1...7)

    /// An early time, like 1:00 AM, is the night after the shift.
    var isAfterMidnight: Bool { minutes < Day.firstHour * 60 }

    /// What the My Tips screen shows, like 11:30 PM.
    var summary: String {
        isOn ? ShiftTime(hour: minutes / 60, minute: minutes % 60).text : "Off"
    }

    /// At least one day stays chosen. Turning the reminder off is the way to get none.
    mutating func toggle(_ weekday: Int) {
        if !weekdays.contains(weekday) {
            weekdays.insert(weekday)
        } else if weekdays.count > 1 {
            weekdays.remove(weekday)
        }
    }

    /// The next shifts to ask about, leaving out days that are already in My Tips.
    func nextShifts(after now: Date, skipping logged: Set<Day>, count: Int = 30) -> [Day] {
        guard isOn else { return [] }

        // Yesterday's shift can still get a reminder tonight after midnight.
        let yesterday = Day(now).adding(-1)
        let days = (0...(7 * count + 7)).lazy.map { yesterday.adding($0) }

        return Array(days
            .filter { weekdays.contains($0.weekday) && !logged.contains($0) }
            .filter { (Day.calendar.date(from: time(for: $0)) ?? now) > now }
            .prefix(count))
    }

    /// The date and time of the reminder for one shift.
    func time(for shift: Day) -> DateComponents {
        let day = isAfterMidnight ? shift.adding(1) : shift

        return DateComponents(
            calendar: Day.calendar,
            year: day.year,
            month: day.month,
            day: day.day,
            hour: minutes / 60,
            minute: minutes % 60
        )
    }
}
