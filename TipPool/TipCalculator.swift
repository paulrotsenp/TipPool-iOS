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

    /// Taken out of the total before the payouts.
    var tipOuts: [TipOut] = []

    struct Share: Hashable {
        let name: String
        let cents: Int
    }

    /// Everyone who got money and is in the list, also bussers and others with a tip out.
    var shares: [Share] {
        payouts.map { Share(name: $0.employee.name, cents: $0.cents) }
            + tipOuts.flatMap(\.people).map { Share(name: $0.name, cents: $0.cents) }
    }

    /// What the employees split by hours.
    var splitCents: Int {
        totalCents - tipOuts.reduce(0) { $0 + $1.cents }
    }
}
extension TipDistribution{
    // Splits saved before currencies existed were all in US dollars.
    // Splits saved before tip outs existed had none.
    init(from decoder: Decoder) throws{
        let values = try decoder.container(keyedBy: CodingKeys.self)
        totalCents = try values.decode(Int.self, forKey: .totalCents)
        totalMinutes = try values.decode(Int.self, forKey: .totalMinutes)
        centsPerHour = try values.decode(Int.self, forKey: .centsPerHour)
        payouts = try values.decode([Payout].self, forKey: .payouts)
        currency = try values.decodeIfPresent(Currency.self, forKey: .currency) ?? .usd
        tipOuts = try values.decodeIfPresent([TipOut].self, forKey: .tipOuts) ?? []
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
    case missingTipOut(name: String)
    case tipOutPercent(name: String)
    case tipOutTooLarge(tipOut: String, tips: String)
    case missingSales(kind: String, role: String)
    case tipOutIsOff(name: String)
    case noTipOutHours(role: String)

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
        case .missingTipOut(let name):
            return "Type how much \(name) should get, or turn it off."
        case .tipOutPercent(let name):
            return "The percentage for \(name) can't be more than 100."
        case .tipOutTooLarge(let tipOut, let tips):
            return "The tip out is \(tipOut), but the tips are only \(tips). Check the sales and the percentages."
        case .missingSales(let kind, let role):
            return "Type the \(kind) sales in Tip Out. The share for \(role) is based on them."
        case .tipOutIsOff(let name):
            return "\(name) gets a tip out, but that role is turned off. Turn it on in Tip Out, or change what \(name) gets."
        case .noTipOutHours(let role):
            return "Enter the hours of at least one person for \(role)."
        }
    }
}

/// Splits a tip pool by time worked. Works in whole cents, so the payouts
/// and tip outs always add up to exactly the amount that was entered.
enum TipCalculator {
    static let maximumCents = 100_000_000 // 1,000,000.00
    static let maximumMinutes = 24 * 60 // One day

    static func distribute(
        totalCents: Int,
        among employees: [Employee],
        currency: Currency = .usd,
        tipOuts: [TipOut] = []
    ) throws -> TipDistribution {
        guard (0...maximumCents).contains(totalCents) else { throw TipError.invalidTipAmount }
        try checkWorkingTime(of: employees)

        let totalMinutes = employees.reduce(0) { $0 + $1.totalMinutes }
        guard totalMinutes > 0 else { throw TipError.noWorkingTime }

        // The tip out comes first. The employees split what is left.
        let tipOutCents = tipOuts.reduce(0) { $0 + $1.cents }
        let splitCents = totalCents - tipOutCents
        guard splitCents >= 0 else {
            throw TipError.tipOutTooLarge(
                tipOut: ResultFormatter.money(tipOutCents, currency),
                tips: ResultFormatter.money(totalCents, currency)
            )
        }

        let shares = share(splitCents, byMinutes: employees.map(\.totalMinutes))

        let payouts = employees.indices.map { index in
            Payout(
                id: index,
                employee: employees[index],
                cents: shares[index],
                percentHundredths: splitCents > 0
                    ? roundedDivision(shares[index] * 10_000, by: splitCents)
                    : 0
            )
        }
        return TipDistribution(
            totalCents: totalCents,
            totalMinutes: totalMinutes,
            centsPerHour: roundedDivision(splitCents * 60, by: totalMinutes),
            payouts: payouts,
            currency: currency,
            tipOuts: tipOuts
        )
    }

    /// Rounds every share down, then hands the leftover pennies to whoever lost
    /// the largest fraction. Ties go to whoever is listed first.
    static func share(_ cents: Int, byMinutes minutes: [Int]) -> [Int] {
        let totalMinutes = minutes.reduce(0, +)
        guard totalMinutes > 0 else { return minutes.map { _ in 0 } }

        var shares = minutes.map { cents * $0 / totalMinutes }
        let remainders = minutes.map { cents * $0 % totalMinutes }
        let leftover = cents - shares.reduce(0, +)
        let order = minutes.indices.sorted {
            remainders[$0] != remainders[$1] ? remainders[$0] > remainders[$1] : $0 < $1
        }
        for index in order.prefix(leftover) {
            shares[index] += 1
        }
        return shares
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
