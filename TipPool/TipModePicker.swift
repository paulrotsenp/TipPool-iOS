import SwiftUI

/// Switches between typing one total and typing each employee's tips.
struct TipModePicker: View {
    let selected: TipMode
    let onSelect: (TipMode) -> Void

    var body: some View {
        HStack(spacing: 4) {
            option("Pooled Tips", mode: .pooled)
            option("Individual Tips", mode: .individual)
        }
        .padding(4)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
    }

    private func option(_ title: String, mode: TipMode) -> some View {
        let isSelected = selected == mode

        return Button {
            onSelect(mode)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(isSelected ? .white : Theme.primaryText)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Theme.selectedGreen : .clear, in: RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
