import Foundation
import Observation

struct TeamMember: Codable, Identifiable, Hashable {
    let name: String

    var id: String { name }
}

/// Keeps the names used before, so they can be chosen instead of typed again.
@Observable
final class TeamStore {
    private(set) var members: [TeamMember] = []
    var errorMessage: String?

    private let fileURL: URL

    init(fileURL: URL = URL.documentsDirectory.appending(path: "team.json")) {
        self.fileURL = fileURL
        load()
    }

    /// Blank names and names already in the list are skipped.
    func add(_ text: String) {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !contains(name) else { return }

        let sorted = (members + [TeamMember(name: name)]).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        save(sorted, problem: "\(name) couldn't be added to your saved names. Your iPhone may be out of storage.")
    }

    func delete(_ member: TeamMember) {
        let remaining = members.filter { $0 != member }
        save(remaining, problem: "\(member.name) couldn't be deleted. Please try again.")
    }

    private func contains(_ name: String) -> Bool {
        members.contains { $0.name.lowercased() == name.lowercased() }
    }

    // Write the list to the phone first, and change the screen only if that worked.
    private func save(_ newMembers: [TeamMember], problem: String) {
        do {
            let data = try JSONEncoder().encode(newMembers)
            try data.write(to: fileURL, options: .atomic)
            members = newMembers
        } catch {
            errorMessage = problem
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        members = (try? JSONDecoder().decode([TeamMember].self, from: data)) ?? []
    }
}
