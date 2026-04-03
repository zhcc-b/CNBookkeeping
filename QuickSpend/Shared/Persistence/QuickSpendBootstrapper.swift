import Foundation
import SwiftData

enum QuickSpendBootstrapper {
    private struct SeedCategory {
        let id: UUID
        let name: String
        let icon: String
        let colorHex: String
        let isDefault: Bool
    }

    private static let seedCategories: [SeedCategory] = [
        .init(
            id: QuickSpendIdentifiers.uncategorizedCategoryID,
            name: "Uncategorized",
            icon: "tray",
            colorHex: "#8E8E93",
            isDefault: true
        ),
        .init(
            id: UUID(uuidString: "15E28E5A-5EB4-4644-9C15-8DC1629C14FB")!,
            name: "Food",
            icon: "fork.knife",
            colorHex: "#FF9F0A",
            isDefault: false
        ),
        .init(
            id: UUID(uuidString: "7E700A50-3AC7-483F-BE78-9952C1C86BEA")!,
            name: "Transport",
            icon: "car.fill",
            colorHex: "#0A84FF",
            isDefault: false
        ),
        .init(
            id: UUID(uuidString: "C6579704-5881-4316-8132-685276D2C4BA")!,
            name: "Shopping",
            icon: "bag.fill",
            colorHex: "#FF375F",
            isDefault: false
        ),
        .init(
            id: UUID(uuidString: "7C7116D7-CF05-4504-93C9-3D4F8F9580B3")!,
            name: "Bills",
            icon: "doc.text.fill",
            colorHex: "#34C759",
            isDefault: false
        ),
        .init(
            id: QuickSpendIdentifiers.salaryCategoryID,
            name: "Salary",
            icon: "banknote.fill",
            colorHex: "#30D158",
            isDefault: false
        ),
        .init(
            id: QuickSpendIdentifiers.bonusCategoryID,
            name: "Bonus",
            icon: "sparkles",
            colorHex: "#64D2FF",
            isDefault: false
        ),
        .init(
            id: QuickSpendIdentifiers.refundCategoryID,
            name: "Refund",
            icon: "arrow.uturn.backward.circle.fill",
            colorHex: "#5E5CE6",
            isDefault: false
        )
    ]

    static func seedDefaultsIfNeeded(container: ModelContainer = QuickSpendModelContainer.shared) {
        seedDefaultsIfNeeded(context: ModelContext(container))
    }

    static func seedDefaultsIfNeeded(context: ModelContext) {
        let descriptor = FetchDescriptor<Category>()
        let existing = (try? context.fetch(descriptor)) ?? []
        let existingIDs = Set(existing.map(\.id))

        for category in seedCategories where !existingIDs.contains(category.id) {
            context.insert(
                Category(
                    id: category.id,
                    name: category.name,
                    icon: category.icon,
                    colorHex: category.colorHex,
                    isDefault: category.isDefault
                )
            )
        }

        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("QuickSpend: failed to seed categories: \(error)")
            }
        }
    }
}
