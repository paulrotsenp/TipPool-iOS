import Foundation

/// A time on the clock, like 10:30 PM, without a date.
struct ShiftTime: Codable, Hashable {
    /// Counted from midnight. 1:00 AM is 60.
    let minutes: Int

    /// The times most shifts end. They become buttons, so nobody has to type them.
    static let usualEnds = [
        ShiftTime(hour: 22, minute: 30),
        ShiftTime(hour: 23),
        ShiftTime(hour: 23, minute: 30),
        ShiftTime(hour: 0),
        ShiftTime(hour: 0, minute: 30),
        ShiftTime(hour: 1),
    ]

    init(hour: Int, minute: Int = 0) {
        minutes = hour * 60 + minute
    }

    init(date: Date) {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    /// The time picker needs a full date. The day itself doesn't matter.
    var date: Date {
        let parts = DateComponents(year: 2026, month: 1, day: 15, hour: minutes / 60, minute: minutes % 60)
        return Calendar.current.date(from: parts) ?? Date()
    }

    /// Written the way the phone shows times, like 10:30 PM or 22:30.
    var text: String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// How long a shift lasts. An end before the start is on the next day,
    /// so 4:00 PM to 1:00 AM is 9 hours.
    func minutesUntil(_ end: ShiftTime) -> Int {
        let worked = end.minutes - minutes
        return worked < 0 ? worked + 24 * 60 : worked
    }
}
