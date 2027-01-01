import StoreKit
import SwiftUI

struct SettingsView: View {
    let pro: ProStore
    let store: SavedSplitStore
    let team: TeamStore
    let rules: RulesStore
    let schedule: ScheduleStore
    let canReset: Bool
    let onShowSavedSplits: () -> Void
    let onReset: () -> Void

    @AppStorage("appearance") private var appearance = Appearance.system
    @AppStorage("currency") private var currency = Currency.usd
    @AppStorage("haptics") private var hasHaptics = true
    @State private var isAskingToClear = false
    @State private var isShowingEmail = false
    @State private var isShowingPro = false
    @State private var isManagingPro = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                appCard
                proSection
                calculatorSection
                preferencesSection
                supportSection
                aboutSection
                footer
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .solidTitleBar()
        .toolbar { ScreenTitle("Settings") }
        .clearAlert(isPresented: $isAskingToClear, onClear: onReset)
        .sheet(isPresented: $isShowingPro) { ProView(pro: pro) }
        .manageSubscriptionsSheet(isPresented: $isManagingPro)
        .alert("Email us", isPresented: $isShowingEmail) {
            Button("Copy Address") { UIPasteboard.general.string = AppLinks.supportEmail }
            Button("OK", role: .cancel) {}
        } message: {
            Text("No mail app is set up on this iPhone. Write to \(AppLinks.supportEmail).")
        }
    }

    private var appCard: some View {
        HStack(spacing: 18) {
            Image("Logo")
                .resizable()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text("TipSera")
                    .font(.title.weight(.heavy))
                Text("Fair tips. Fair shares.")
                    .font(.subheadline.weight(.medium))
                Text("Version \(AppInfo.version)")
                    .font(.footnote)
                    .foregroundStyle(Theme.paleText)
            }
            Spacer(minLength: 0)
        }
        .greenCard()
        .accessibilityElement(children: .combine)
    }

    private var proSection: some View {
        SettingsSection(title: "TipSera Pro") {
            if !pro.isPro {
                Button { isShowingPro = true } label: {
                    SettingsRow(icon: "star.circle", title: "Get TipSera Pro")
                }
                SettingsDivider()
            }

            proRow(icon: "calendar", title: "Shift schedule") {
                ScheduleView(schedule: schedule, team: team)
            }
            SettingsDivider()
            proRow(icon: "slider.horizontal.3", title: "Split rules") {
                RulesView(store: rules)
            }
            SettingsDivider()
            proRow(icon: "doc.text", title: "Payday report") {
                PaydayView(store: store)
            }

            if pro.isPro {
                SettingsDivider()
                Button { isManagingPro = true } label: {
                    SettingsRow(icon: "creditcard", title: "Manage subscription")
                }
            }
        }
    }

    /// Opens the screen with Pro, and the purchase screen without it.
    @ViewBuilder
    private func proRow(icon: String, title: String, @ViewBuilder screen: @escaping () -> some View) -> some View {
        if pro.isPro {
            NavigationLink(destination: screen) {
                SettingsRow(icon: icon, title: title)
            }
        } else {
            Button { isShowingPro = true } label: {
                SettingsRow(icon: icon, title: title) {
                    Image(systemName: "lock")
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityLabel("Needs TipSera Pro")
                }
            }
        }
    }

    private var calculatorSection: some View {
        SettingsSection(title: "Calculator") {
            Button(action: onShowSavedSplits) {
                SettingsRow(icon: "bookmark", title: "Saved splits (\(store.savedSplits.count))")
            }
            SettingsDivider()
            Button {
                isAskingToClear = true
            } label: {
                SettingsRow(icon: "arrow.clockwise", title: "Reset calculator")
            }
            .disabled(!canReset)
            .opacity(canReset ? 1 : 0.5)
        }
    }

    private var preferencesSection: some View {
        SettingsSection(title: "Preferences") {
            SettingsRow(icon: "moon", title: "Appearance") {
                SettingsMenu(
                    title: "Appearance",
                    choices: Appearance.allCases,
                    label: { $0.rawValue },
                    selection: $appearance
                )
            }
            SettingsDivider()
            SettingsRow(icon: "banknote", title: "Currency") {
                SettingsMenu(
                    title: "Currency",
                    choices: Currency.allCases,
                    label: { $0.label },
                    selection: $currency
                )
            }
            SettingsDivider()
            SettingsRow(icon: "iphone.radiowaves.left.and.right", title: "Haptic feedback") {
                Toggle("Haptic feedback", isOn: $hasHaptics)
                    .labelsHidden()
                    .tint(Theme.selectedGreen)
            }
        }
    }

    private var supportSection: some View {
        SettingsSection(title: "Support") {
            NavigationLink {
                HowToUseView()
            } label: {
                SettingsRow(icon: "questionmark.circle", title: "How to use TipSera")
            }
            SettingsDivider()
            Button(action: contactSupport) {
                SettingsRow(icon: "envelope", title: "Contact support")
            }

            // Hidden until the app has its App Store number.
            if let writeReview = AppLinks.writeReview, let appStorePage = AppLinks.appStorePage {
                SettingsDivider()
                Link(destination: writeReview) {
                    SettingsRow(icon: "star", title: "Rate TipSera")
                }
                SettingsDivider()
                ShareLink(item: appStorePage) {
                    SettingsRow(icon: "square.and.arrow.up", title: "Share TipSera")
                }
            }
        }
    }

    private var aboutSection: some View {
        SettingsSection(title: "About & Legal") {
            Link(destination: AppLinks.privacyPolicy) {
                SettingsRow(icon: "checkmark.shield", title: "Privacy policy")
            }
            SettingsDivider()
            Link(destination: AppLinks.termsOfUse) {
                SettingsRow(icon: "doc.text", title: "Terms of use")
            }
            SettingsDivider()
            NavigationLink {
                AboutView()
            } label: {
                SettingsRow(icon: "info.circle", title: "About TipSera")
            }
        }
    }

    private var footer: some View {
        Text("Designed for hardworking teams.\n© 2026 TipSera")
            .font(.footnote)
            .foregroundStyle(Theme.secondaryText)
            .multilineTextAlignment(.center)
            .padding(.vertical, 8)
    }

    /// Opens a new email, or shows the address when there is no mail app.
    private func contactSupport() {
        openURL(AppLinks.supportMessage) { isOpened in
            if !isOpened { isShowingEmail = true }
        }
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

#Preview {
    NavigationStack {
        SettingsView(
            pro: ProStore(),
            store: SavedSplitStore(),
            team: TeamStore(),
            rules: RulesStore(),
            schedule: ScheduleStore(),
            canReset: true,
            onShowSavedSplits: {},
            onReset: {}
        )
    }
}
