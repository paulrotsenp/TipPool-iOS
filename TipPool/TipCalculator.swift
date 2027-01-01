import Foundation

struct Employee: Hashable, Codable{
    let name : String
    let hours: Int
    let minutes: Int
    
    var totalMinutes: Int{
        hours * 60 + minutes
    }
}
struct Payout: Hashable, Identifiable, Codable{
    let id: Int
    let employee: Employee
    let cents: Int //Share of the total hundredths of a percent (3544 means 35.44%)
    let percentHundredths: Int
}
struct TipDistribution: Hashable, Codable{
    let totalCents: Int
    let totalMinutes: Int
    let centsPerHour: Int
    let payouts: [Payout]
    let currency: Currency
}
extension TipDistribution{
    // Splits saved before currencies existed were all in US dollars.
    init(from decoder: Decoder) throws{
        let values = try decoder.container(keyedBy: CodingKeys.self)
        totalCents = try values.decode(Int.self, forKey: .totalCents)
        totalMinutes = try values.decode(Int.self, forKey: .totalMinutes)
        centsPerHour = try values.decode(Int.self, forKey: .centsPerHour)
        payouts = try values.decode([Payout].self, forKey: .payouts)
        currency = try values.decodeIfPresent(Currency.self, forKey: .currency) ?? .usd
    }
}
enum TipError: Error, Equatable {
    case missingTips
    case currencySign(String)
    case invalidNumber
    case invalidTipAmount
    case invalidWorkingTime
    case noWorkingTime
    case tooManyHours(names: [String])
    case decimalHours(typed: String, hours: Int, minutes: Int)
    case missingHours(names: [String])
    case missingStartTime

    var message: String {
        switch self {
        case .missingTips:
            return "Enter the total tips, or the tips each employee collected."
        case .currencySign(let sign):
            return "Leave out the \(sign) sign. Type only the number, like 25.50."
        case .invalidNumber:
            return "Type tips using numbers only, like 25.50."
        case .invalidTipAmount:
            return "Tips can't be more than 1,000,000."
        case .invalidWorkingTime:
            return "Hours must be a whole number from 0 to 24, and minutes from 0 to 59."
        case .noWorkingTime:
            return "Enter the hours of work for at least one employee."
        case .tooManyHours(let names):
            return "Check the hours for \(names.joined(separator: ", ")). One person can't work more than 24 hours in a day."
        case .decimalHours(let typed, let hours, let minutes):
            return "Type \(typed) hours as \(hours) hours and \(minutes) minutes."
        case .missingHours(let names):
            return "Enter the hours of work for \(names.joined(separator: ", ")). If someone didn't work, type 0 or remove them."
        case .missingStartTime:
            return "Choose when the shift started, or type the hours."
        }
    }
}

/// Splits a tip pool by time worked. Works in whole cents, so the payouts
/// always add up to exactly the amount that was entered.
enum TipCalculator {
    static let maximumCents = 100_000_000 // 1,000,000.00
    static let maximumMinutes = 24 * 60 // One day

    static func distribute(totalCents: Int, among employees: [Employee], currency: Currency = .usd) throws -> TipDistribution {
        guard (0...maximumCents).contains(totalCents) else { throw TipError.invalidTipAmount }
        try checkWorkingTime(of: employees)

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
            payouts: payouts,
            currency: currency
        )
    }

    /// Nobody can work less than nothing or more than one day.
    static func checkWorkingTime(of employees: [Employee]) throws {
        guard employees.allSatisfy({ $0.hours >= 0 && (0..<60).contains($0.minutes) }) else {
            throw TipError.invalidWorkingTime
        }

        let overLimit = employees.filter { $0.hours > 24 || $0.totalMinutes > maximumMinutes }
        guard overLimit.isEmpty else { throw TipError.tooManyHours(names: overLimit.map(\.name)) }
    }

    private static func roundedDivision(_ value: Int, by divisor: Int) -> Int {
        (2 * value + divisor) / (2 * divisor)
    }
}
