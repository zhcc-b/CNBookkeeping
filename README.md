# CNBookkeeping

CNBookkeeping is a SwiftUI + SwiftData bookkeeping app for iPhone with an interactive home screen widget.

It focuses on fast daily entry, clear expense history, and a consistent liquid-glass-inspired UI across the app and widget.

## Preview

| Today | Add |
| --- | --- |
| ![Today](docs/screenshots/today.png) | ![Add](docs/screenshots/add.png) |

| History | Widget |
| --- | --- |
| ![History](docs/screenshots/history.png) | ![Widget](docs/screenshots/widget.png) |

| Details |
| --- |
| ![Details](docs/screenshots/details.png) |

## Features

- Today, Add, and History tabs with a consistent glass-style interface
- Expense and income tracking with category-based organization
- Built-in calculator keypad for quick amount input
- Week, month, and year analytics with category share visualization
- Editable transaction details with category, note, and date controls
- Interactive large widget for quick expense capture from the home screen
- Shared data sync between the app and widget via App Groups

## Project Structure

- `QuickSpend/`: main iOS app source
- `QuickSpendWidget/`: widget extension source
- `QuickSpend.xcodeproj/`: Xcode project
- `docs/screenshots/`: README preview screenshots

## Requirements

- Xcode 16+
- iOS 18+
- Swift 6

## Run Locally

1. Open `QuickSpend.xcodeproj` in Xcode.
2. Select the `QuickSpend` scheme.
3. Choose an iPhone simulator or device.
4. Build and run.

## Notes

- The app and widget share data through an App Group container.
- If you run on a real device, update signing, bundle identifiers, and App Group capabilities for your Apple developer team.
- The widget is designed around the large system family and interactive App Intents.

## Status

This repository contains the current working app version with recent UI, widget sync, history filtering, and calculator fixes applied.
