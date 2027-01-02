import SwiftUI

/// The private list of what the owner of the phone took home, with a total for each month.
struct MyTipsView: View {
    let store: MyTipsStore
    let reminders: ReminderStore
    let currency: Currency

    @State private var date = Day.ofShift().date
    @State private var amount = ""
    @State private var typingMistake: String?
    @State private var isShowingReminder = false
    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        List {
            Section {
                DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)

                HStack {
                    Text("Took home")
                        .accessibilityHidden(true)
                    TextField("Took home", text: $amount, prompt: Text("0.00"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .focused($isTyping)
                        .accessibilityLabel("Took home")
                }

                Button(action: add) {
                    Label("Add to My Tips", systemImage: "plus")
                        .fontWeight(.semibold)
                        .foregroundStyle(isBlank ? Theme.secondaryText : Theme.primaryGreen)
                        .frame(maxWidth: .infinity)
                }
                .disabled(isBlank)
            } footer: {
                Text("This list stays on this iPhone. TipSera never sees it.")
            }
            .listRowBackground(Theme.card)

            Section {
                Button {
                    isShowingReminder = true
                } label: {
                    HStack {
                        LabeledContent("Reminder", value: reminders.reminder.summary)
                        SettingsArrow()
                    }
                    .foregroundStyle(Theme.primaryText)
                    .contentShape(Rectangle())
                }
            }
            .listRowBackground(Theme.card)

            ForEach(store.months) { month in
                Section {
                    ForEach(month.tips) { tip in
                        row(tip)
                    }
                } header: {
                    header(of: month)
                }
                .listRowBackground(Theme.card)
            }
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("My Tips")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar {
            ScreenTitle("My Tips")

            // The number keypad has no return key.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isTyping = false }
            }
        }
        .messageAlert($typingMistake)
        .navigationDestination(isPresented: $isShowingReminder) {
            ReminderView(store: reminders)
        }
        // A tapped reminder comes back to this list.
        .onChange(of: reminders.tapCount) { isShowingReminder = false }
    }

    private func header(of month: MyTipsMonth) -> some View {
        // Very large text needs two lines.
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))

        return layout {
            Text(month.id.date.formatted(.dateTime.month(.wide).year()))
                .foregroundStyle(Theme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(month.total)
                .foregroundStyle(Theme.primaryGreen)
        }
        .font(.title3.weight(.heavy))
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func row(_ tip: MyTip) -> some View {
        HStack {
            Text(tip.day.date.formatted(.dateTime.weekday().month().day()))
            Spacer(minLength: 8)
            Text(ResultFormatter.money(tip.cents, tip.currency))
                .fontWeight(.semibold)
        }
        .foregroundStyle(Theme.primaryText)
        .accessibilityElement(children: .combine)
        // Swipe left to delete an amount.
        .swipeActions {
            Button("Delete", role: .destructive) { store.delete(tip) }
        }
    }

    private var isBlank: Bool {
        amount.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func add() {
        isTyping = false

        do {
            let cents = try InputParser.cents(from: amount)
            if store.add(MyTip(day: Day(date), cents: cents, currency: currency)) {
                amount = ""
                date = Day.ofShift().date
            }
        } catch {
            typingMistake = (error as? TipError)?.message
        }
    }
}

/// The button under the results that saves one person's share to My Tips.
struct AddToMyTipsButton: View {
    let result: TipDistribution
    let store: MyTipsStore

    @State private var added: MyTip?
    @State private var waiting: MyTip?

    var body: some View {
        Menu {
            Section("Which one are you?") {
                ForEach(Array(result.shares.enumerated()), id: \.offset) { _, share in
                    Button("\(share.name) · \(ResultFormatter.money(share.cents, result.currency))") {
                        choose(share)
                    }
                }
            }
        } label: {
            Label(title, systemImage: isAdded ? "checkmark" : "person.crop.circle.badge.plus")
        }
        .menuStyle(.button)
        .buttonStyle(.outlinedAction)
        .disabled(isAdded)
        .opacity(isAdded ? 0.6 : 1)
        .alert("Already in My Tips", isPresented: isAsking, presenting: waiting) { tip in
            Button("Cancel", role: .cancel) {}
            Button("Add Another") { add(tip) }
            if let old = onlyTip(on: tip.day) {
                Button("Replace It") { add(tip, replacing: old) }
            }
        } message: { tip in
            Text(question(about: tip))
        }
    }

    private var isAdded: Bool {
        added.map { store.tips.contains($0) } ?? false
    }

    private var title: String {
        guard let added, isAdded else { return "Add to My Tips" }
        return "\(ResultFormatter.money(added.cents, added.currency)) added for \(dayText(added.day))"
    }

    /// Asks first when that day has an amount, so a corrected split isn't counted twice.
    private func choose(_ share: TipDistribution.Share) {
        let tip = MyTip(day: Day.ofShift(), cents: share.cents, currency: result.currency)

        if store.tips(on: tip.day).isEmpty {
            add(tip)
        } else {
            waiting = tip
        }
    }

    private func add(_ tip: MyTip, replacing old: MyTip? = nil) {
        if store.add(tip, replacing: old) {
            added = tip
        }
    }

    private func onlyTip(on day: Day) -> MyTip? {
        let tips = store.tips(on: day)
        return tips.count == 1 ? tips.first : nil
    }

    private func question(about tip: MyTip) -> String {
        let amounts = store.tips(on: tip.day)
            .map { ResultFormatter.money($0.cents, $0.currency) }
            .joined(separator: " and ")
        return "You already have \(amounts) for \(dayText(tip.day))."
    }

    private func dayText(_ day: Day) -> String {
        day.date.formatted(.dateTime.month().day())
    }

    private var isAsking: Binding<Bool> {
        Binding(
            get: { waiting != nil },
            set: { if !$0 { waiting = nil } }
        )
    }
}
