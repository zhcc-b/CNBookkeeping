import Foundation
import SwiftData

enum TransactionEntryType: String, CaseIterable, Identifiable {
    case expense
    case income

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expense: "Expense"
        case .income: "Income"
        }
    }
}

@MainActor
final class AddExpenseViewModel: ObservableObject {
    private let maxExpressionLength = 32
    private let maxIntegerDigitsPerSegment = 12
    private let maxFractionDigitsPerSegment = 2

    @Published var amountText = ""
    @Published var selectedCategoryId = QuickSpendIdentifiers.uncategorizedCategoryID
    @Published var entryType: TransactionEntryType = .expense
    @Published var note = ""
    @Published var confirmationMessage: String?
    @Published var errorMessage: String?

    var isSaveEnabled: Bool {
        guard let amount = resolvedAmount else { return false }
        return amount > 0
    }

    var resolvedAmount: Decimal? {
        if shouldParseAsPlainAmount(amountText),
           let parsed = CurrencyFormatter.decimal(from: amountText) {
            return parsed
        }
        return evaluateExpression(amountText)
    }

    func syncDefaultCategory(with categories: [Category], entryType: TransactionEntryType) {
        let scopedCategories = categories.filter { category in
            switch entryType {
            case .income:
                return QuickSpendIdentifiers.isIncomeCategory(category.id)
            case .expense:
                return !QuickSpendIdentifiers.isIncomeCategory(category.id)
            }
        }

        guard !scopedCategories.isEmpty else {
            selectedCategoryId = entryType == .income ? QuickSpendIdentifiers.salaryCategoryID : QuickSpendIdentifiers.uncategorizedCategoryID
            return
        }

        guard scopedCategories.contains(where: { $0.id == selectedCategoryId }) else {
            if entryType == .income {
                selectedCategoryId = scopedCategories.first(where: { $0.id == QuickSpendIdentifiers.salaryCategoryID })?.id ?? scopedCategories[0].id
            } else {
                selectedCategoryId = scopedCategories.first(where: { $0.isDefault })?.id ?? scopedCategories[0].id
            }
            return
        }

        if entryType == .expense,
           selectedCategoryId == QuickSpendIdentifiers.uncategorizedCategoryID,
           let defaultCategory = scopedCategories.first(where: { $0.isDefault }) {
            selectedCategoryId = defaultCategory.id
        }

        if entryType == .income,
           !QuickSpendIdentifiers.isIncomeCategory(selectedCategoryId) {
            selectedCategoryId = scopedCategories.first(where: { $0.id == QuickSpendIdentifiers.salaryCategoryID })?.id ?? scopedCategories[0].id
        }
    }

    func save(using context: ModelContext, availableCategories: [Category]) {
        guard let amount = resolvedAmount, amount > 0 else {
            errorMessage = "Enter an amount greater than zero."
            return
        }

        let fallbackCategoryID = entryType == .income ? QuickSpendIdentifiers.salaryCategoryID : QuickSpendIdentifiers.uncategorizedCategoryID
        let categoryId = availableCategories.contains(where: { $0.id == selectedCategoryId })
            ? selectedCategoryId
            : fallbackCategoryID

        do {
            let repository = TransactionRepository(context: context)
            try repository.addTransaction(
                amount: amount,
                isIncome: entryType == .income,
                categoryId: categoryId,
                date: .now,
                note: note
            )
            let action = entryType == .income ? "income" : "expense"
            confirmationMessage = "Saved \(action) \(CurrencyFormatter.string(from: amount))"
            amountText = ""
            note = ""
            syncDefaultCategory(with: availableCategories, entryType: entryType)
            scheduleConfirmationReset()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func handleCalculatorInput(_ symbol: String) {
        switch symbol {
        case "C":
            amountText = ""
        case "⌫":
            guard !amountText.isEmpty else { return }
            amountText.removeLast()
        case "=":
            guard let result = resolvedAmount else { return }
            amountText = formatDecimal(result)
        case "+", "-", "×", "÷":
            appendOperator(symbol)
        case ".":
            appendDecimalPoint()
        default:
            appendDigit(symbol)
        }

        amountText = normalizedExpression(amountText)
    }

    @discardableResult
    func applyResolvedAmount() -> Decimal? {
        guard let result = resolvedAmount else { return nil }
        amountText = formatDecimal(result)
        return result
    }

    private func appendDigit(_ digit: String) {
        guard digit.allSatisfy(\.isNumber) else { return }
        let segment = currentNumberSegment(in: amountText)
        let unsignedSegment = segment.hasPrefix("-") ? String(segment.dropFirst()) : segment
        let integerPart = unsignedSegment.split(separator: ".", maxSplits: 1).first.map(String.init) ?? ""
        let fractionPart = unsignedSegment.split(separator: ".", maxSplits: 1).dropFirst().first.map(String.init) ?? ""

        if segment.contains(".") {
            guard fractionPart.count < maxFractionDigitsPerSegment else { return }
        } else {
            guard integerPart.count < maxIntegerDigitsPerSegment else { return }
        }

        guard amountText.count < maxExpressionLength else { return }
        amountText += digit
    }

    private func appendOperator(_ symbol: String) {
        if amountText.isEmpty {
            if symbol == "-" {
                amountText = "-"
            }
            return
        }

        guard let last = amountText.last else { return }
        if isOperator(last) {
            amountText.removeLast()
            amountText.append(symbol)
            return
        }

        if last == "." {
            amountText += "0"
        }

        guard amountText.count < maxExpressionLength else { return }
        amountText.append(symbol)
    }

    private func appendDecimalPoint() {
        if amountText.isEmpty || amountText.last.map(isOperator) == true {
            guard amountText.count <= (maxExpressionLength - 2) else { return }
            amountText += "0."
            return
        }

        let segment = currentNumberSegment(in: amountText)
        guard !segment.contains(".") else { return }
        guard amountText.count < maxExpressionLength else { return }
        amountText.append(".")
    }

    private func currentNumberSegment(in text: String) -> String {
        guard let index = text.lastIndex(where: { isOperator($0) }) else {
            return text
        }
        let next = text.index(after: index)
        return String(text[next...])
    }

    private func shouldParseAsPlainAmount(_ text: String) -> Bool {
        let compact = text.replacingOccurrences(of: " ", with: "")
        guard !compact.isEmpty else { return false }

        for (index, character) in compact.enumerated() {
            if !isOperator(character) {
                continue
            }

            // Allow a leading negative sign while still treating the input as a plain number.
            if character == "-", index == 0 {
                continue
            }

            return false
        }

        return true
    }

    private func evaluateExpression(_ text: String) -> Decimal? {
        let sanitized = text
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")

        guard !sanitized.isEmpty else { return nil }
        let characters = Array(sanitized)
        var tokens: [String] = []
        var current = ""

        for character in characters {
            if character.isNumber || character == "." {
                current.append(character)
                continue
            }

            if isOperator(character) || character == "*" || character == "/" {
                if character == "-", current.isEmpty, (tokens.last == nil || tokens.last.map(isOperatorToken) == true) {
                    current.append(character)
                    continue
                }

                guard !current.isEmpty else { return nil }
                tokens.append(current)
                tokens.append(String(character))
                current = ""
                continue
            }

            return nil
        }

        if !current.isEmpty {
            tokens.append(current)
        }

        guard let last = tokens.last, !isOperatorToken(last) else { return nil }

        var reducedValues: [Decimal] = []
        var reducedOps: [String] = []
        var pendingMulDiv: String?

        for token in tokens {
            if isOperatorToken(token) {
                if token == "*" || token == "/" {
                    pendingMulDiv = token
                } else {
                    reducedOps.append(token)
                }
                continue
            }

            guard let value = decimal(from: token) else { return nil }

            if let op = pendingMulDiv {
                guard let lhs = reducedValues.popLast() else { return nil }
                guard let combined = apply(lhs: lhs, rhs: value, op: op) else { return nil }
                reducedValues.append(combined)
                pendingMulDiv = nil
            } else {
                reducedValues.append(value)
            }
        }

        guard var result = reducedValues.first else { return nil }

        for index in reducedOps.indices {
            let rhsIndex = index + 1
            guard rhsIndex < reducedValues.count else { return nil }
            let rhs = reducedValues[rhsIndex]
            guard let next = apply(lhs: result, rhs: rhs, op: reducedOps[index]) else { return nil }
            result = next
        }

        return result
    }

    private func apply(lhs: Decimal, rhs: Decimal, op: String) -> Decimal? {
        switch op {
        case "+": return lhs + rhs
        case "-": return lhs - rhs
        case "*": return lhs * rhs
        case "/":
            guard rhs != 0 else { return nil }
            return lhs / rhs
        default: return nil
        }
    }

    private func decimal(from text: String) -> Decimal? {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    private func isOperatorToken(_ token: String) -> Bool {
        token == "+" || token == "-" || token == "*" || token == "/"
    }

    private func isOperator(_ character: Character) -> Bool {
        character == "+" || character == "-" || character == "×" || character == "÷" || character == "*" || character == "/"
    }

    private func formatDecimal(_ value: Decimal) -> String {
        NSDecimalNumber(decimal: value).stringValue
    }

    func normalizeManualAmountInput() {
        let normalized = normalizedExpression(amountText)
        if normalized != amountText {
            amountText = normalized
        }
    }

    private func normalizedExpression(_ raw: String) -> String {
        let compact = raw
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "*", with: "×")
            .replacingOccurrences(of: "/", with: "÷")

        guard !compact.isEmpty else { return "" }
        let endsWithOperator = compact.last.map(isOperator) == true

        var result = ""
        var segment = ""

        func flushSegment() {
            guard !segment.isEmpty else { return }
            result.append(normalizedNumberSegment(segment))
            segment = ""
        }

        for character in compact {
            if character.isNumber || character == "." || (character == "-" && segment.isEmpty && (result.isEmpty || result.last.map(isOperator) == true)) {
                segment.append(character)
            } else if isOperator(character) {
                flushSegment()
                if result.isEmpty {
                    if character == "-" {
                        segment = "-"
                    }
                    continue
                }
                if let last = result.last, isOperator(last) {
                    result.removeLast()
                }
                result.append(character)
            }
        }

        flushSegment()

        if !endsWithOperator, let last = result.last, isOperator(last) {
            result.removeLast()
        }

        return String(result.prefix(maxExpressionLength))
    }

    private func normalizedNumberSegment(_ raw: String) -> String {
        guard !raw.isEmpty else { return "" }

        let isNegative = raw.hasPrefix("-")
        let unsigned = isNegative ? String(raw.dropFirst()) : raw

        let parts = unsigned.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        var integerPart = parts.first.map(String.init) ?? ""
        var fractionPart = parts.count > 1 ? String(parts[1]) : ""

        integerPart = String(integerPart.filter(\.isNumber).prefix(maxIntegerDigitsPerSegment))
        fractionPart = String(fractionPart.filter(\.isNumber).prefix(maxFractionDigitsPerSegment))

        if integerPart.isEmpty {
            integerPart = "0"
        } else if integerPart.count > 1 {
            integerPart = String(integerPart.drop { $0 == "0" })
            if integerPart.isEmpty {
                integerPart = "0"
            }
        }

        let prefix = isNegative ? "-" : ""
        if raw.contains(".") {
            return prefix + integerPart + "." + fractionPart
        }
        return prefix + integerPart
    }

    private func scheduleConfirmationReset() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            confirmationMessage = nil
        }
    }
}
