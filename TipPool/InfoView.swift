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
                text: "Tap Add, or the pencil next to a name. Type the name, hours and minutes. For 7.5 hours, type 7 hours and 30 minutes."
            ),
            .init(
                title: "3. Calculate",
                text: "Tap Calculate Tip Split. Everyone gets a share that matches the time they worked, and every cent is paid out."
            ),
            .init(
                title: "4. Share or save",
                text: "Send the results as a message, or save them on this iPhone. Find saved splits in Settings. Swipe left on one to delete it."
            ),
            .init(
                title: "Saved names and shift times (Pro)",
                text: "Names are saved on this iPhone, so you can choose them from a list. Swipe left on one to delete it. Choose when the shift started, then tap when each person finished. A shift can end after midnight."
            ),
            .init(
                title: "Shift schedule (Pro)",
                text: "Plan the week in Settings and share it as a message. On the day, the main screen offers to add everyone who is planned."
            ),
            .init(
                title: "Split rules (Pro)",
                text: "Add your roles in Settings, then split by points or percentages. By hours, roles don't change the split."
            ),
            .init(
                title: "Payday report (Pro)",
                text: "Save a split after every shift. The report in Settings adds them up for the dates you choose, as a PDF or spreadsheet."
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
                text: "TipSera splits tips among a team by the time each person worked. With TipSera Pro, roles can count too."
            ),
            .init(
                title: "Fair to the cent",
                text: "Shares are rounded down, then the leftover cents go one at a time to the people who lost the most to rounding. The payouts always add up to the total."
            ),
            .init(
                title: "Private",
                text: "Names, hours and tips stay on this iPhone. TipSera has no accounts, ads or tracking."
            ),
        ])
    }
}
