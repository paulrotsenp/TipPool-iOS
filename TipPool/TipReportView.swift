import SwiftUI

/// Adds up the saved splits between two dates.
struct TipReportView: View {
    let store: SavedSplitStore

    @State private var from = ShiftDay.working().adding(days: -13).date
    @State private var to = ShiftDay.working().date
    @State private var leftOut: Set<UUID> = []
    @State private var files: (pdf: URL, spreadsheet: URL)?
    @State private var errorMessage: String?

    private var splits: [SavedSplit] {
        let days = ShiftDay(date: from)...max(ShiftDay(date: from), ShiftDay(date: to))
        return store.savedSplits.filter { days.contains($0.day) }
    }

    private var counted: [SavedSplit] {
        splits.filter { !leftOut.contains($0.id) }
    }

    private var title: String {
        let dates = Date.FormatStyle(date: .abbreviated, time: .omitted)
        return "\(from.formatted(dates)) – \(to.formatted(dates))"
    }

    var body: some View {
        let reports = TipReport.make(from: counted)

        List {
            Section {
                DatePicker("From", selection: $from, in: ...to, displayedComponents: .date)
                DatePicker("To", selection: $to, in: from..., displayedComponents: .date)
            } footer: {
                Text("Only splits you saved are counted. One saved before 5 AM counts for the night before.")
            }
            .listRowBackground(Theme.card)

            ForEach(reports) { report in
                Section {
                    ForEach(report.rows) { row in
                        line(row.name, "\(row.shifts) \(row.shifts == 1 ? "shift" : "shifts") · \(time(row.minutes))", row.cents, report.currency)
                    }
                    line("Total", time(report.totalMinutes), report.totalCents, report.currency)
                        .bold()
                } header: {
                    Text(reports.count > 1 ? "Tips recorded, \(report.currency.label)" : "Tips recorded")
                } footer: {
                    Text(TipReportFiles.note)
                }
                .listRowBackground(Theme.card)
            }

            if let files, !reports.isEmpty {
                Section {
                    ShareLink(item: files.pdf) { Label("Share PDF", systemImage: "doc.richtext") }
                    ShareLink(item: files.spreadsheet) { Label("Share spreadsheet", systemImage: "tablecells") }
                }
                .listRowBackground(Theme.card)
            }

            if !splits.isEmpty {
                Section {
                    ForEach(splits) { split in
                        Toggle(isOn: isCounted(split)) {
                            Text(split.day.longText)
                            Text(ResultFormatter.money(split.result.totalCents, split.result.currency))
                        }
                        .tint(Theme.selectedGreen)
                    }
                } header: {
                    Text("Saved splits")
                } footer: {
                    Text("Turn one off to leave it out, for example if you saved the same shift twice.")
                }
                .listRowBackground(Theme.card)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .overlay {
            if splits.isEmpty {
                ContentUnavailableView("No saved splits in these dates", systemImage: "calendar")
                    .allowsHitTesting(false)
            }
        }
        .navigationTitle("Tip Report")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar { ScreenTitle("Tip Report") }
        .messageAlert($errorMessage)
        .onChange(of: reports, initial: true) { _, newReports in makeFiles(newReports) }
        .onChange(of: title) { makeFiles(reports) }
    }

    private func line(_ name: String, _ details: String, _ cents: Int, _ currency: Currency) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .foregroundStyle(Theme.primaryText)
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 8)
            Text(ResultFormatter.money(cents, currency))
                .foregroundStyle(Theme.primaryGreen)
        }
        .accessibilityElement(children: .combine)
    }

    private func time(_ minutes: Int) -> String {
        ResultFormatter.time(hours: minutes / 60, minutes: minutes % 60)
    }

    private func isCounted(_ split: SavedSplit) -> Binding<Bool> {
        Binding(
            get: { !leftOut.contains(split.id) },
            set: { isOn in
                if isOn { leftOut.remove(split.id) } else { leftOut.insert(split.id) }
            }
        )
    }

    private func makeFiles(_ reports: [TipReport]) {
        guard !reports.isEmpty else { return }

        do {
            files = try TipReportFiles.write(reports, title: title, name: "Tips \(ShiftDay(date: from).shortText) - \(ShiftDay(date: to).shortText)")
        } catch {
            files = nil
            errorMessage = "The report files couldn't be made. Your iPhone may be out of storage."
        }
    }
}
