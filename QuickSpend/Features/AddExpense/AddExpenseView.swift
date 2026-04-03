import SwiftData
import SwiftUI

struct AddExpenseView: View {
    private struct CategoryOption: Identifiable {
        let id: UUID
        let name: String
        let icon: String
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Category.name) private var categories: [Category]
    @StateObject private var viewModel = AddExpenseViewModel()
    @FocusState private var isAmountFocused: Bool
    @State private var calculatorShowsSave = false
    private let categoryColumns = [GridItem(.adaptive(minimum: 76), spacing: 12)]
    private let calculatorRows = [
        ["7", "8", "9", "÷"],
        ["4", "5", "6", "×"],
        ["1", "2", "3", "-"],
        ["0", ".", "⌫", "+"]
    ]

    private var isShowingError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                }
            }
        )
    }

    private var categoryOptions: [CategoryOption] {
        let scopedCategories = categories.filter { category in
            switch viewModel.entryType {
            case .income:
                return QuickSpendIdentifiers.isIncomeCategory(category.id)
            case .expense:
                return !QuickSpendIdentifiers.isIncomeCategory(category.id)
            }
        }

        if scopedCategories.isEmpty {
            if viewModel.entryType == .income {
                return [
                    CategoryOption(
                        id: QuickSpendIdentifiers.salaryCategoryID,
                        name: "Salary",
                        icon: "banknote.fill"
                    )
                ]
            }
            return [
                CategoryOption(
                    id: QuickSpendIdentifiers.uncategorizedCategoryID,
                    name: "Uncategorized",
                    icon: "tray"
                )
            ]
        }

        return scopedCategories.map { category in
            CategoryOption(id: category.id, name: category.name, icon: category.icon)
        }
    }

    private var scopedCategories: [Category] {
        categories.filter { category in
            switch viewModel.entryType {
            case .income:
                return QuickSpendIdentifiers.isIncomeCategory(category.id)
            case .expense:
                return !QuickSpendIdentifiers.isIncomeCategory(category.id)
            }
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                ScreenHeader(
                    eyebrow: "New Expense",
                    title: "Add",
                    trailing: "Manual"
                )

                GlassPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        Picker("Type", selection: $viewModel.entryType) {
                            ForEach(TransactionEntryType.allCases) { type in
                                Text(type.title).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)

                        Text("Amount")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)

                        TextField("0.00", text: $viewModel.amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 64, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.28)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .focused($isAmountFocused)

                        Text("Use the app when you want category and note detail.")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 8) {
                            ForEach(calculatorRows, id: \.self) { row in
                                HStack(spacing: 8) {
                                    ForEach(row, id: \.self) { key in
                                        Button {
                                            isAmountFocused = false
                                            handleCalculatorAction(key)
                                        } label: {
                                            Text(key)
                                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                                .frame(maxWidth: .infinity)
                                                .frame(height: 44)
                                                .background(
                                                    calculatorKeyBackground(for: key),
                                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                )
                                                .overlay {
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .strokeBorder(calculatorKeyBorder(for: key), lineWidth: 0.9)
                                                }
                                                .foregroundStyle(calculatorKeyForeground(for: key))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            HStack(spacing: 8) {
                                Button {
                                    isAmountFocused = false
                                    handleCalculatorAction("C")
                                } label: {
                                    Text("C")
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .background(
                                            AppTheme.calculatorKeyBackground(for: .subtle, colorScheme: colorScheme),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(
                                                    AppTheme.calculatorKeyBorder(for: .subtle, colorScheme: colorScheme),
                                                    lineWidth: 0.9
                                                )
                                        }
                                        .foregroundStyle(AppTheme.calculatorKeyForeground(for: .subtle))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    isAmountFocused = false
                                    handleCalculatorAction("=")
                                } label: {
                                    Text(calculatorShowsSave ? "Save" : "=")
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .background(
                                            AppTheme.calculatorKeyBackground(for: .prominent, colorScheme: colorScheme),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(
                                                    AppTheme.calculatorKeyBorder(for: .prominent, colorScheme: colorScheme),
                                                    lineWidth: 1
                                                )
                                        }
                                        .foregroundStyle(AppTheme.calculatorKeyForeground(for: .prominent))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                GlassPanel {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Category")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: categoryColumns, spacing: 12) {
                            ForEach(categoryOptions) { option in
                                let isSelected = viewModel.selectedCategoryId == option.id

                                Button {
                                    viewModel.selectedCategoryId = option.id
                                    isAmountFocused = false
                                    calculatorShowsSave = false
                                } label: {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            Circle()
                                                .fill(
                                                    isSelected
                                                    ? AnyShapeStyle(
                                                        LinearGradient(
                                                            colors: [
                                                                AppTheme.accent.opacity(0.92),
                                                                AppTheme.accentSoft.opacity(0.82)
                                                            ],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    : AnyShapeStyle(.ultraThinMaterial.opacity(0.55))
                                                )

                                            Image(systemName: option.icon)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(isSelected ? .white : AppTheme.ink)
                                        }
                                        .frame(width: 52, height: 52)
                                        .overlay {
                                            Circle()
                                                .strokeBorder(Color.white.opacity(isSelected ? 0.2 : 0.26), lineWidth: 0.9)
                                        }

                                        Text(option.name)
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundStyle(AppTheme.ink)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(
                                        isSelected ? Color.white.opacity(0.1) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if categoryOptions.isEmpty {
                            Text("Categories are initializing.")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        TextField("Note (optional)", text: $viewModel.note, axis: .vertical)
                            .lineLimit(2...4)
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(.ultraThinMaterial.opacity(0.44))
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.9)
                            }
                            .onTapGesture {
                                calculatorShowsSave = false
                            }
                    }
                }

                Button {
                    viewModel.save(using: modelContext, availableCategories: scopedCategories)
                    calculatorShowsSave = false
                } label: {
                    Text(viewModel.entryType == .income ? "Save Income" : "Save Expense")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(
                                colors: [AppTheme.accent, AppTheme.accentSoft],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                        )
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .opacity(viewModel.isSaveEnabled ? 1 : 0.45)
                .disabled(!viewModel.isSaveEnabled)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 96)
        }
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    isAmountFocused = false
                }
            }
        }
        .onAppear {
            QuickSpendBootstrapper.seedDefaultsIfNeeded(context: modelContext)
            viewModel.syncDefaultCategory(with: categories, entryType: viewModel.entryType)
        }
        .onChange(of: categories.count) { _, _ in
            viewModel.syncDefaultCategory(with: categories, entryType: viewModel.entryType)
            calculatorShowsSave = false
        }
        .onChange(of: viewModel.entryType) { _, _ in
            viewModel.syncDefaultCategory(with: categories, entryType: viewModel.entryType)
            calculatorShowsSave = false
        }
        .onChange(of: viewModel.amountText) { _, _ in
            viewModel.normalizeManualAmountInput()
            let amount = viewModel.resolvedAmount ?? 0
            if amount <= 0 {
                calculatorShowsSave = false
            }
        }
        .overlay(alignment: .top) {
            if let confirmationMessage = viewModel.confirmationMessage {
                Text(confirmationMessage)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .alert("Unable to Save", isPresented: isShowingError) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func calculatorKeyBackground(for key: String) -> LinearGradient {
        AppTheme.calculatorKeyBackground(for: calculatorKeyStyle(for: key), colorScheme: colorScheme)
    }

    private func calculatorKeyForeground(for key: String) -> Color {
        AppTheme.calculatorKeyForeground(for: calculatorKeyStyle(for: key))
    }

    private func calculatorKeyBorder(for key: String) -> Color {
        AppTheme.calculatorKeyBorder(for: calculatorKeyStyle(for: key), colorScheme: colorScheme)
    }

    private func calculatorKeyStyle(for key: String) -> AppTheme.CalculatorKeyStyle {
        switch key {
        case "+", "-", "×", "÷":
            return .operation
        case "⌫":
            return .subtle
        default:
            return .normal
        }
    }

    private func handleCalculatorAction(_ key: String) {
        switch key {
        case "=":
            if calculatorShowsSave {
                viewModel.save(using: modelContext, availableCategories: scopedCategories)
                calculatorShowsSave = false
            } else {
                let amount = viewModel.applyResolvedAmount() ?? 0
                calculatorShowsSave = amount > 0
            }
        default:
            viewModel.handleCalculatorInput(key)
            calculatorShowsSave = false
        }
    }
}
