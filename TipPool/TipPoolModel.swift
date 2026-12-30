import Foundation
import Observation

struct EmployeeEntry: Identifiable, Equatable {
    let id = UUID()
    var name = ""
    var tips = ""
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

    /// True when at least one employee has tips typed in.
    var hasEmployeeTips: Bool {
        employees.contains { !isBlank($0.tips) }
    }

    /// The employees' tips added together, in cents. An empty box counts as zero.
    func addEmployeeTips() throws -> Int {
        var totalCents = 0

        for employee in employees {
            if !isBlank(employee.tips) {
                totalCents += try InputParser.cents(from: employee.tips)
            }
        }

        return totalCents
    }

    /// Stops the split when someone has tips but no working time,
    /// because that person would get nothing.
    private func checkMissingHours(_ staff: [Employee]) throws {
        var names: [String] = []

        for (entry, employee) in zip(employees, staff) {
            if !isBlank(entry.tips) {
                let tips = try InputParser.cents(from: entry.tips)

                if tips > 0 && employee.hours == 0 && employee.minutes == 0 {
                    names.append(employee.name)
                }
            }
        }

        if !names.isEmpty {
            throw TipError.missingHours(names: names)
        }
    }

    private func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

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
            // Use the employees' tips if there are any, otherwise the typed total.
            let cents = hasEmployeeTips
                ? try addEmployeeTips()
                : try InputParser.cents(from: totalTips)

            let staff = try employees.enumerated().map { index, entry in
                let name = entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
                return Employee(
                    name: name.isEmpty ? "Employee \(index + 1)" : name,
                    hours: try InputParser.wholeNumber(from: entry.hours),
                    minutes: try InputParser.wholeNumber(from: entry.minutes)
                )
            }
            try checkMissingHours(staff)
            result = try TipCalculator.distribute(totalCents: cents, among: staff)
        } catch {
            errorMessage = (error as? TipError)?.message ?? "Something went wrong. Check the tips and hours, then try again."
        }
    }

    func reset() {
        totalTips = ""
        employees = [EmployeeEntry(), EmployeeEntry()]
        result = nil
    }
}
