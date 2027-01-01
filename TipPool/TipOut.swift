import Foundation
import Observation

/// What one role got before the split, and how its people shared it.
struct TipOut: Codable, Hashable {
    struct Share: Codable, Hashable {
        let name: String
        let minutes: Int
        let cents: Int
    }

    let name: String
    let cents: Int

    /// Empty when nobody in the list has this role.
    var people: [Share] = []
}

/// What a tip out is based on.
enum TipOutKind: String, Codable, CaseIterable {
    case foodSales
    case liquorSales
    case allSales
    case tips
    case amount

    var label: String {
        switch self {
        case .foodSales: return "% of food sales"
        case .liquorSales: return "% of liquor sales"
        case .allSales: return "% of all sales"
        case .tips: return "% of the tips"
        case .amount: return "Fixed amount"
        }
    }
}

/// The numbers of one shift, in cents. Sales are nil until they are typed.
struct ShiftAmounts {
    var tips = 0
    var foodSales: Int?
    var liquorSales: Int?
}

/// A role that gets a share before the rest is split by hours, like the bussers.
struct TipOutRole: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var kind: TipOutKind

    /// Hundredths of a percent, or cents. So 250 is 2.5% or 2.50.
    var value = 0

    /// Off when nobody works this role tonight. The value is kept for next time.
    var isOn = false

    /// The cents this role gets, rounded to the nearest cent.
    func cents(from amounts: ShiftAmounts) throws -> Int {
        switch kind {
        case .foodSales: return percentage(of: try food(amounts))
        case .liquorSales: return percentage(of: try liquor(amounts))
        case .allSales: return percentage(of: try food(amounts) + liquor(amounts))
        case .tips: return percentage(of: amounts.tips)
        case .amount: return value
        }
    }

    private func percentage(of cents: Int) -> Int {
        (cents * value + 5_000) / 10_000
    }

    private func food(_ amounts: ShiftAmounts) throws -> Int {
        guard let sales = amounts.foodSales else { throw TipError.missingSales(kind: "food", role: name) }
        return sales
    }

    private func liquor(_ amounts: ShiftAmounts) throws -> Int {
        guard let sales = amounts.liquorSales else { throw TipError.missingSales(kind: "liquor", role: name) }
        return sales
    }
}

/// Remembers the roles and their percentages for the next shift.
@Observable
final class TipOutStore {
    private(set) var roles: [TipOutRole]
    var errorMessage: String?

    private let file: JSONFile<[TipOutRole]>

    init(fileURL: URL = URL.documentsDirectory.appending(path: "tipOut.json")) {
        file = JSONFile(url: fileURL)
        roles = file.load() ?? [
            TipOutRole(name: "Bussers", kind: .foodSales),
            TipOutRole(name: "Bartender", kind: .liquorSales),
            TipOutRole(name: "Host", kind: .allSales),
        ]
    }

    func save(_ newRoles: [TipOutRole]) {
        do {
            try file.save(newRoles)
        } catch {
            errorMessage = "Your tip out couldn't be saved for next time. Your iPhone may be out of storage."
        }

        // Tonight's split can still use it.
        roles = newRoles
    }
}
