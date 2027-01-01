import Foundation

/// One person's hours and tips, added up over several shifts.
struct TipReportRow: Identifiable, Equatable {
    let name: String
    var shifts = 0
    var minutes = 0
    var cents = 0

    var id: String { name }
}

/// What everyone earned in one currency.
struct TipReport: Identifiable, Equatable {
    let currency: Currency
    let rows: [TipReportRow]

    var id: Currency { currency }
    var totalMinutes: Int { rows.reduce(0) { $0 + $1.minutes } }
    var totalCents: Int { rows.reduce(0) { $0 + $1.cents } }

    /// Adds up the saved splits. Amounts in different currencies stay apart.
    static func make(from splits: [SavedSplit]) -> [TipReport] {
        Currency.allCases.compactMap { currency in
            let rows = addUp(splits.filter { $0.result.currency == currency })
            return rows.isEmpty ? nil : TipReport(currency: currency, rows: rows)
        }
    }

    private static func addUp(_ splits: [SavedSplit]) -> [TipReportRow] {
        var rows: [String: TipReportRow] = [:]

        for payout in splits.flatMap(\.result.payouts) {
            let name = payout.employee.name
            // "ana" and "Ana" are the same person.
            let key = name.lowercased()

            var row = rows[key] ?? TipReportRow(name: name)
            row.shifts += 1
            row.minutes += payout.employee.totalMinutes
            row.cents += payout.cents
            rows[key] = row
        }

        return rows.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

extension SavedSplit {
    /// A split saved after midnight belongs to the night before.
    var day: ShiftDay { ShiftDay.working(at: date) }
}
