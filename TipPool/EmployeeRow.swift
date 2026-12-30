import SwiftUI

/// One employee in the list, with buttons to edit and remove them.
struct EmployeeRow: View {
    let name: String
    let details: String
    let onEdit: () -> Void
    let onRemove: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // Very large text needs the whole width, so the buttons move below it.
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 4))

        layout {
            HStack(spacing: 14) {
                InitialBadge(name: name)

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(2)
                    Text(details)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }

                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onEdit)
            .accessibilityElement(children: .combine)

            HStack(spacing: 4) {
                iconButton("pencil", label: "Edit \(name)", color: Theme.primaryText, action: onEdit)
                iconButton("trash", label: "Remove \(name)", color: Theme.deleteRed, action: onRemove)
            }
        }
        .card(padding: 14)
    }

    private func iconButton(_ icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
