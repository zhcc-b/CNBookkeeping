import SwiftData
import SwiftUI

struct HomeView: View {
    private enum QuickEntryTarget: Identifiable {
        case income
        case expense

        var id: String {
            switch self {
            case .income: "income"
            case .expense: "expense"
            }
        }
    }

    private struct QuickAmountSheet: View {
        let target: QuickEntryTarget
        @Binding var amountText: String
        let isSaveEnabled: Bool
        let onSave: () -> Void
        let onClose: () -> Void

        private var title: String {
            target == .income ? "Quick Income" : "Quick Expense"
        }

        private var footerText: String {
            target == .income
                ? "Saved to today. Category defaults to Salary."
                : "Saved to today. Category defaults to Uncategorized."
        }

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    } header: {
                        Text("Amount")
                    } footer: {
                        Text(footerText)
                    }
                }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Close", action: onClose)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save", action: onSave)
                            .fontWeight(.semibold)
                            .disabled(!isSaveEnabled)
                    }
                }
            }
            .presentationDetents([.height(250)])
            .presentationDragIndicator(.visible)
        }
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]
    @State private var period: AnalyticsPeriod = .month
    @State private var quickEntryTarget: QuickEntryTarget?
    @State private var quickEntryAmountText = ""
    @State private var saveErrorMessage: String?
    @State private var confirmationMessage: String?
    @State private var editingTransaction: Transaction?

    private let viewModel = HomeViewModel()

    var body: some View {
        let snapshot = viewModel.snapshot(from: transactions, period: period)
        let categoriesById = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        let todayTransactions = TransactionAnalytics.todayTransactions(from: transactions)
        let isQuickSaveEnabled = (CurrencyFormatter.decimal(from: quickEntryAmountText) ?? 0) > 0

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(
                    eyebrow: "臭粘记账",
                    title: "Today",
                    trailing: Date.now.formatted(.dateTime.month(.abbreviated).day())
                )

                Picker("Period", selection: $period) {
                    ForEach(AnalyticsPeriod.allCases) { value in
                        Text(value.title).tag(value)
                    }
                }
                .pickerStyle(.segmented)

                GlassPanel {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Spent This \(snapshot.period.title)")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)

                        Text(CurrencyFormatter.string(from: snapshot.periodTotal))
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.ink)

                        HStack {
                            Label("Month \(CurrencyFormatter.string(from: snapshot.monthlyTotal))", systemImage: "calendar")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            Spacer()

                            Text("\(snapshot.periodTransactions.count) items")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 14) {
                            metricChip(title: "Income", value: snapshot.periodIncome, tint: .green, isInteractive: true) {
                                quickEntryTarget = .income
                            }
                            metricChip(title: "Expense", value: snapshot.periodExpense, tint: .orange, isInteractive: true) {
                                quickEntryTarget = .expense
                            }
                            metricChip(title: "Balance", value: snapshot.periodBalance, tint: snapshot.periodBalance >= 0 ? .blue : .red)
                        }
                    }
                }

                Text("Latest")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)

                if todayTransactions.isEmpty {
                    EmptyStateView(
                        icon: "sparkles",
                        title: "No today expenses yet",
                        message: "Transactions from today appear here."
                    )
                } else {
                    GlassPanel {
                        VStack(spacing: 0) {
                            ForEach(Array(todayTransactions.enumerated()), id: \.element.id) { index, transaction in
                                TransactionRowView(
                                    transaction: transaction,
                                    category: categoriesById[transaction.categoryId]
                                )
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    editingTransaction = transaction
                                }

                                if index != todayTransactions.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 96)
        }
        .onAppear {
            QuickSpendBootstrapper.seedDefaultsIfNeeded(context: modelContext)
        }
        .sheet(item: $quickEntryTarget) { target in
            QuickAmountSheet(
                target: target,
                amountText: $quickEntryAmountText,
                isSaveEnabled: isQuickSaveEnabled,
                onSave: {
                    quickSave(target: target)
                },
                onClose: {
                    quickEntryTarget = nil
                }
            )
        }
        .sheet(item: $editingTransaction) { transaction in
            TransactionEditorSheet(transaction: transaction, categories: categories)
        }
        .overlay(alignment: .top) {
            if let confirmationMessage {
                Text(confirmationMessage)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .alert("Unable to Save", isPresented: Binding(
            get: { saveErrorMessage != nil },
            set: { newValue in
                if !newValue {
                    saveErrorMessage = nil
                }
            }
        )) {
            Button("OK") {
                saveErrorMessage = nil
            }
        } message: {
            Text(saveErrorMessage ?? "")
        }
    }

    private func metricChip(
        title: String,
        value: Decimal,
        tint: Color,
        isInteractive: Bool = false,
        action: (() -> Void)? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)

            Text(CurrencyFormatter.string(from: value))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            AppTheme.calculatorKeyBackground(for: .subtle, colorScheme: colorScheme),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    AppTheme.calculatorKeyBorder(for: .subtle, colorScheme: colorScheme),
                    lineWidth: 0.9
                )
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture {
            guard isInteractive else { return }
            action?()
        }
    }

    private func quickSave(target: QuickEntryTarget) {
        guard let amount = CurrencyFormatter.decimal(from: quickEntryAmountText), amount > 0 else {
            saveErrorMessage = "Enter an amount greater than zero."
            return
        }

        do {
            let repository = TransactionRepository(context: modelContext)
            let categoryID = target == .income
                ? QuickSpendIdentifiers.salaryCategoryID
                : QuickSpendIdentifiers.uncategorizedCategoryID
            try repository.addTransaction(
                amount: amount,
                isIncome: target == .income,
                categoryId: categoryID,
                date: .now
            )
            let action = target == .income ? "income" : "expense"
            confirmationMessage = "Saved \(action) \(CurrencyFormatter.string(from: amount))"
            quickEntryAmountText = ""
            quickEntryTarget = nil
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                confirmationMessage = nil
            }
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}
