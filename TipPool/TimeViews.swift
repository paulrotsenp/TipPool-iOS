import SwiftUI

/// A box that shows a time, and opens a time picker when tapped.
struct TimeBox: View {
    let title: String
    let time: ShiftTime?
    let suggestion: ShiftTime
    var emptyText = "Choose"
    let onPick: (ShiftTime) -> Void

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "clock")
                    .foregroundStyle(Theme.primaryGreen)
                    .accessibilityHidden(true)
                Text(title)
                Spacer(minLength: 0)
                Text(time?.text ?? emptyText)
                    .fontWeight(.semibold)
                    .foregroundStyle(time == nil ? Theme.secondaryText : Theme.primaryText)
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .inputBox()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isPicking) {
            TimePickerSheet(title: title, time: time ?? suggestion, onPick: onPick)
        }
    }
}

/// Buttons for the usual end times, and one more for any other time.
struct EndTimeButtons: View {
    let time: ShiftTime?
    let onPick: (ShiftTime) -> Void

    @State private var isPicking = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: textSize.isAccessibilitySize ? 200 : 96), spacing: 10)]

        VStack(spacing: 10) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(ShiftTime.usualEnds, id: \.self) { end in
                    button(end.text, isSelected: end == time) { onPick(end) }
                }
            }
            button(otherTime?.text ?? "Other time", isSelected: otherTime != nil) { isPicking = true }
        }
        .sheet(isPresented: $isPicking) {
            TimePickerSheet(title: "Shift End", time: time ?? ShiftTime(hour: 22), onPick: onPick)
        }
    }

    /// The chosen time when none of the buttons has it.
    private var otherTime: ShiftTime? {
        guard let time, !ShiftTime.usualEnds.contains(time) else { return nil }
        return time
    }

    private func button(_ text: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12)

        return Button(action: action) {
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : Theme.primaryText)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(isSelected ? Theme.selectedGreen : Theme.card, in: shape)
                .overlay(shape.stroke(Theme.border, lineWidth: isSelected ? 0 : 1))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct TimePickerSheet: View {
    let title: String
    let onPick: (ShiftTime) -> Void

    @State private var date: Date
    @Environment(\.dismiss) private var dismiss

    init(title: String, time: ShiftTime, onPick: @escaping (ShiftTime) -> Void) {
        self.title = title
        self.onPick = onPick
        _date = State(initialValue: time.date)
    }

    var body: some View {
        NavigationStack {
            DatePicker(title, selection: $date, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Set") {
                            onPick(ShiftTime(date: date))
                            dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.medium])
    }
}
