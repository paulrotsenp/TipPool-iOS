# TipSera for iPhone

TipSera splits a pool of tips among restaurant and bar staff by the time each person worked. It is the SwiftUI version of my Android app, which is written in Java.

## Features

- Add and remove employees, with hours and minutes for each
- Names are saved, so the next shift starts by choosing who worked
- Pick start and end times and the app works out the hours, also past midnight
- Optional tip out: bussers, bartenders or hosts get a percentage of food or liquor sales, or an amount, before the split
- Switch between one pooled total and each person's own tips, which the app adds up
- See each person's payout and percentage of the pool
- Every penny is paid out: the payouts always add up to the amount entered
- Checks for invalid amounts and times
- Share the results as text, or save them on the phone
- My Tips: a private list of what you took home each day, with monthly totals and an optional reminder
- Settings for light or dark mode, currency sign and haptic feedback
- Works offline and collects no data

## How the split works

Amounts are kept as whole cents, never as decimals. Each share is rounded down, then the leftover pennies go one at a time to the people who lost the largest fraction. If two people tie, the penny goes to whoever is listed first.

Example: $100.00 split among three people with equal hours is $33.34, $33.33 and $33.33.

## Code

| File | Purpose |
| --- | --- |
| `TipCalculator.swift` | The split itself, with no UI code |
| `InputParser.swift` | Reads typed amounts and times |
| `ResultFormatter.swift` | Text for the results and the share message |
| `TipPoolModel.swift` | Screen state |
| `ContentView.swift` | The main screen |
| `TotalTipsCard.swift`, `TipModePicker.swift`, `EmployeeRow.swift` | The parts of the main screen |
| `EmployeeEditor.swift` | The sheet for one employee's name, tips and hours |
| `TipBreakdownView.swift`, `PayoutCard.swift` | The results screen |
| `ShiftTime.swift`, `TimeViews.swift` | Start and end times |
| `TeamStore.swift`, `TeamPicker.swift` | Saved names |
| `TipOut.swift`, `TipOutEditor.swift` | The tip out before the split |
| `MyTips.swift`, `MyTipsView.swift` | The list of what you took home |
| `Reminder.swift`, `ReminderStore.swift`, `ReminderView.swift` | The reminder to log tips |
| `SavedSplitStore.swift`, `HistoryView.swift` | Saved splits |
| `SettingsView.swift`, `SettingsRow.swift`, `InfoView.swift`, `Preferences.swift` | Settings |
| `Theme.swift`, `SharedViews.swift` | Colors, buttons and small shared parts |
| `TipPoolTests/` | Unit tests |

Built with Swift, SwiftUI, Observation and XCTest. No third-party libraries.

## Run it

1. Open `TipPool.xcodeproj` in Xcode 26 or later.
2. Choose an iPhone simulator and press Run (⌘R). Press ⌘U to run the tests.

To run on your own iPhone, pick your team under **Signing & Capabilities** first. Requires iOS 17 or later.

