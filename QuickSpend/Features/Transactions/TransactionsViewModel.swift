import Foundation

struct TransactionsViewModel {
    func sections(from transactions: [Transaction]) -> [TransactionSectionData] {
        TransactionAnalytics.sections(from: transactions)
    }
}
