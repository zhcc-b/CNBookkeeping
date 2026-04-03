import SwiftData
import SwiftUI

struct TransactionEditorSheet: View {
    private struct CategoryOption: Identifiable {
        let id: UUID
        let name: String
        let icon: String
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let transaction: Transaction
    let categories: [Category]

    @State private var amountText: String
    @State private var selectedCategoryId: UUID
    @State private var note: String
    @State private var date: Date
    @State private var errorMessage: String?

    private let categoryColumns = [GridItem(.adaptive(minimum: 76), spacing: 12)]

    private var isShowingError: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { newValue in
                if !newValue {
                    errorMessage = nil
                }
            }
        )
    }

    init(transaction: Transaction, categories: [Category]) {
        self.transaction = transaction
        self.categories = categories
        _amountText = State(initialValue: CurrencyFormatter.plainString(from: transaction.amount))
        _selectedCategoryId = State(initialValue: transaction.categoryId)
        _note = State(initialValue: transaction.note)
        _date = State(initialValue: transaction.date)
    }

    private var isIncomeTransaction: Bool {
        transaction.isIncome
    }

    private var filteredCategories: [Category] {
        categories.filter { category in
            isIncomeTransaction
                ? QuickSpendIdentifiers.isIncomeCategory(category.id)
                : !QuickSpendIdentifiers.isIncomeCategory(category.id)
        }
    }

    private var categoryOptions: [CategoryOption] {
        filteredCategories.map { category in
            CategoryOption(id: category.id, name: category.name, icon: category.icon)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(
                        eyebrow: isIncomeTransaction ? "Edit Income" : "Edit Expense",
                        title: "Details",
                        trailing: transaction.date.formatted(.dateTime.month(.abbreviated).day())
                    )

                    GlassPanel {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Amount")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            TextField("0.00", text: $amountText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)

                            Text(isIncomeTransaction ? "Update income amount and keep the timeline accurate." : "Update expense amount and keep the timeline accurate.")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }

                    GlassPanel {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Category")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            LazyVGrid(columns: categoryColumns, spacing: 12) {
                                ForEach(categoryOptions) { option in
                                    let isSelected = selectedCategoryId == option.id

                                    Button {
                                        selectedCategoryId = option.id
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
                        }
                    }

                    GlassPanel {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Note")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            TextField("Optional note", text: $note, axis: .vertical)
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
                        }
                    }

                    GlassPanel {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Date & Time")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            DatePicker(
                                "Date",
                                selection: $date,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .datePickerStyle(.graphical)
                            .tint(AppTheme.accent)
                        }
                    }

                    Button {
                        save()
                    } label: {
                        Text("Save Changes")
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
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 40)
            }
            .background(AppScreenBackground())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Unable to Update", isPresented: isShowingError) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear {
                ensureValidSelectedCategory()
            }
        }
    }

    private func save() {
        guard let amount = CurrencyFormatter.decimal(from: amountText), amount > 0 else {
            errorMessage = "Enter an amount greater than zero."
            return
        }

        ensureValidSelectedCategory()
        transaction.amount = amount
        transaction.categoryId = selectedCategoryId
        transaction.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        transaction.date = date
        transaction.updatedAt = .now

        do {
            let repository = TransactionRepository(context: modelContext)
            try repository.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func ensureValidSelectedCategory() {
        if filteredCategories.contains(where: { $0.id == selectedCategoryId }) {
            return
        }

        if isIncomeTransaction {
            selectedCategoryId = filteredCategories.first(where: { $0.id == QuickSpendIdentifiers.salaryCategoryID })?.id
                ?? QuickSpendIdentifiers.salaryCategoryID
        } else {
            selectedCategoryId = filteredCategories.first(where: { $0.id == QuickSpendIdentifiers.uncategorizedCategoryID })?.id
                ?? QuickSpendIdentifiers.uncategorizedCategoryID
        }
    }
}
