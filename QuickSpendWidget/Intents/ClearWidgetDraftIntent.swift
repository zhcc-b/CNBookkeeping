import AppIntents
import WidgetKit

struct ClearWidgetDraftIntent: AppIntent {
    static let title: LocalizedStringResource = "Clear QuickSpend Draft"
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult {
        QuickSpendWidgetDraftStore.clear()
        WidgetCenter.shared.reloadTimelines(ofKind: "QuickSpendAmountWidget")
        return .result()
    }
}
