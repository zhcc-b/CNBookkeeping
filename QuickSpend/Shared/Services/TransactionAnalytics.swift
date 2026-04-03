import Foundation

struct TransactionSectionData: Identifiable {
    let day: Date
    let title: String
    let transactions: [Transaction]

    var id: Date { day }
}

enum AnalyticsPeriod: String, CaseIterable, Identifiable {
    case week
    case month
    case year

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        }
    }
}

struct CategorySpendSummary: Identifiable {
    let id: UUID
    let name: String
    let icon: String
    let colorHex: String
    let total: Decimal
}

enum TransactionAnalytics {
    static func todayTransactions(from transactions: [Transaction], now: Date = .now) -> [Transaction] {
        let calendar = Calendar.current
        return transactions
            .filter { calendar.isDate($0.date, inSameDayAs: now) }
            .sorted { $0.date > $1.date }
    }

    static func totalToday(from transactions: [Transaction], now: Date = .now) -> Decimal {
        expenseTotal(for: todayTransactions(from: transactions, now: now))
    }

    static func totalThisMonth(from transactions: [Transaction], now: Date = .now) -> Decimal {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: now) else { return 0 }
        let monthlyTransactions = transactions.filter { monthInterval.contains($0.date) }
        return expenseTotal(for: monthlyTransactions)
    }

    static func transactions(in period: AnalyticsPeriod, from transactions: [Transaction], now: Date = .now) -> [Transaction] {
        guard let interval = dateInterval(for: period, now: now) else {
            return transactions.sorted { $0.date > $1.date }
        }

        return transactions
            .filter { interval.contains($0.date) }
            .sorted { $0.date > $1.date }
    }

    static func total(in period: AnalyticsPeriod, from source: [Transaction], now: Date = .now) -> Decimal {
        expenseTotal(for: transactions(in: period, from: source, now: now))
    }

    static func totalIncome(in period: AnalyticsPeriod, from source: [Transaction], now: Date = .now) -> Decimal {
        incomeTotal(for: transactions(in: period, from: source, now: now))
    }

    static func totalExpense(in period: AnalyticsPeriod, from source: [Transaction], now: Date = .now) -> Decimal {
        expenseTotal(for: transactions(in: period, from: source, now: now))
    }

    static func balance(in period: AnalyticsPeriod, from source: [Transaction], now: Date = .now) -> Decimal {
        let scoped = transactions(in: period, from: source, now: now)
        return incomeTotal(for: scoped) - expenseTotal(for: scoped)
    }

    static func sections(from transactions: [Transaction]) -> [TransactionSectionData] {
        let calendar = Calendar.current

        let grouped = Dictionary(grouping: transactions) { calendar.startOfDay(for: $0.date) }

        return grouped
            .map { day, items in
                TransactionSectionData(
                    day: day,
                    title: sectionTitle(for: day, calendar: calendar),
                    transactions: items.sorted { $0.date > $1.date }
                )
            }
            .sorted { $0.day > $1.day }
    }

    static func categorySummaries(
        from transactions: [Transaction],
        categoriesById: [UUID: Category]
    ) -> [CategorySpendSummary] {
        let grouped = Dictionary(grouping: transactions.filter { !$0.isIncome }, by: \.categoryId)

        return grouped
            .map { categoryId, items in
                let category = categoriesById[categoryId]
                return CategorySpendSummary(
                    id: categoryId,
                    name: category?.name ?? "Uncategorized",
                    icon: category?.icon ?? "tray",
                    colorHex: category?.colorHex ?? "#8E8E93",
                    total: total(for: items)
                )
            }
            .filter { $0.total > 0 }
            .sorted { $0.total > $1.total }
    }

    static func total(for transactions: [Transaction]) -> Decimal {
        transactions.reduce(0) { $0 + $1.amount }
    }

    static func incomeTotal(for transactions: [Transaction]) -> Decimal {
        transactions
            .filter(\.isIncome)
            .reduce(0) { $0 + $1.amount }
    }

    static func expenseTotal(for transactions: [Transaction]) -> Decimal {
        transactions
            .filter { !$0.isIncome }
            .reduce(0) { $0 + $1.amount }
    }

    static func dateInterval(for period: AnalyticsPeriod, now: Date = .now, calendar: Calendar = .current) -> DateInterval? {
        switch period {
        case .week:
            return calendar.dateInterval(of: .weekOfYear, for: now)
        case .month:
            return calendar.dateInterval(of: .month, for: now)
        case .year:
            return calendar.dateInterval(of: .year, for: now)
        }
    }

    static func days(in period: AnalyticsPeriod, now: Date = .now, calendar: Calendar = .current) -> [Date] {
        guard let interval = dateInterval(for: period, now: now, calendar: calendar) else { return [] }

        var days: [Date] = []
        var cursor = calendar.startOfDay(for: interval.start)
        let endDay = calendar.startOfDay(for: interval.end)

        while cursor < endDay {
            days.append(cursor)

            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: cursor) else {
                break
            }

            cursor = nextDay
        }

        return days
    }

    private static func sectionTitle(for day: Date, calendar: Calendar) -> String {
        if calendar.isDateInToday(day) {
            return "Today"
        }

        if calendar.isDateInYesterday(day) {
            return "Yesterday"
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: day)
    }
}
