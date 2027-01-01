import Foundation
import Observation

struct TeamMember: Codable, Identifiable, Hashable {
    let name: String

    /// The tip out role, or nil for someone who splits the tips.
    var tipOutRoleID: UUID?

    var id: String { name }
}

/// Keeps the names used before, so they can be chosen instead of typed again.
@Observable
final class TeamStore {
    private(set) var members: [TeamMember] = []
    var errorMessage: String?

    private let file: JSONFile<[TeamMember]>

    init(fileURL: URL = URL.documentsDirectory.appending(path: "team.json")) {
        file = JSONFile(url: fileURL)
        members = file.load() ?? []
    }

    /// Adds a new name. For a name already in the list, only the role is updated.
    func add(_ text: String, tipOutRoleID: UUID? = nil) {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        var updated = members
        if let index = updated.firstIndex(where: { $0.name.lowercased() == name.lowercased() }) {
            updated[index].tipOutRoleID = tipOutRoleID
        } else {
            updated.append(TeamMember(name: name, tipOutRoleID: tipOutRoleID))
            updated.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        if updated != members {
            save(updated, problem: "\(name) couldn't be added to your saved names. Your iPhone may be out of storage.")
        }
    }

    func delete(_ member: TeamMember) {
        save(members.filter { $0.id != member.id }, problem: "\(member.name) couldn't be deleted. Please try again.")
    }

    // Write the list to the phone first, and change the screen only if that worked.
    private func save(_ newMembers: [TeamMember], problem: String) {
        do {
            try file.save(newMembers)
            members = newMembers
        } catch {
            errorMessage = problem
        }
    }
}
