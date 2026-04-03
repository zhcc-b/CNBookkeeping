import SwiftData
import SwiftUI

struct TransactionEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let transaction: Transaction
    let categories: [Category]

    @State private var amountText: String
    @State private var selectedCategoryId: UUID
    @State private var note: String
    @State private var date: Date
    @State private var errorMessage: String?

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

    var body: some View {
        NavigationStack {
            Form {
                TextField("Amount", text: $amountText)
                    .keyboardType(.decimalPad)

                Picker("Category", selection: $selectedCategoryId) {
                    ForEach(filteredCategories, id: \.id) { category in
                        Label(category.name, systemImage: category.icon)
                            .tag(category.id)
                    }
                }

                TextField("Note", text: $note, axis: .vertical)
                    .lineLimit(2...4)

                DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
            }
            .navigationTitle(isIncomeTransaction ? "Edit Income" : "Edit Expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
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
            try modelContext.save()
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
