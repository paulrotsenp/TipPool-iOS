import Foundation

struct Employee: Hashable, Codable{
    let name : String
    let hours: Int
    let minutes: Int
    var role: String?
    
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
    case missingRoles(names: [String])
    case rolePercentages(total: Int)
    case noShares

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
        case .missingRoles(let names):
            return "Choose a role for \(names.joined(separator: ", ")). Your split rules need one. Tap the pencil next to the name."
        case .rolePercentages(let total):
            return "The percentages of your roles add up to \(total)%. They must add up to 100%. Change them in Settings, under Split rules."
        case .noShares:
            return "Nobody who worked has a role that gets tips. Check your split rules in Settings."
        }
    }
}

/// Splits a tip pool by time worked, or by role and time worked. Works in whole cents, so the payouts
/// always add up to exactly the amount that was entered.
enum TipCalculator {
    static let maximumCents = 100_000_000 // 1,000,000.00
    static let maximumMinutes = 24 * 60 // One day

    /// The roles are in the same order as the employees. By hours, they don't matter.
    static func distribute(
        totalCents: Int,
        among employees: [Employee],
        currency: Currency = .usd,
        method: SplitMethod = .hours,
        roles: [Role?] = []
    ) throws -> TipDistribution {
        guard (0...maximumCents).contains(totalCents) else { throw TipError.invalidTipAmount }
        try checkWorkingTime(of: employees)

        let totalMinutes = employees.reduce(0) { $0 + $1.totalMinutes }
        guard totalMinutes > 0 else { throw TipError.noWorkingTime }

        let shares: [Int]
        switch method {
        case .hours:
            shares = try share(totalCents, by: employees.map(\.totalMinutes))
        case .points:
            shares = try share(totalCents, by: zip(employees, try checkRoles(roles, of: employees)).map { employee, role in
                employee.totalMinutes * (role?.points ?? 0)
            })
        case .percentages:
            shares = try shareByRole(totalCents, employees: employees, roles: try checkRoles(roles, of: employees))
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

    /// Divides the cents in the same proportions as the weights. Every share is
    /// rounded down, then the leftover pennies go to whoever lost the largest
    /// fraction. Ties go to whoever is listed first.
    private static func share(_ cents: Int, by weights: [Int]) throws -> [Int] {
        let totalWeight = weights.reduce(0, +)
        guard totalWeight > 0 else { throw TipError.noShares }

        var shares = weights.map { cents * $0 / totalWeight }
        let remainders = weights.map { cents * $0 % totalWeight }
        let leftover = cents - shares.reduce(0, +)
        let order = weights.indices.sorted {
            remainders[$0] != remainders[$1] ? remainders[$0] > remainders[$1] : $0 < $1
        }
        for index in order.prefix(leftover) {
            shares[index] += 1
        }
        return shares
    }

    /// First divides the pool among the roles that worked, then each part by hours.
    private static func shareByRole(_ cents: Int, employees: [Employee], roles: [Role?]) throws -> [Int] {
        var working: [Role] = []
        for (employee, role) in zip(employees, roles) {
            if let role, employee.totalMinutes > 0, !working.contains(role) {
                working.append(role)
            }
        }

        var shares = employees.map { _ in 0 }
        let parts = try share(cents, by: working.map(\.percent))

        for (role, part) in zip(working, parts) {
            let people = employees.indices.filter { roles[$0] == role }
            let amounts = try share(part, by: people.map { employees[$0].totalMinutes })
            for (index, amount) in zip(people, amounts) {
                shares[index] = amount
            }
        }
        return shares
    }

    /// Everyone who worked needs a role.
    private static func checkRoles(_ roles: [Role?], of employees: [Employee]) throws -> [Role?] {
        let all = employees.indices.map { $0 < roles.count ? roles[$0] : nil }
        let missing = employees.indices.filter { all[$0] == nil && employees[$0].totalMinutes > 0 }

        guard missing.isEmpty else { throw TipError.missingRoles(names: missing.map { employees[$0].name }) }
        return all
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
