import Foundation
import Observation

/// What one role got before the split.
struct TipOut: Codable, Hashable {
    let name: String
    let cents: Int
}

enum TipOutKind: String, Codable, CaseIterable {
    case percent
    case amount
}

/// A role that gets a share before the rest is split by hours, like the bussers.
struct TipOutRole: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var kind = TipOutKind.percent

    /// Hundredths of a percent, or cents. So 250 is 2.5% or 2.50.
    var value = 0

    /// Off when nobody works this role tonight. The value is kept for next time.
    var isOn = false

    /// The cents this role gets from the tips, rounded to the nearest cent.
    func cents(from totalCents: Int) -> Int {
        switch kind {
        case .percent: return (totalCents * value + 5_000) / 10_000
        case .amount: return value
        }
    }
}

/// Remembers the tip out for the next shift.
@Observable
final class TipOutStore {
    private(set) var roles: [TipOutRole]
    var errorMessage: String?

    private let file: JSONFile<[TipOutRole]>

    init(fileURL: URL = URL.documentsDirectory.appending(path: "tipOut.json")) {
        file = JSONFile(url: fileURL)
        roles = file.load() ?? ["Bussers", "Bartender", "Host"].map { TipOutRole(name: $0) }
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
