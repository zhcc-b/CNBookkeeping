import AppIntents
import WidgetKit

struct AppendWidgetDigitIntent: AppIntent {
    static let title: LocalizedStringResource = "Append QuickSpend Digit"
    static let openAppWhenRun = false

    @Parameter(title: "Digit") var digit: String

    init() {}

    init(digit: String) {
        self.digit = digit
    }

    func perform() async throws -> some IntentResult {
        QuickSpendWidgetDraftStore.append(digit)
        if QuickSpendWidgetDraftStore.shouldRefreshForInput() {
            WidgetCenter.shared.reloadTimelines(ofKind: "QuickSpendAmountWidget")
        }
        return .result()
    }
}
