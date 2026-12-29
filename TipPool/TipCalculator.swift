import Foundation

struct Employee: Equatable, Codable{
    let name : String
    let hours: Int
    let minutes: Int
    
    var totalMinutes: Int{
        hours * 60 + minutes
    }
}
struct Payout: Equatable, Identifiable, Codable{
    let id: Int
    let employee: Employee
    let cents: Int //Share of the total hundredths of a percent (3544 means 35.44%)
    let percentHundredths: Int
}
struct TipDistribution: Equatable, Codable{
    let totalCents: Int
    let totalMinutes: Int
    let centsPerHour: Int
    let payouts: [Payout]
}
enum TipError: Error, Equatable {
    case invalidNumber
    case invalidTipAmount
    case invalidWorkingTime
    case noWorkingTime

    var message: String {
        switch self {
        case .invalidNumber: return "Please enter valid numbers"
        case .invalidTipAmount: return "Enter a valid tip amount"
        case .invalidWorkingTime: return "Enter valid hours and minutes"
        case .noWorkingTime: return "Total working time must be greater than zero"
        }
    }
}

/// Splits a tip pool by time worked. Works in whole cents, so the payouts
/// always add up to exactly the amount that was entered.
enum TipCalculator {
    static let maximumCents = 100_000_000 // $1,000,000

    static func distribute(totalCents: Int, among employees: [Employee]) throws -> TipDistribution {
        guard (0...maximumCents).contains(totalCents) else { throw TipError.invalidTipAmount }
        guard employees.allSatisfy({ (0...168).contains($0.hours) && (0..<60).contains($0.minutes) }) else {
            throw TipError.invalidWorkingTime
        }
        let totalMinutes = employees.reduce(0) { $0 + $1.totalMinutes }
        guard totalMinutes > 0 else { throw TipError.noWorkingTime }

        // Round every share down, then hand the leftover pennies to the
        // employees who lost the largest fraction. Ties go to whoever is
        // listed first.
        var shares = employees.map { totalCents * $0.totalMinutes / totalMinutes }
        let remainders = employees.map { totalCents * $0.totalMinutes % totalMinutes }
        let leftover = totalCents - shares.reduce(0, +)
        let order = employees.indices.sorted {
            remainders[$0] != remainders[$1] ? remainders[$0] > remainders[$1] : $0 < $1
        }
        for index in order.prefix(leftover) {
            shares[index] += 1
        }

        let payouts = employees.indices.map { index in
            Payout(
                id: index,
                employee: employees[index],
                cents: shares[index],
                percentHundredths: totalCents > 0
                    ? roundedDivision(shares[index] * 10_000, by: totalCents)
                    : 0
            )
        }
        return TipDistribution(
            totalCents: totalCents,
            totalMinutes: totalMinutes,
            centsPerHour: roundedDivision(totalCents * 60, by: totalMinutes),
            payouts: payouts
        )
    }

    private static func roundedDivision(_ value: Int, by divisor: Int) -> Int {
        (2 * value + divisor) / (2 * divisor)
    }
}
