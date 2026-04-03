# CNBookkeeping

CNBookkeeping is a SwiftUI + SwiftData bookkeeping app for iPhone with an interactive home screen widget.

The app currently includes:
- Today, Add, and History tabs
- Expense and income tracking
- Week / Month / Year statistics
- Category-based records and pie chart summaries
- Shared data sync between the app and widget through App Groups
- Interactive large widget for quick expense entry
- Liquid-glass-inspired UI across the app and widget

## Project Structure

- `QuickSpend/`: main iOS app source
- `QuickSpendWidget/`: widget extension source
- `QuickSpend.xcodeproj/`: Xcode project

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

- The app and widget share data using an App Group container.
- If you run on a real device, make sure signing, bundle identifiers, and App Group capabilities are configured for your Apple developer team.

## Status

This repository contains the current working app version with recent UI, widget, calculator, and sync fixes applied.
