# TipSera for iPhone

TipSera splits a pool of tips among restaurant and bar staff by the time each person worked. It is the SwiftUI version of my Android app, which is written in Java.

## Features

- Add and remove employees, with hours and minutes for each
- Switch between one pooled total and each person's own tips, which the app adds up
- See each person's payout and percentage of the pool
- Every penny is paid out: the payouts always add up to the amount entered
- Checks for invalid amounts and times
- Share the results as text, or save them on the phone
- Settings for light or dark mode, currency sign and haptic feedback
- TipSera Pro, a monthly subscription:
  - Saved names, and start and end times that also work past midnight
  - Split rules by role, with points or percentages
  - A shift schedule to share as a message and use for the split
  - A payday report as a PDF or spreadsheet
- Works offline and collects no data

## How the split works

Amounts are kept as whole cents, never as decimals. Each share is rounded down, then the leftover pennies go one at a time to the people who lost the largest fraction. If two people tie, the penny goes to whoever is listed first.

Example: $100.00 split among three people with equal hours is $33.34, $33.33 and $33.33.

With points, each person's minutes are multiplied by the points of their role. With percentages, the pool is first divided among the roles that worked, then each part is split by hours.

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
| `SplitRules.swift`, `RulesView.swift` | Roles, points and percentages |
| `Schedule.swift`, `ScheduleView.swift`, `ShiftDay.swift` | The shift schedule |
| `PaydayReport.swift`, `PaydayFiles.swift`, `PaydayView.swift` | The payday report and its PDF and spreadsheet |
| `ProStore.swift`, `ProView.swift` | The subscription, with StoreKit 2 |
| `SavedSplitStore.swift`, `HistoryView.swift` | Saved splits |
| `SettingsView.swift`, `SettingsRow.swift`, `InfoView.swift`, `Preferences.swift` | Settings |
| `Theme.swift`, `SharedViews.swift` | Colors, buttons and small shared parts |
| `TipPoolTests/` | Unit tests |

Built with Swift, SwiftUI, Observation and XCTest. No third-party libraries.

## Run it

1. Open `TipPool.xcodeproj` in Xcode 26 or later.
2. Choose an iPhone simulator and press Run (⌘R). Press ⌘U to run the tests.

`TipSera.storekit` is a test store for Xcode, so the subscription can be tried in the simulator without paying.

To run on your own iPhone, pick your team under **Signing & Capabilities** first. Requires iOS 17 or later.

