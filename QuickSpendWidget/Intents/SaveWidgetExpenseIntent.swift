import AppIntents
import Foundation
import SwiftData
import WidgetKit

struct SaveWidgetExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Save Expense"
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let amount = QuickSpendWidgetDraftStore.currentAmount() else {
            return .result(dialog: IntentDialog("Enter an amount first."))
        }

        let context = ModelContext(QuickSpendModelContainer.shared)
        QuickSpendBootstrapper.seedDefaultsIfNeeded(context: context)

        let selectedCategoryID = resolveCategoryID(context: context)
        let repository = TransactionRepository(context: context)
        _ = try repository.addExpense(
            amount: amount,
            categoryId: selectedCategoryID,
            date: .now,
            note: ""
        )

        QuickSpendWidgetDraftStore.clear()
        QuickSpendWidgetDraftStore.storeConfirmation(for: amount)
        QuickSpendWidgetDraftStore.clearMetrics()
        WidgetCenter.shared.reloadTimelines(ofKind: "QuickSpendAmountWidget")

        return .result(dialog: IntentDialog("Saved \(CurrencyFormatter.string(from: amount))."))
    }

    private func resolveCategoryID(context: ModelContext) -> UUID {
        let categories = ((try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.name)]))) ?? [])
            .filter { !QuickSpendIdentifiers.isIncomeCategory($0.id) }
        let selected = QuickSpendWidgetDraftStore.selectedCategoryID()

        if let selected, categories.contains(where: { $0.id == selected }) {
            return selected
        }

        let fallback = categories.first(where: { $0.id == QuickSpendIdentifiers.uncategorizedCategoryID })?.id
            ?? categories.first?.id
            ?? QuickSpendIdentifiers.uncategorizedCategoryID
        QuickSpendWidgetDraftStore.setSelectedCategoryID(fallback)
        return fallback
    }
}

struct CycleWidgetCategoryIntent: AppIntent {
    static let title: LocalizedStringResource = "Switch Category"
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = ModelContext(QuickSpendModelContainer.shared)
        QuickSpendBootstrapper.seedDefaultsIfNeeded(context: context)

        let categories = ((try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.name)]))) ?? [])
            .filter { !QuickSpendIdentifiers.isIncomeCategory($0.id) }
        guard !categories.isEmpty else {
            return .result(dialog: IntentDialog("No categories available."))
        }

        let currentID = QuickSpendWidgetDraftStore.selectedCategoryID()
            ?? QuickSpendIdentifiers.uncategorizedCategoryID
        let currentIndex = categories.firstIndex(where: { $0.id == currentID }) ?? -1
        let nextIndex = (currentIndex + 1) % categories.count
        let nextCategory = categories[nextIndex]

        QuickSpendWidgetDraftStore.setSelectedCategoryID(nextCategory.id)
        WidgetCenter.shared.reloadTimelines(ofKind: "QuickSpendAmountWidget")

        return .result(dialog: IntentDialog("Category: \(nextCategory.name)"))
    }
}
