import SwiftUI

/// A screen with short titled paragraphs.
private struct InfoView: View {
    struct Paragraph: Identifiable {
        let title: String
        let text: String

        var id: String { title }
    }

    let title: String
    let paragraphs: [Paragraph]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(paragraphs) { paragraph in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(paragraph.title)
                            .font(.headline)
                            .foregroundStyle(Theme.primaryText)
                            .accessibilityAddTraits(.isHeader)
                        Text(paragraph.text)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .card()
                }
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar { ScreenTitle(title) }
    }
}

struct HowToUseView: View {
    var body: some View {
        InfoView(title: "How to Use", paragraphs: [
            .init(
                title: "1. Choose how to enter tips",
                text: "Pooled Tips splits one total. Individual Tips adds up what each employee collected, then splits that total."
            ),
            .init(
                title: "2. Add your employees",
                text: "Tap Add, or the pencil next to a name. Names are saved on this iPhone, so next time you can choose them from a list. Swipe left on a saved name to delete it."
            ),
            .init(
                title: "3. Enter the hours",
                text: "Choose when the shift started, then tap when each person finished. A shift can end after midnight. You can also type the hours. For 7.5 hours, type 7 hours and 30 minutes."
            ),
            .init(
                title: "4. Calculate",
                text: "Tap Calculate Tip Split. Everyone gets a share that matches the time they worked, and every cent is paid out."
            ),
            .init(
                title: "5. Share or save",
                text: "Send the results as a message, or save them on this iPhone. Find saved splits in Settings. Swipe left on one to delete it."
            ),
            .init(
                title: "Tip out (optional)",
                text: "Tap Tip Out to give bussers, the bartender or a host their share first, like 3% of the food sales. The rest is split by hours. If two bussers work, add both as employees and choose the tip out under Gets. They share it by hours. TipSera remembers the percentages, so turn off anyone who isn't working tonight."
            ),
            .init(
                title: "My Tips",
                text: "Keep track of what you take home. After a split, tap Add to My Tips and choose your name. On other days, open My Tips at the top of the main screen and type the amount. Each month is added up for you. Until 5 AM the date is the day before, because shifts end late. Swipe left on an amount to delete it. TipSera can also remind you after a shift, if you turn on the reminder there."
            ),
            .init(
                title: "Changing the currency",
                text: "The currency in Settings changes only the sign. It doesn't convert amounts."
            ),
        ])
    }
}

struct AboutView: View {
    var body: some View {
        InfoView(title: "About", paragraphs: [
            .init(
                title: "TipSera \(AppInfo.version)",
                text: "TipSera splits tips among a team by the time each person worked."
            ),
            .init(
                title: "Fair to the cent",
                text: "Shares are rounded down, then the leftover cents go one at a time to the people who lost the most to rounding. The payouts always add up to the total."
            ),
            .init(
                title: "Private",
                text: "Names, hours, tips and My Tips stay on this iPhone. TipSera has no accounts, ads or tracking."
            ),
        ])
    }
}
