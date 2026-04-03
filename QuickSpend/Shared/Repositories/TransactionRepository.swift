import Foundation
import SwiftData
#if canImport(WidgetKit)
import WidgetKit
#endif

struct TransactionRepository {
    let context: ModelContext

    @discardableResult
    func addTransaction(
        amount: Decimal,
        isIncome: Bool,
        categoryId: UUID = QuickSpendIdentifiers.uncategorizedCategoryID,
        date: Date = .now,
        note: String = ""
    ) throws -> Transaction {
        QuickSpendBootstrapper.seedDefaultsIfNeeded(context: context)

        let transaction = Transaction(
            amount: amount,
            isIncome: isIncome,
            categoryId: categoryId,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: .now,
            updatedAt: .now
        )

        context.insert(transaction)
        try context.save()
        notifyWidgetDataChanged()
        return transaction
    }

    @discardableResult
    func addExpense(
        amount: Decimal,
        categoryId: UUID = QuickSpendIdentifiers.uncategorizedCategoryID,
        date: Date = .now,
        note: String = ""
    ) throws -> Transaction {
        try addTransaction(
            amount: amount,
            isIncome: false,
            categoryId: categoryId,
            date: date,
            note: note
        )
    }

    func delete(_ transaction: Transaction) throws {
        context.delete(transaction)
        try context.save()
        notifyWidgetDataChanged()
    }

    func save() throws {
        try context.save()
        notifyWidgetDataChanged()
    }

    private func notifyWidgetDataChanged() {
        QuickSpendWidgetDraftStore.clearMetrics()
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: "QuickSpendAmountWidget")
        #endif
    }
}
