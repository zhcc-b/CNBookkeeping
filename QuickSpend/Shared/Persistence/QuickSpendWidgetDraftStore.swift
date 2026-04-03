import Foundation

struct QuickSpendWidgetDraftState {
    let rawAmount: String
    let confirmationMessage: String?
    let confirmationDate: Date?

    var displayAmount: String {
        rawAmount.isEmpty ? "0" : rawAmount
    }

    var isShowingConfirmation: Bool {
        guard let confirmationDate else { return false }
        return Date().timeIntervalSince(confirmationDate) < 4.0
    }
}

struct QuickSpendWidgetMetricsSnapshot {
    let todayTotal: Decimal
    let monthTotal: Decimal
    let monthBalance: Decimal
    let updatedAt: Date
}

enum QuickSpendWidgetDraftStore {
    private static let amountKey = "widgetDraftAmount"
    private static let confirmationKey = "widgetConfirmationMessage"
    private static let confirmationDateKey = "widgetConfirmationDate"
    private static let selectedCategoryIDKey = "widgetSelectedCategoryID"
    private static let metricsTodayTotalKey = "widgetMetricsTodayTotal"
    private static let metricsMonthTotalKey = "widgetMetricsMonthTotal"
    private static let metricsMonthBalanceKey = "widgetMetricsMonthBalance"
    private static let metricsUpdatedAtKey = "widgetMetricsUpdatedAt"
    private static let lastInputRefreshAtKey = "widgetLastInputRefreshAt"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: QuickSpendIdentifiers.appGroupID) ?? .standard
    }

    static func load() -> QuickSpendWidgetDraftState {
        QuickSpendWidgetDraftState(
            rawAmount: defaults.string(forKey: amountKey) ?? "",
            confirmationMessage: defaults.string(forKey: confirmationKey),
            confirmationDate: defaults.object(forKey: confirmationDateKey) as? Date
        )
    }

    static func append(_ value: String) {
        var raw = defaults.string(forKey: amountKey) ?? ""

        if value == "." {
            guard !raw.contains(".") else { return }
            raw = raw.isEmpty ? "0." : raw + "."
        } else {
            raw += value
        }

        raw = sanitize(raw)
        defaults.set(raw, forKey: amountKey)
        clearConfirmation()
    }

    static func deleteBackward() {
        var raw = defaults.string(forKey: amountKey) ?? ""
        guard !raw.isEmpty else { return }
        raw.removeLast()
        raw = sanitize(raw)
        defaults.set(raw, forKey: amountKey)
        clearConfirmation()
    }

    static func clear() {
        defaults.set("", forKey: amountKey)
        clearConfirmation()
    }

    static func selectedCategoryID() -> UUID? {
        guard let raw = defaults.string(forKey: selectedCategoryIDKey) else { return nil }
        return UUID(uuidString: raw)
    }

    static func setSelectedCategoryID(_ id: UUID) {
        defaults.set(id.uuidString, forKey: selectedCategoryIDKey)
    }

    static func currentAmount() -> Decimal? {
        let raw = defaults.string(forKey: amountKey) ?? ""
        guard let value = CurrencyFormatter.decimal(from: raw), value > 0 else {
            return nil
        }
        return value
    }

    static func storeConfirmation(for amount: Decimal) {
        defaults.set("Saved \(CurrencyFormatter.string(from: amount))", forKey: confirmationKey)
        defaults.set(Date(), forKey: confirmationDateKey)
    }

    static func clearConfirmation() {
        defaults.removeObject(forKey: confirmationKey)
        defaults.removeObject(forKey: confirmationDateKey)
    }

    static func loadMetrics(maxAge: TimeInterval) -> QuickSpendWidgetMetricsSnapshot? {
        guard
            let updatedAt = defaults.object(forKey: metricsUpdatedAtKey) as? Date,
            Date().timeIntervalSince(updatedAt) <= maxAge,
            let todayRaw = defaults.string(forKey: metricsTodayTotalKey),
            let monthRaw = defaults.string(forKey: metricsMonthTotalKey),
            let balanceRaw = defaults.string(forKey: metricsMonthBalanceKey),
            let todayTotal = Decimal(string: todayRaw),
            let monthTotal = Decimal(string: monthRaw),
            let monthBalance = Decimal(string: balanceRaw)
        else {
            return nil
        }

        return QuickSpendWidgetMetricsSnapshot(
            todayTotal: todayTotal,
            monthTotal: monthTotal,
            monthBalance: monthBalance,
            updatedAt: updatedAt
        )
    }

    static func storeMetrics(todayTotal: Decimal, monthTotal: Decimal, monthBalance: Decimal) {
        defaults.set(NSDecimalNumber(decimal: todayTotal).stringValue, forKey: metricsTodayTotalKey)
        defaults.set(NSDecimalNumber(decimal: monthTotal).stringValue, forKey: metricsMonthTotalKey)
        defaults.set(NSDecimalNumber(decimal: monthBalance).stringValue, forKey: metricsMonthBalanceKey)
        defaults.set(Date(), forKey: metricsUpdatedAtKey)
    }

    static func clearMetrics() {
        defaults.removeObject(forKey: metricsTodayTotalKey)
        defaults.removeObject(forKey: metricsMonthTotalKey)
        defaults.removeObject(forKey: metricsMonthBalanceKey)
        defaults.removeObject(forKey: metricsUpdatedAtKey)
    }

    static func shouldRefreshForInput(minInterval: TimeInterval = 0.12) -> Bool {
        let now = Date()
        if let lastRefresh = defaults.object(forKey: lastInputRefreshAtKey) as? Date,
           now.timeIntervalSince(lastRefresh) < minInterval {
            return false
        }
        defaults.set(now, forKey: lastInputRefreshAtKey)
        return true
    }

    private static func sanitize(_ raw: String) -> String {
        guard !raw.isEmpty else { return "" }

        var candidate = raw

        if candidate.hasPrefix("00"), !candidate.contains(".") {
            while candidate.count > 1, candidate.first == "0" {
                candidate.removeFirst()
            }
        }

        if let dotIndex = candidate.firstIndex(of: ".") {
            let fraction = candidate[candidate.index(after: dotIndex)...]
            if fraction.count > 2 {
                let limitedFraction = fraction.prefix(2)
                candidate = String(candidate[..<candidate.index(after: dotIndex)]) + limitedFraction
            }
        }

        return String(candidate.prefix(10))
    }
}
