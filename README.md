# TipPool for iPhone

TipPool splits a pool of tips among restaurant and bar staff by the time each person worked. It is the SwiftUI version of my Android app, which is written in Java.

## Features

- Add and remove employees, with hours and minutes for each
- Enter one total, or each person's tips and let the app add them up
- See each person's payout and percentage of the pool
- Every penny is paid out: the payouts always add up to the amount entered
- Checks for invalid amounts and times
- Share the results as text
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
| `ContentView.swift`, `EmployeeCard.swift`, `PayoutCard.swift`, `Theme.swift` | The screens |
| `TipPoolTests/` | Unit tests |

Built with Swift, SwiftUI, Observation and XCTest. No third-party libraries.

## Run it

1. Open `TipPool.xcodeproj` in Xcode 26 or later.
2. Choose an iPhone simulator and press Run (⌘R). Press ⌘U to run the tests.

To run on your own iPhone, pick your team under **Signing & Capabilities** first. Requires iOS 17 or later.

