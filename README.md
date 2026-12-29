# TipPool for iPhone

TipPool splits a pool of tips among restaurant and bar staff by the time each person worked. It is the iPhone version of my Android app, which is written in Java.

<p>
  <img src="docs/entry.png" width="250" alt="Entering each employee's tips and working time">
  <img src="docs/results.png" width="250" alt="Each employee's share of the tips">
  <img src="docs/history.png" width="250" alt="List of saved tip splits">
</p>

## Features

- Add and remove employees, with hours and minutes for each
- Type one total, or type the tips each person collected and let the app add them up
- See each person's payout and percentage of the pool
- Save a split and look back at it later, or swipe to delete it
- Share the results as text
- Works offline and collects no data

## How the split works

Money is counted in whole cents, so nothing is lost to decimals. Each share is rounded down, then the leftover pennies go one at a time to the people who lost the largest fraction. If two people tie, the penny goes to whoever is listed first.

For example, $100.00 split among three people with equal hours is $33.34, $33.33 and $33.33. The payouts always add up to the total.

## Code

| File | Purpose |
| --- | --- |
| `TipCalculator.swift` | The split itself, with no UI code |
| `InputParser.swift` | Reads typed amounts and times |
| `ResultFormatter.swift` | Text for the results and the share message |
| `TipPoolModel.swift` | What the main screen shows |
| `SavedSplits.swift`, `SavedSplitStore.swift` | Saved splits, stored in a JSON file on the phone |
| `ContentView.swift`, `HistoryView.swift` | The two screens |
| `EmployeeCard.swift`, `PayoutCard.swift`, `Theme.swift` | Parts and colors the screens use |
| `TipPoolTests/` | Unit tests, run by GitHub Actions on every push |

Built with Swift, SwiftUI and XCTest. No third-party libraries.

## Run it

1. Open `TipPool.xcodeproj` in Xcode 26 or later.
2. Choose an iPhone simulator and press Run (⌘R). Press ⌘U to run the tests.

To run it on your own iPhone, pick your team under **Signing & Capabilities** first. It needs iOS 17 or later.
