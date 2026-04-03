import Foundation

struct HomeSnapshot {
    let period: AnalyticsPeriod
    let periodTotal: Decimal
    let periodIncome: Decimal
    let periodExpense: Decimal
    let periodBalance: Decimal
    let todayTotal: Decimal
    let monthlyTotal: Decimal
    let periodTransactions: [Transaction]
}

struct HomeViewModel {
    func snapshot(from transactions: [Transaction], period: AnalyticsPeriod) -> HomeSnapshot {
        HomeSnapshot(
            period: period,
            periodTotal: TransactionAnalytics.total(in: period, from: transactions),
            periodIncome: TransactionAnalytics.totalIncome(in: period, from: transactions),
            periodExpense: TransactionAnalytics.totalExpense(in: period, from: transactions),
            periodBalance: TransactionAnalytics.balance(in: period, from: transactions),
            todayTotal: TransactionAnalytics.totalToday(from: transactions),
            monthlyTotal: TransactionAnalytics.totalThisMonth(from: transactions),
            periodTransactions: TransactionAnalytics.transactions(in: period, from: transactions)
        )
    }
}
