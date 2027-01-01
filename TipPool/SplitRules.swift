import Foundation
import Observation

/// A job in the restaurant, like server or busser.
struct Role: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""

    /// In Points, an hour with 10 points earns twice as much as an hour with 5.
    var points = 1

    /// In Percentages, this part of the pool goes to everyone with the role together.
    var percent = 0

    /// In the US, managers can't take money from a tip pool.
    var isManager = false
}

enum SplitMethod: String, Codable, CaseIterable {
    case hours = "Hours"
    case points = "Points"
    case percentages = "Percentages"

    var explanation: String {
        switch self {
        case .hours:
            return "Everyone earns the same for each hour. Roles don't change the split."
        case .points:
            return "Hours count more for roles with more points. An hour with 10 points earns twice as much as an hour with 5."
        case .percentages:
            return "Each role gets its part of the pool, split by hours among the people with that role. When nobody works a role, its part goes to the other roles."
        }
    }
}

struct SplitRules: Codable, Equatable {
    var method = SplitMethod.hours
    var roles: [Role] = []

    var totalPercent: Int {
        roles.reduce(0) { $0 + $1.percent }
    }

    func role(_ id: UUID?) -> Role? {
        roles.first { $0.id == id }
    }
}

/// Keeps the roles and the chosen way to split.
@Observable
final class RulesStore {
    private(set) var rules = SplitRules()
    var errorMessage: String?

    private let file: JSONFile<SplitRules>

    init(fileURL: URL = URL.documentsDirectory.appending(path: "splitRules.json")) {
        file = JSONFile(url: fileURL)
        rules = file.load() ?? SplitRules()
    }

    func setMethod(_ method: SplitMethod) {
        var updated = rules
        updated.method = method
        save(updated)
    }

    /// Updates the role, or adds it if it is new.
    func saveRole(_ role: Role) {
        var updated = rules

        if let index = updated.roles.firstIndex(where: { $0.id == role.id }) {
            updated.roles[index] = role
        } else {
            updated.roles.append(role)
        }

        save(updated)
    }

    func deleteRole(_ role: Role) {
        var updated = rules
        updated.roles.removeAll { $0.id == role.id }

        // Without roles, only hours can count.
        if updated.roles.isEmpty {
            updated.method = .hours
        }

        save(updated)
    }

    func isNameTaken(_ name: String, by role: Role) -> Bool {
        rules.roles.contains { $0.id != role.id && $0.name.lowercased() == name.lowercased() }
    }

    private func save(_ updated: SplitRules) {
        do {
            try file.save(updated)
            rules = updated
        } catch {
            errorMessage = "Your roles couldn't be saved. Your iPhone may be out of storage."
        }
    }
}
