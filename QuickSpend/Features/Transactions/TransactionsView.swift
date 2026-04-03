import Charts
import SwiftData
import SwiftUI

struct TransactionsView: View {
    private struct SwipeDeleteRow<Content: View>: View {
        let onTap: () -> Void
        let onDelete: () -> Void
        @ViewBuilder let content: () -> Content

        @State private var offsetX: CGFloat = 0
        @State private var dragStartOffsetX: CGFloat = 0
        @State private var isDragging = false
        private let revealWidth: CGFloat = 64
        private let rowHeight: CGFloat = 58
        
        private var revealProgress: CGFloat {
            min(max(-offsetX / revealWidth, 0), 1)
        }

        var body: some View {
            ZStack(alignment: .trailing) {
                Button(role: .destructive) {
                    close()
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.red.opacity(0.92))
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .padding(.trailing, 2)
                .opacity(offsetX < -4 ? Double(revealProgress) : 0)
                .scaleEffect(0.88 + (revealProgress * 0.12))
                .offset(x: (1 - revealProgress) * 10)
                .allowsHitTesting(revealProgress > 0.72)
                .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.88), value: revealProgress)
                .zIndex(2)

                content()
                    .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                    .padding(.horizontal, 2)
                    .shadow(
                        color: Color.black.opacity(0.05 * revealProgress),
                        radius: 14 * revealProgress,
                        y: 8 * revealProgress
                    )
                    .offset(x: offsetX)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if offsetX < 0 {
                            close()
                        } else {
                            onTap()
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { value in
                                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                                if !isDragging {
                                    isDragging = true
                                    dragStartOffsetX = offsetX
                                }

                                let proposed = dragStartOffsetX + value.translation.width
                                offsetX = min(0, max(-revealWidth, proposed))
                            }
                            .onEnded { value in
                                defer { isDragging = false }
                                guard abs(value.translation.width) > abs(value.translation.height) else { return }

                            let predicted = dragStartOffsetX + value.predictedEndTranslation.width
                            let shouldReveal = offsetX <= -(revealWidth * 0.45) || predicted <= -(revealWidth * 0.72)
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                                offsetX = shouldReveal ? -revealWidth : 0
                            }
                        }
                    )
                    .zIndex(1)
            }
            .frame(height: rowHeight)
            .clipped()
        }

        private func close() {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                offsetX = 0
            }
        }
    }

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]

    @State private var editingTransaction: Transaction?
    @State private var deleteErrorMessage: String?
    @State private var period: AnalyticsPeriod = .month

    private let viewModel = TransactionsViewModel()

    private var isShowingDeleteError: Binding<Bool> {
        Binding(
            get: { deleteErrorMessage != nil },
            set: { newValue in
                if !newValue {
                    deleteErrorMessage = nil
                }
            }
        )
    }

    var body: some View {
        let filteredTransactions = TransactionAnalytics.transactions(in: period, from: transactions)
        let sections = viewModel.sections(from: filteredTransactions)
        let categoriesById = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        let categorySummaries = TransactionAnalytics.categorySummaries(from: filteredTransactions, categoriesById: categoriesById)

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(
                    eyebrow: "All Expenses",
                    title: "History",
                    trailing: "\(filteredTransactions.count) items"
                )

                Picker("Period", selection: $period) {
                    ForEach(AnalyticsPeriod.allCases) { value in
                        Text(value.title).tag(value)
                    }
                }
                .pickerStyle(.segmented)

                if !categorySummaries.isEmpty {
                    GlassPanel {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("\(period.title) Category Share")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            Chart(categorySummaries) { summary in
                                SectorMark(
                                    angle: .value("Amount", decimalToDouble(summary.total)),
                                    innerRadius: .ratio(0.58),
                                    angularInset: 1.2
                                )
                                .foregroundStyle(Color(hex: summary.colorHex))
                            }
                            .chartLegend(.hidden)
                            .frame(height: 180)

                            VStack(spacing: 10) {
                                ForEach(categorySummaries) { summary in
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(Color(hex: summary.colorHex))
                                            .frame(width: 10, height: 10)

                                        Text(summary.name)
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))

                                        Spacer()

                                        Text(CurrencyFormatter.string(from: summary.total))
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                    }
                                }
                            }
                        }
                    }
                }

                if sections.isEmpty {
                    EmptyStateView(
                        icon: "list.bullet.rectangle",
                        title: "No \(period.title.lowercased()) transactions",
                        message: "Switch week/month/year or add new expenses."
                    )
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(sections) { section in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(section.title)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(.secondary)

                                GlassPanel {
                                    VStack(spacing: 0) {
                                        ForEach(Array(section.transactions.enumerated()), id: \.element.id) { index, transaction in
                                            SwipeDeleteRow(
                                                onTap: {
                                                    editingTransaction = transaction
                                                },
                                                onDelete: {
                                                    delete(transaction)
                                                }
                                            ) {
                                                TransactionRowView(
                                                    transaction: transaction,
                                                    category: categoriesById[transaction.categoryId]
                                                )
                                            }

                                            if index != section.transactions.count - 1 {
                                                Divider()
                                            }
                                        }
                                    }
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
        .sheet(item: $editingTransaction) { transaction in
            TransactionEditorSheet(transaction: transaction, categories: categories)
        }
        .alert("Unable to Delete", isPresented: isShowingDeleteError) {
            Button("OK") {
                deleteErrorMessage = nil
            }
        } message: {
            Text(deleteErrorMessage ?? "")
        }
    }

    private func delete(_ transaction: Transaction) {
        do {
            let repository = TransactionRepository(context: modelContext)
            try repository.delete(transaction)
        } catch {
            deleteErrorMessage = error.localizedDescription
        }
    }

    private func decimalToDouble(_ value: Decimal) -> Double {
        NSDecimalNumber(decimal: value).doubleValue
    }
}
