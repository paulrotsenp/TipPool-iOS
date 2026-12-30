import SwiftUI

struct EmployeeCard: View {
    @Binding var name: String
    @Binding var tips: String
    @Binding var hours: String
    @Binding var minutes: String
    var isTyping: FocusState<Bool>.Binding
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            label("Employee Name")
            input("Enter employee name", label: "Employee Name", text: $name)
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .onChange(of: name) { _, newName in
                    name = InputParser.nameOnly(newName)
                }

            label("Tips Collected")
                .padding(.top, 8)
            input("$0.00", label: "Tips Collected", text: $tips)
                .keyboardType(.decimalPad)

            label("Working Time")
                .padding(.top, 8)
            HStack(spacing: 12) {
                input("Hours", label: "Hours", text: $hours)
                    .keyboardType(.numberPad)
                input("Minutes", label: "Minutes", text: $minutes)
                    .keyboardType(.numberPad)
            }

            Button("Remove Employee", action: onRemove)
                .buttonStyle(.deleteAction)
                .padding(.top, 4)
        }
        .card()
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.bold())
            .foregroundStyle(Theme.primaryText)
    }

    // VoiceOver reads the label aloud, because the hint disappears once text is typed.
    private func input(_ hint: String, label: String, text: Binding<String>) -> some View {
        TextField(label, text: text, prompt: Text(hint).foregroundStyle(Theme.secondaryText))
            .focused(isTyping)
            .accessibilityLabel(label)
            .inputBox()
    }
}
