import SwiftUI

/// The circle with the first letter of a name.
struct InitialBadge: View {
    let name: String

    var body: some View {
        Text(name.prefix(1).uppercased())
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(Theme.primaryGreen)
            .frame(width: 46, height: 46)
            .background(Theme.lightGreen, in: Circle())
            .accessibilityHidden(true)
    }
}

/// One small number in the green card, with its icon and title.
struct StatItem: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Theme.paleText)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(Theme.paleText)
                Text(value)
                    .font(.title3.bold())
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Two numbers side by side, or one above the other when the text is very large.
struct StatPair: View {
    let first: StatItem
    let second: StatItem

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 14) {
            line.frame(height: 1)

            if textSize.isAccessibilitySize {
                first
                second
            } else {
                HStack(spacing: 12) {
                    first
                    line.frame(width: 1, height: 44)
                    second
                }
            }
        }
    }

    private var line: some View {
        Rectangle().fill(.white.opacity(0.3))
    }
}

/// The bold green title in the bar at the top of a screen.
struct ScreenTitle: ToolbarContent {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text(title)
                .font(.title2.weight(.heavy))
                .foregroundStyle(Theme.darkGreen)
                .accessibilityAddTraits(.isHeader)
        }
    }
}
