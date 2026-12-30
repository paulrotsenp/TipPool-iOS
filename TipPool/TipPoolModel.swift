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

    /// What to check before the split is calculated. Empty when there is nothing to ask.
    private(set) var questions: [String] = []

    /// True when at least one employee has tips typed in.
    var hasEmployeeTips: Bool {
        employees.contains { !isBlank($0.tips) }
    }

    /// True when Reset would clear something.
    var hasInput: Bool {
        !isBlank(totalTips) || employees.contains {
            !isBlank($0.name) || !isBlank($0.tips) || !isBlank($0.hours) || !isBlank($0.minutes)
        }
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

    /// Stops the split when someone's working time is blank. A typed 0 is an answer, a blank is not.
    private func checkMissingHours(_ staff: [Employee]) throws {
        var names: [String] = []

        for (entry, employee) in zip(employees, staff) {
            if isBlank(entry.hours) && isBlank(entry.minutes) {
                names.append(employee.name)
            }
        }

        if !names.isEmpty {
            throw TipError.missingHours(names: names)
        }
    }

    /// Things that are allowed but could be a mistake, one sentence each.
    private func findQuestions(_ staff: [Employee], totalCents: Int) throws -> [String] {
        var questions: [String] = []

        if !hasEmployeeTips && totalCents == 0 {
            questions.append("The total tips are $0.00, so everyone gets $0.00.")
        }

        for (entry, employee) in zip(employees, staff) {
            let tips = isBlank(entry.tips) ? 0 : try InputParser.cents(from: entry.tips)

            if employee.totalMinutes == 0 {
                let collected = tips > 0 ? " but collected \(ResultFormatter.money(tips))" : ""
                questions.append("\(employee.name) worked 0 hours\(collected). They will get $0.00.")
            }

            if hasEmployeeTips && tips == 0 {
                questions.append(isBlank(entry.tips)
                    ? "\(employee.name) has no tips typed in, so they count as $0.00."
                    : "\(employee.name) collected $0.00 in tips.")
            }
        }

        return questions + findSameNames(staff)
    }

    private func findSameNames(_ staff: [Employee]) -> [String] {
        var questions: [String] = []
        var counts: [String: Int] = [:]

        for employee in staff {
            let name = employee.name.lowercased()
            counts[name, default: 0] += 1

            // Ask once for each repeated name.
            if counts[name] == 2 {
                questions.append("More than one person is named \(employee.name). Add a last name to tell them apart.")
            }
        }

        return questions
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
        calculate(isConfirmed: false)
    }

    /// The user checked the questions and wants to continue.
    func confirmQuestions() {
        calculate(isConfirmed: true)
    }

    func dismissQuestions() {
        questions = []
    }

    private func calculate(isConfirmed: Bool) {
        result = nil
        questions = []

        do {
            // Use the employees' tips if there are any, otherwise the typed total.
            let cents = hasEmployeeTips
                ? try addEmployeeTips()
                : try InputParser.cents(from: totalTips)

            let staff = try employees.enumerated().map { index, entry in
                let name = entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
                return Employee(
                    name: name.isEmpty ? "Employee \(index + 1)" : name,
                    hours: try InputParser.hours(from: entry.hours),
                    minutes: try InputParser.wholeNumber(from: entry.minutes)
                )
            }
            try checkMissingHours(staff)
            let distribution = try TipCalculator.distribute(totalCents: cents, among: staff)

            if !isConfirmed {
                questions = try findQuestions(staff, totalCents: cents)
            }

            if questions.isEmpty {
                result = distribution
            }
        } catch {
            errorMessage = (error as? TipError)?.message ?? "Something went wrong. Check the tips and hours, then try again."
        }
    }

    func reset() {
        totalTips = ""
        employees = [EmployeeEntry(), EmployeeEntry()]
        result = nil
        questions = []
    }
}
