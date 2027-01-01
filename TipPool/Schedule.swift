import Foundation
import Observation

/// One person's planned shift.
struct PlannedShift: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var day: ShiftDay
    var start: ShiftTime

    /// Nil when the person works until closing.
    var end: ShiftTime?

    var timeText: String {
        "\(start.text) – \(end?.text ?? "close")"
    }
}

@Observable
final class ScheduleStore {
    private(set) var shifts: [PlannedShift] = []
    var errorMessage: String?

    private let file: JSONFile<[PlannedShift]>

    init(fileURL: URL = URL.documentsDirectory.appending(path: "schedule.json")) {
        file = JSONFile(url: fileURL)
        shifts = file.load() ?? []
    }

    /// The earliest start comes first.
    func shifts(on day: ShiftDay) -> [PlannedShift] {
        shifts.filter { $0.day == day }.sorted {
            ($0.start.minutes, $0.name.lowercased()) < ($1.start.minutes, $1.name.lowercased())
        }
    }

    /// A person can have one shift a day, so their hours are never counted twice.
    func hasShift(_ name: String, on day: ShiftDay, except id: UUID? = nil) -> Bool {
        shifts.contains { $0.id != id && $0.day == day && $0.name.lowercased() == name.lowercased() }
    }

    /// Updates shifts that are already in the schedule and adds the new ones.
    func save(_ changed: [PlannedShift]) {
        let ids = Set(changed.map(\.id))
        write(shifts.filter { !ids.contains($0.id) } + changed)
    }

    func delete(_ shift: PlannedShift) {
        write(shifts.filter { $0.id != shift.id })
    }

    /// The week as a text message. Days without shifts are left out.
    func message(for week: [ShiftDay]) -> String {
        var message = "Schedule, \(week[0].shortText) – \(week[6].shortText)"

        for day in week {
            let planned = shifts(on: day)
            if planned.isEmpty { continue }

            message += "\n\n" + day.longText
            for shift in planned {
                message += "\n\(shift.name): \(shift.timeText)"
            }
        }

        return message
    }

    private func write(_ updated: [PlannedShift]) {
        do {
            try file.save(updated)
            shifts = updated
        } catch {
            errorMessage = "The schedule couldn't be saved. Your iPhone may be out of storage."
        }
    }
}
