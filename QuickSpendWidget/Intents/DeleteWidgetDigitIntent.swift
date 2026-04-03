import AppIntents
import WidgetKit

struct DeleteWidgetDigitIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete QuickSpend Digit"
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult {
        QuickSpendWidgetDraftStore.deleteBackward()
        if QuickSpendWidgetDraftStore.shouldRefreshForInput() {
            WidgetCenter.shared.reloadTimelines(ofKind: "QuickSpendAmountWidget")
        }
        return .result()
    }
}
