import Foundation
import Observation

struct EmployeeEntry: Identifiable, Equatable {
    let id = UUID()
    var name = ""
    var hours = ""
    var minutes = ""
}

/// Everything the screen shows. Any edit clears the old results, so payouts
/// on screen always match the numbers above them.
@Observable
final class TipPoolModel {
    private(set) var totalTips = ""
    private(set) var employees = [EmployeeEntry(), EmployeeEntry()]
    private(set) var result: TipDistribution?
    var errorMessage: String?

    func setTotalTips(_ text: String) {
        guard text != totalTips else { return }
        totalTips = text
        result = nil
    }

    func setField(_ field: WritableKeyPath<EmployeeEntry, String>, of id: UUID, to text: String) {
        guard let index = employees.firstIndex(where: { $0.id == id }),
              employees[index][keyPath: field] != text
        else { return }
        employees[index][keyPath: field] = text
        result = nil
    }

    func field(_ field: KeyPath<EmployeeEntry, String>, of id: UUID) -> String {
        employees.first { $0.id == id }?[keyPath: field] ?? ""
    }

    func addEmployee() {
        employees.append(EmployeeEntry())
        result = nil
    }

    func removeEmployee(_ id: UUID) {
        guard employees.count > 1 else {
            errorMessage = "At least one employee is required"
            return
        }
        employees.removeAll { $0.id == id }
        result = nil
    }

    func calculate() {
        result = nil
        do {
            let cents = try InputParser.cents(from: totalTips)
            let staff = try employees.enumerated().map { index, entry in
                let name = entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
                return Employee(
                    name: name.isEmpty ? "Employee \(index + 1)" : name,
                    hours: try InputParser.wholeNumber(from: entry.hours),
                    minutes: try InputParser.wholeNumber(from: entry.minutes)
                )
            }
            result = try TipCalculator.distribute(totalCents: cents, among: staff)
        } catch {
            errorMessage = (error as? TipError)?.message ?? "Please enter valid numbers"
        }
    }

    func reset() {
        totalTips = ""
        employees = [EmployeeEntry(), EmployeeEntry()]
        result = nil
    }
}
