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
            input("Enter employee name", text: $name)
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()

            label("Tips Collected")
                .padding(.top, 8)
            input("$0.00", text: $tips)
                .keyboardType(.decimalPad)
                .accessibilityLabel("Tips Collected")

            label("Working Time")
                .padding(.top, 8)
            HStack(spacing: 12) {
                input("Hours", text: $hours)
                    .keyboardType(.numberPad)
                input("Minutes", text: $minutes)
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

    private func input(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text, prompt: Text(title).foregroundStyle(Theme.secondaryText))
            .focused(isTyping)
            .inputBox()
    }
}
