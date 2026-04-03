import Foundation

enum QuickSpendIdentifiers {
    static let appGroupID = "group.com.hongshengzhong.chouzhanjizhang.shared"
    static let appBundleID = "com.hongshengzhong.chouzhanjizhang"
    static let widgetBundleID = "com.hongshengzhong.chouzhanjizhang.widget"
    static let uncategorizedCategoryID = UUID(uuidString: "D7A444FC-B6EA-44E2-8609-09B91AEABF00")!
    static let salaryCategoryID = UUID(uuidString: "2D8BE46A-792D-4BDC-A1A3-C61C5C59FA21")!
    static let bonusCategoryID = UUID(uuidString: "6E6A979A-66D8-44AB-A0D8-EAF6D73B31D7")!
    static let refundCategoryID = UUID(uuidString: "DAA752F4-7C9E-41B8-A427-2B98A9ED6D5D")!

    static let incomeCategoryIDs: Set<UUID> = [
        salaryCategoryID,
        bonusCategoryID,
        refundCategoryID
    ]

    static func isIncomeCategory(_ id: UUID) -> Bool {
        incomeCategoryIDs.contains(id)
    }
}
