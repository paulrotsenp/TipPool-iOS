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
    case missingTips
    case dollarSign
    case invalidNumber
    case invalidTipAmount
    case invalidWorkingTime
    case noWorkingTime
    case missingHours(names: [String])

    var message: String {
        switch self {
        case .missingTips:
            return "Enter the total tips, or the tips each employee collected."
        case .dollarSign:
            return "Leave out the $ sign. Type only the number, like 25.50."
        case .invalidNumber:
            return "Type tips using numbers only, like 25.50."
        case .invalidTipAmount:
            return "Tips can't be more than $1,000,000."
        case .invalidWorkingTime:
            return "Hours must be a whole number from 0 to 168, and minutes from 0 to 59."
        case .noWorkingTime:
            return "Enter the hours of work for at least one employee."
        case .missingHours(let names):
            return "Hours of work are missing for \(names.joined(separator: ", ")). Everyone with tips needs their hours."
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
