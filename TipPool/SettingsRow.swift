import SwiftUI

/// A titled card with rows in it.
struct SettingsSection<Rows: View>: View {
    let title: String
    @ViewBuilder let rows: Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.subheadline.bold())
                .foregroundStyle(Theme.secondaryText)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 6)

            VStack(spacing: 0) { rows }
                .card(padding: 0)
        }
    }
}

/// The icon and name of one setting, with a control or an arrow on the right.
struct SettingsRow<Control: View>: View {
    let icon: String
    let title: String
    @ViewBuilder let control: Control

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // Very large text needs the whole width, so the control moves below it.
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.primaryGreen)
                    .frame(width: 30)
                    .accessibilityHidden(true)
                Text(title)
                    .foregroundStyle(Theme.primaryText)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            control
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
    }
}

extension SettingsRow where Control == SettingsArrow {
    /// A row that opens something.
    init(icon: String, title: String) {
        self.init(icon: icon, title: title) { SettingsArrow() }
    }
}

struct SettingsArrow: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.secondaryText)
            .accessibilityHidden(true)
    }
}

/// The line between two rows. It starts under the text, not under the icon.
struct SettingsDivider: View {
    var body: some View {
        Theme.border
            .frame(height: 1)
            .padding(.leading, 60)
            .padding(.trailing, 16)
    }
}

/// A box with the chosen value that opens a menu of all the choices.
struct SettingsMenu<Choice: Hashable>: View {
    let title: String
    let choices: [Choice]
    let label: (Choice) -> String
    @Binding var selection: Choice

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(choices, id: \.self) { Text(label($0)) }
            }
        } label: {
            HStack(spacing: 10) {
                Text(label(selection))
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.semibold))
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.primaryText)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Theme.border, lineWidth: 1))
        }
        .accessibilityLabel(title)
        .accessibilityValue(label(selection))
    }
}
