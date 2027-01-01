import Foundation
import Observation

struct EmployeeEntry: Identifiable, Equatable {
    let id = UUID()
    var name = ""
    var tips = ""
    var hours = ""
    var minutes = ""

    /// Only for someone who started at a different time than everyone else.
    var startTime: ShiftTime?
    var endTime: ShiftTime?

    /// Set for a busser, bartender or host. Everyone else splits the tips.
    var tipOutRoleID: UUID?

    var hasInput: Bool {
        [name, tips, hours, minutes].contains { !isBlank($0) }
    }

    /// Fills in the hours and minutes once the start and the end are both known.
    mutating func fillHours(shiftStart: ShiftTime?) {
        guard let start = startTime ?? shiftStart, let end = endTime else { return }

        let worked = start.minutesUntil(end)
        hours = String(worked / 60)
        minutes = String(worked % 60)
    }

    // Typed hours replace the start and end times.
    mutating func typeHours(_ text: String) {
        guard text != hours else { return }
        hours = text
        clearTimes()
    }

    mutating func typeMinutes(_ text: String) {
        guard text != minutes else { return }
        minutes = text
        clearTimes()
    }

    private mutating func clearTimes() {
        startTime = nil
        endTime = nil
    }
}

private func isBlank(_ text: String) -> Bool {
    text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
}

/// Where the total comes from: one typed amount, or each employee's tips added up.
enum TipMode {
    case pooled
    case individual
}

/// Everything the screen shows. Any edit clears the old results, so payouts
/// on screen always match the numbers above them.
@Observable
final class TipPoolModel {
    private(set) var tipMode = TipMode.pooled
    private(set) var currency = Currency.usd
    private(set) var totalTips = ""

    /// Who gets a share before the split by hours.
    private(set) var tipOutRoles: [TipOutRole] = []
    private(set) var foodSales = ""
    private(set) var liquorSales = ""
    private(set) var employees = [EmployeeEntry(), EmployeeEntry()]

    /// When the shift started. Counts for everyone without their own start time.
    private(set) var shiftStart: ShiftTime?
    private(set) var result: TipDistribution?
    var errorMessage: String?

    /// What to check before the split is calculated. Empty when there is nothing to ask.
    private(set) var questions: [String] = []

    /// The amount to split, in cents. Only the chosen mode counts.
    func totalCents() throws -> Int {
        switch tipMode {
        case .pooled:
            return try InputParser.cents(from: totalTips)
        case .individual:
            return try addEmployeeTips()
        }
    }

    /// Everyone's working time added together. A blank box counts as zero here.
    func totalMinutes() throws -> Int {
        var totalMinutes = 0

        for index in employees.indices {
            totalMinutes += try readEmployee(employees[index], number: index + 1).totalMinutes
        }

        return totalMinutes
    }

    /// True when Reset would clear something.
    var hasInput: Bool {
        !isBlank(totalTips) || !isBlank(foodSales) || !isBlank(liquorSales) || shiftStart != nil || employees.contains(where: \.hasInput)
    }

    /// The employees' tips added together, in cents. An empty box counts as zero,
    /// but at least one employee needs tips.
    private func addEmployeeTips() throws -> Int {
        guard employees.contains(where: { !isBlank($0.tips) }) else { throw TipError.missingTips }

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

        if tipMode == .pooled && totalCents == 0 {
            questions.append("The total tips are \(money(0)), so everyone gets \(money(0)).")
        }

        for (entry, employee) in zip(employees, staff) {
            // Tips typed for one person only count in Individual Tips.
            let isCounted = tipMode == .individual && !isBlank(entry.tips)
            let tips = isCounted ? try InputParser.cents(from: entry.tips) : 0

            if employee.totalMinutes == 0 {
                let collected = tips > 0 ? " but collected \(money(tips))" : ""
                questions.append("\(employee.name) worked 0 hours\(collected). They will get \(money(0)).")
            }

            // A wrong AM or PM makes a shift very long.
            if entry.endTime != nil && employee.totalMinutes > 16 * 60 {
                let time = ResultFormatter.time(hours: employee.hours, minutes: employee.minutes)
                questions.append("\(employee.name) worked \(time). Check the start and end times.")
            }

            // Someone with a tip out doesn't have to collect tips.
            if tipMode == .individual && tips == 0 && entry.tipOutRoleID == nil {
                questions.append(isBlank(entry.tips)
                    ? "\(employee.name) has no tips typed in, so they count as \(money(0))."
                    : "\(employee.name) collected \(money(0)) in tips.")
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

    func setTotalTips(_ text: String) {
        guard text != totalTips else { return }
        totalTips = text
        result = nil
    }

    /// Switching keeps everything typed in the other mode.
    func setTipMode(_ mode: TipMode) {
        guard mode != tipMode else { return }
        tipMode = mode
        result = nil
    }

    /// Checks what was typed for one employee, so a mistake is explained right away.
    /// Blank boxes are fine here, because they can be filled in later.
    func check(_ entry: EmployeeEntry) throws {
        if tipMode == .individual && !isBlank(entry.tips) {
            _ = try InputParser.cents(from: entry.tips)
        }

        if entry.endTime != nil && entry.startTime == nil && shiftStart == nil {
            throw TipError.missingStartTime
        }

        let employee = try readEmployee(entry, number: number(of: entry))
        try TipCalculator.checkWorkingTime(of: [employee])
    }

    /// Updates the employee, or adds them if they are new.
    func save(_ edited: EmployeeEntry) {
        var entry = edited

        // The first start time that is chosen counts for everyone.
        if let start = entry.startTime, shiftStart == nil {
            setShiftStart(start)
        }

        // Someone who starts with everyone else follows the shared time.
        if entry.startTime == shiftStart {
            entry.startTime = nil
        }

        guard let index = employees.firstIndex(where: { $0.id == entry.id }) else {
            employees.append(entry)
            result = nil
            return
        }

        // Saving without a change keeps the results.
        if employees[index] != entry {
            employees[index] = entry
            result = nil
        }
    }

    /// Works out the hours again for everyone who uses the shared start time.
    func setShiftStart(_ time: ShiftTime) {
        guard time != shiftStart else { return }
        shiftStart = time
        result = nil

        for index in employees.indices {
            employees[index].fillHours(shiftStart: time)
        }
    }

    /// Adds people from the saved names. Empty rows are filled first.
    func addEmployees(_ members: [TeamMember]) {
        for member in members where !isInShift(member.name) {
            let entry = EmployeeEntry(name: member.name, tipOutRoleID: member.tipOutRoleID)

            if let index = employees.firstIndex(where: { !$0.hasInput }) {
                employees[index] = entry
            } else {
                employees.append(entry)
            }
            result = nil
        }
    }

    func isInShift(_ name: String) -> Bool {
        employees.contains {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == name.lowercased()
        }
    }

    func setTipOutRoles(_ roles: [TipOutRole]) {
        guard roles != tipOutRoles else { return }
        tipOutRoles = roles
        result = nil
    }

    func setSales(food: String, liquor: String) {
        guard food != foodSales || liquor != liquorSales else { return }
        foodSales = food
        liquorSales = liquor
        result = nil
    }

    private func readAmounts(tips: Int) throws -> ShiftAmounts {
        ShiftAmounts(
            tips: tips,
            foodSales: isBlank(foodSales) ? nil : try InputParser.cents(from: foodSales),
            liquorSales: isBlank(liquorSales) ? nil : try InputParser.cents(from: liquorSales)
        )
    }

    /// The roles that are turned on. People with the same role share its amount by hours.
    private func tipOuts(from tips: Int, staff: [Employee]) throws -> [TipOut] {
        let amounts = try readAmounts(tips: tips)

        return try tipOutRoles.filter(\.isOn).map { role in
            let cents = try role.cents(from: amounts)
            let people = zip(employees, staff).filter { $0.0.tipOutRoleID == role.id }.map(\.1)
            let minutes = people.map(\.totalMinutes)

            if !people.isEmpty && minutes.reduce(0, +) == 0 {
                throw TipError.noTipOutHours(role: role.name)
            }

            let shares = TipCalculator.share(cents, byMinutes: minutes)
            return TipOut(name: role.name, cents: cents, people: zip(people, shares).map { person, share in
                TipOut.Share(name: person.name, minutes: person.totalMinutes, cents: share)
            })
        }
    }

    /// Someone whose role is off would get nothing, so the split stops.
    private func checkTipOutRoles(_ staff: [Employee]) throws {
        for (entry, employee) in zip(employees, staff) {
            if let id = entry.tipOutRoleID, !tipOutRoles.contains(where: { $0.id == id && $0.isOn }) {
                throw TipError.tipOutIsOff(name: employee.name)
            }
        }
    }

    func tipOutRole(_ id: UUID?) -> TipOutRole? {
        tipOutRoles.first { $0.id == id }
    }

    /// What the Tip Out button shows, like $45.00, or the roles while a number is missing.
    var tipOutSummary: String {
        let roles = tipOutRoles.filter(\.isOn)
        if roles.isEmpty { return "None" }

        guard let amounts = try? readAmounts(tips: (try? totalCents()) ?? 0),
              let cents = try? roles.map({ try $0.cents(from: amounts) })
        else { return roles.map(\.name).joined(separator: ", ") }

        return money(cents.reduce(0, +))
    }

    /// Changes the sign only. The amounts are not converted.
    func setCurrency(_ newCurrency: Currency) {
        guard newCurrency != currency else { return }
        currency = newCurrency
        result = nil
    }

    func money(_ cents: Int) -> String {
        ResultFormatter.money(cents, currency)
    }

    func message(for error: Error) -> String {
        (error as? TipError)?.message ?? "Something went wrong. Check the tips and hours, then try again."
    }

    /// The line under the name: the working time, and the tips in Individual Tips.
    func details(of entry: EmployeeEntry) -> String {
        let role = tipOutRole(entry.tipOutRoleID).map { $0.name + " · " } ?? ""
        let time = role + workingTime(of: entry)
        guard tipMode == .individual else { return time + shiftTimes(of: entry) }

        let cents = try? InputParser.cents(from: entry.tips)
        let tips = cents.map { money($0) + " tips" } ?? "No tips yet"
        return time + " · " + tips + shiftTimes(of: entry)
    }

    /// A second line with the start and end, or nothing when the hours were typed.
    private func shiftTimes(of entry: EmployeeEntry) -> String {
        guard let start = entry.startTime ?? shiftStart, let end = entry.endTime else { return "" }
        return "\n\(start.text) – \(end.text)"
    }

    private func workingTime(of entry: EmployeeEntry) -> String {
        if isBlank(entry.hours) && isBlank(entry.minutes) {
            return "No hours yet"
        }

        guard let employee = try? readEmployee(entry, number: 1) else { return "Check the hours" }
        return ResultFormatter.time(hours: employee.hours, minutes: employee.minutes)
    }

    /// The typed name, or "Employee 2" while the name is blank.
    func displayName(of entry: EmployeeEntry) -> String {
        displayName(of: entry, number: number(of: entry))
    }

    private func displayName(of entry: EmployeeEntry, number: Int) -> String {
        let name = entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Employee \(number)" : name
    }

    /// The place in the list, starting at 1. A new employee gets the next number.
    private func number(of entry: EmployeeEntry) -> Int {
        (employees.firstIndex { $0.id == entry.id } ?? employees.count) + 1
    }

    private func readEmployee(_ entry: EmployeeEntry, number: Int) throws -> Employee {
        Employee(
            name: displayName(of: entry, number: number),
            hours: try InputParser.hours(from: entry.hours),
            minutes: try InputParser.wholeNumber(from: entry.minutes)
        )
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
            let cents = try totalCents()
            let staff = try employees.enumerated().map { index, entry in
                try readEmployee(entry, number: index + 1)
            }
            try checkMissingHours(staff)
            try checkTipOutRoles(staff)
            try TipCalculator.checkWorkingTime(of: staff)

            let distribution = try TipCalculator.distribute(
                totalCents: cents,
                among: zip(employees, staff).filter { $0.0.tipOutRoleID == nil }.map(\.1),
                currency: currency,
                tipOuts: tipOuts(from: cents, staff: staff)
            )

            if !isConfirmed {
                questions = try findQuestions(staff, totalCents: cents)
                if cents > 0 && distribution.splitCents == 0 {
                    questions.append("The tip out takes all the tips, so nothing is left to split.")
                }
            }

            if questions.isEmpty {
                result = distribution
            }
        } catch {
            errorMessage = message(for: error)
        }
    }

    /// Clears what was typed. The chosen mode stays.
    func reset() {
        totalTips = ""
        foodSales = ""
        liquorSales = ""
        shiftStart = nil
        employees = [EmployeeEntry(), EmployeeEntry()]
        result = nil
        questions = []
    }
}
