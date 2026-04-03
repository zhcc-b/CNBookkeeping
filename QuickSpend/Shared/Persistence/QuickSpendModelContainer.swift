import Foundation
import SwiftData

enum QuickSpendModelContainer {
    static let shared: ModelContainer = {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: QuickSpendIdentifiers.appGroupID) {
            do {
                let container = try makeGroupContainer()
                mergeLegacyLocalDataIfPossible(into: container)
                return container
            } catch {
                print("QuickSpend: failed to create App Group model container at \(groupURL). Falling back to app-local store. Error: \(error)")
            }
        } else {
            print("QuickSpend: App Group container unavailable. Falling back to app-local store.")
        }

        do {
            return try makeLocalContainer()
        } catch {
            print("QuickSpend: local model container creation failed. Attempting local store reset. Error: \(error)")
            removeLikelyStoreFiles()
        }

        do {
            return try makeLocalContainer()
        } catch {
            print("QuickSpend: local container still failed after reset. Falling back to in-memory store. Error: \(error)")
        }

        do {
            let memoryConfiguration = ModelConfiguration(isStoredInMemoryOnly: true)
            return try ModelContainer(
                for: Transaction.self,
                Category.self,
                configurations: memoryConfiguration
            )
        } catch {
            print("QuickSpend: in-memory container creation failed. Attempting temporary file-backed fallback. Error: \(error)")
        }

        do {
            return try makeTemporaryContainer()
        } catch {
            fatalError("Failed to create any model container, including temporary fallback: \(error)")
        }
    }()

    private static func makeGroupContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(groupContainer: .identifier(QuickSpendIdentifiers.appGroupID))
        return try ModelContainer(
            for: Transaction.self,
            Category.self,
            configurations: configuration
        )
    }

    private static func makeLocalContainer() throws -> ModelContainer {
        try ModelContainer(for: Transaction.self, Category.self)
    }

    private static func makeTemporaryContainer() throws -> ModelContainer {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("QuickSpendFallback.store")
        let configuration = ModelConfiguration(url: url)
        return try ModelContainer(
            for: Transaction.self,
            Category.self,
            configurations: configuration
        )
    }

    private static func mergeLegacyLocalDataIfPossible(into groupContainer: ModelContainer) {
        do {
            let localContainer = try makeLocalContainer()
            let localContext = ModelContext(localContainer)
            let groupContext = ModelContext(groupContainer)

            let localCategories = try localContext.fetch(FetchDescriptor<Category>())
            let localTransactions = try localContext.fetch(FetchDescriptor<Transaction>())

            guard !localCategories.isEmpty || !localTransactions.isEmpty else {
                return
            }

            let groupCategories = try groupContext.fetch(FetchDescriptor<Category>())
            let groupTransactions = try groupContext.fetch(FetchDescriptor<Transaction>())

            let groupCategoryIDs = Set(groupCategories.map(\.id))
            let groupTransactionIDs = Set(groupTransactions.map(\.id))

            var hasInserted = false

            for category in localCategories where !groupCategoryIDs.contains(category.id) {
                groupContext.insert(
                    Category(
                        id: category.id,
                        name: category.name,
                        icon: category.icon,
                        colorHex: category.colorHex,
                        isDefault: category.isDefault
                    )
                )
                hasInserted = true
            }

            for transaction in localTransactions where !groupTransactionIDs.contains(transaction.id) {
                groupContext.insert(
                    Transaction(
                        id: transaction.id,
                        amount: transaction.amount,
                        isIncome: transaction.isIncome,
                        categoryId: transaction.categoryId,
                        date: transaction.date,
                        note: transaction.note,
                        createdAt: transaction.createdAt,
                        updatedAt: transaction.updatedAt
                    )
                )
                hasInserted = true
            }

            if hasInserted {
                try groupContext.save()
            }
        } catch {
            print("QuickSpend: failed to merge legacy local store into App Group store: \(error)")
        }
    }

    private static func removeLikelyStoreFiles() {
        let fileManager = FileManager.default
        let likelyDirectories = [
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
            fileManager.containerURL(forSecurityApplicationGroupIdentifier: QuickSpendIdentifiers.appGroupID)
        ].compactMap { $0 }

        for directory in likelyDirectories {
            guard let enumerator = fileManager.enumerator(at: directory, includingPropertiesForKeys: nil) else { continue }

            for case let fileURL as URL in enumerator {
                let filename = fileURL.lastPathComponent.lowercased()
                if filename.contains(".store") || filename.hasSuffix(".sqlite") || filename.hasSuffix(".sqlite-shm") || filename.hasSuffix(".sqlite-wal") {
                    try? fileManager.removeItem(at: fileURL)
                }
            }
        }
    }
}
