import Foundation
import Observation

/// A day without a time, so an entry keeps its date in any time zone.
struct Day: Codable, Hashable, Comparable {
    let year: Int
    let month: Int
    let day: Int

    /// A shift that ends before this hour belongs to the day before.
    static let firstHour = 5

    static let calendar = Calendar(identifier: .gregorian)

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(_ date: Date) {
        let parts = Day.calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
    }

    /// The day of the shift. Until 5 AM that is still the day before, because shifts end after midnight.
    static func ofShift(at now: Date = Date()) -> Day {
        let today = Day(now)
        return calendar.component(.hour, from: now) < firstHour ? today.adding(-1) : today
    }

    func adding(_ days: Int) -> Day {
        Day.calendar.date(byAdding: .day, value: days, to: date).map(Day.init) ?? self
    }

    /// 1 is Sunday and 7 is Saturday.
    var weekday: Int {
        Day.calendar.component(.weekday, from: date)
    }

    var date: Date {
        Day.calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
    }

    static func < (first: Day, second: Day) -> Bool {
        (first.year, first.month, first.day) < (second.year, second.month, second.day)
    }
}

/// What someone took home on one day.
struct MyTip: Codable, Identifiable, Hashable {
    var id = UUID()
    let day: Day
    let cents: Int
    let currency: Currency
}

/// The entries of one month, newest first.
struct MyTipsMonth: Identifiable {
    /// The first day of the month.
    let id: Day
    let tips: [MyTip]

    /// Different currencies are never added together.
    var total: String {
        let used = Currency.allCases.filter { currency in tips.contains { $0.currency == currency } }

        return used.map { currency in
            let cents = tips.filter { $0.currency == currency }.reduce(0) { $0 + $1.cents }
            let amount = ResultFormatter.money(cents, currency)
            return used.count == 1 ? amount : "\(amount) \(currency.rawValue)"
        }
        .joined(separator: " + ")
    }
}

/// Keeps the private list of what the owner of the phone took home.
@Observable
final class MyTipsStore {
    /// Newest day first.
    private(set) var tips: [MyTip] = []
    var errorMessage: String?

    private let file: JSONFile<[MyTip]>

    init(fileURL: URL = URL.documentsDirectory.appending(path: "myTips.json")) {
        file = JSONFile(url: fileURL)

        do {
            tips = try file.loadWithBackup() ?? []
        } catch {
            errorMessage = "My Tips couldn't be opened. New amounts can still be saved."
        }
    }

    var months: [MyTipsMonth] {
        Dictionary(grouping: tips) { Day(year: $0.day.year, month: $0.day.month, day: 1) }
            .map { MyTipsMonth(id: $0.key, tips: $0.value) }
            .sorted { $0.id > $1.id }
    }

    func tips(on day: Day) -> [MyTip] {
        tips.filter { $0.day == day }
    }

    /// Returns true only when the amount is really on the phone.
    @discardableResult
    func add(_ tip: MyTip, replacing old: MyTip? = nil) -> Bool {
        var updated = tips.filter { $0.id != old?.id }

        // On the same day, the last one added comes first.
        let place = updated.firstIndex { $0.day <= tip.day } ?? updated.count
        updated.insert(tip, at: place)

        return save(updated, problem: "This amount couldn't be saved. Your iPhone may be out of storage.")
    }

    func delete(_ tip: MyTip) {
        save(tips.filter { $0.id != tip.id }, problem: "This amount couldn't be deleted. Please try again.")
    }

    // Write the list to the phone first, and change the screen only if that worked.
    @discardableResult
    private func save(_ newTips: [MyTip], problem: String) -> Bool {
        do {
            try file.saveWithBackup(newTips)
            tips = newTips
            return true
        } catch {
            errorMessage = problem
            return false
        }
    }
}
