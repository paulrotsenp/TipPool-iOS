import StoreKit
import SwiftUI

/// The purchase screen. Apple fills in the price and handles the payment.
struct ProView: View {
    let pro: ProStore

    @Environment(\.dismiss) private var dismiss

    private struct Feature: Identifiable {
        let icon: String
        let title: String
        let text: String

        var id: String { title }
    }

    private let features = [
        Feature(icon: "person.2", title: "Saved names", text: "Choose who worked instead of typing."),
        Feature(icon: "clock", title: "Shift times", text: "Tap when each person finished. TipSera works out the hours."),
        Feature(icon: "slider.horizontal.3", title: "Split rules", text: "Split by role, with points or percentages."),
        Feature(icon: "calendar", title: "Shift schedule", text: "Plan the week, share it, and use it for the split."),
        Feature(icon: "doc.text", title: "Payday report", text: "Add up any dates as a PDF or spreadsheet."),
    ]

    var body: some View {
        SubscriptionStoreView(productIDs: [ProStore.productID]) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(spacing: 4) {
                    Text("TipSera Pro")
                        .font(.largeTitle.weight(.heavy))
                        .foregroundStyle(Theme.darkGreen)
                    Text("Less typing. Faster paydays.")
                        .foregroundStyle(Theme.secondaryText)
                }
                .frame(maxWidth: .infinity)

                ForEach(features) { feature in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: feature.icon)
                            .font(.title3)
                            .foregroundStyle(Theme.primaryGreen)
                            .frame(width: 30)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(feature.title)
                                .font(.headline)
                                .foregroundStyle(Theme.primaryText)
                            Text(feature.text)
                                .font(.subheadline)
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }

                Text("Your names, schedule and saved splits stay on this iPhone. They don't move to other devices.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(24)
        }
        .storeButton(.visible, for: .restorePurchases, .policies)
        .subscriptionStorePolicyDestination(url: AppLinks.termsOfUse, for: .termsOfService)
        .subscriptionStorePolicyDestination(url: AppLinks.privacyPolicy, for: .privacyPolicy)
        .background(Theme.background.ignoresSafeArea())
        .tint(Theme.selectedGreen)
        .onChange(of: pro.isPro) { _, isPro in
            if isPro { dismiss() }
        }
    }
}
