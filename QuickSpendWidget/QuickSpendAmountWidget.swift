import SwiftData
import SwiftUI
import WidgetKit

private struct QuickSpendWidgetEntry: TimelineEntry {
    let date: Date
    let draftState: QuickSpendWidgetDraftState
    let selectedCategoryName: String
    let todayTotal: Decimal
    let monthTotal: Decimal
    let monthBalance: Decimal
}

private struct WidgetMetrics {
    let todayTotal: Decimal
    let monthTotal: Decimal
    let monthBalance: Decimal
}

private struct QuickSpendWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickSpendWidgetEntry {
        QuickSpendWidgetEntry(
            date: .now,
            draftState: QuickSpendWidgetDraftState(
                rawAmount: "12.50",
                confirmationMessage: "Saved $12.50",
                confirmationDate: .now
            ),
            selectedCategoryName: "Food",
            todayTotal: Decimal(string: "42.70") ?? 0,
            monthTotal: Decimal(string: "268.90") ?? 0,
            monthBalance: Decimal(string: "531.10") ?? 0
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (QuickSpendWidgetEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickSpendWidgetEntry>) -> Void) {
        let entry = makeEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now.addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func makeEntry() -> QuickSpendWidgetEntry {
        QuickSpendBootstrapper.seedDefaultsIfNeeded(container: QuickSpendModelContainer.shared)
        let categories = fetchCategories()
        let selectedCategory = resolveSelectedCategory(from: categories)
        let metrics = fetchMetrics()

        return QuickSpendWidgetEntry(
            date: .now,
            draftState: QuickSpendWidgetDraftStore.load(),
            selectedCategoryName: selectedCategory.name,
            todayTotal: metrics.todayTotal,
            monthTotal: metrics.monthTotal,
            monthBalance: metrics.monthBalance
        )
    }

    private func fetchMetrics() -> WidgetMetrics {
        if let cached = QuickSpendWidgetDraftStore.loadMetrics(maxAge: 120) {
            return WidgetMetrics(
                todayTotal: cached.todayTotal,
                monthTotal: cached.monthTotal,
                monthBalance: cached.monthBalance
            )
        }

        let context = ModelContext(QuickSpendModelContainer.shared)
        let calendar = Calendar.current
        guard let month = calendar.dateInterval(of: .month, for: .now) else {
            return WidgetMetrics(todayTotal: 0, monthTotal: 0, monthBalance: 0)
        }

        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate<Transaction> {
                $0.date >= month.start && $0.date < month.end
            }
        )

        let transactions = (try? context.fetch(descriptor)) ?? []
        let todayTransactions = transactions.filter { calendar.isDate($0.date, inSameDayAs: .now) }
        let todayExpense = TransactionAnalytics.expenseTotal(for: todayTransactions)
        let monthExpense = TransactionAnalytics.expenseTotal(for: transactions)
        let income = TransactionAnalytics.incomeTotal(for: transactions)
        let balance = income - monthExpense
        QuickSpendWidgetDraftStore.storeMetrics(
            todayTotal: todayExpense,
            monthTotal: monthExpense,
            monthBalance: balance
        )
        return WidgetMetrics(todayTotal: todayExpense, monthTotal: monthExpense, monthBalance: balance)
    }

    private func fetchCategories() -> [Category] {
        let context = ModelContext(QuickSpendModelContainer.shared)
        return ((try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.name)]))) ?? [])
            .filter { !QuickSpendIdentifiers.isIncomeCategory($0.id) }
    }

    private func resolveSelectedCategory(from categories: [Category]) -> Category {
        let selectedID = QuickSpendWidgetDraftStore.selectedCategoryID()

        if let selectedID, let selected = categories.first(where: { $0.id == selectedID }) {
            return selected
        }

        let fallback = categories.first(where: { $0.id == QuickSpendIdentifiers.uncategorizedCategoryID })
            ?? categories.first
            ?? Category(
                id: QuickSpendIdentifiers.uncategorizedCategoryID,
                name: "Uncategorized",
                icon: "tray",
                colorHex: "#8E8E93"
            )

        QuickSpendWidgetDraftStore.setSelectedCategoryID(fallback.id)
        return fallback
    }
}

struct QuickSpendAmountWidget: Widget {
    let kind = "QuickSpendAmountWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickSpendWidgetProvider()) { entry in
            QuickSpendAmountWidgetView(entry: entry)
        }
        .configurationDisplayName("Quick Entry")
        .description("Enter an amount and save an expense without opening the app.")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

private struct QuickSpendAmountWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    let entry: QuickSpendWidgetEntry
    private let outerCornerRadius: CGFloat = 36
    private let shellInset: CGFloat = 6

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
    private let keypadValues = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0"]

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(spacing: 8, minButtonHeight: 40, amountFontSize: 30, cardPadding: 10, showsTagline: true, showsHelperText: true)
            content(spacing: 6, minButtonHeight: 34, amountFontSize: 26, cardPadding: 8, showsTagline: false, showsHelperText: false)
        }
        .padding(10)
        .containerBackground(for: .widget) {
            ZStack {
                LinearGradient(
                    colors: containerGradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RoundedRectangle(cornerRadius: outerCornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial.opacity(colorScheme == .dark ? 0.28 : 0.34))
                    .padding(shellInset)
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: max(outerCornerRadius - shellInset, 0),
                            style: .continuous
                        )
                            .strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.07 : 0.1), lineWidth: 0.9)
                            .padding(shellInset)
                    }

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AppTheme.accent.opacity(colorScheme == .dark ? 0.24 : 0.18),
                                .clear
                            ],
                            center: .topLeading,
                            startRadius: 20,
                            endRadius: 220
                        )
                    )
                    .offset(x: -36, y: -48)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.84, green: 0.88, blue: 1.0).opacity(colorScheme == .dark ? 0.16 : 0.1),
                                .clear
                            ],
                            center: .bottomTrailing,
                            startRadius: 24,
                            endRadius: 220
                        )
                    )
                    .offset(x: 28, y: 56)
            }
            .compositingGroup()
            .clipShape(RoundedRectangle(cornerRadius: outerCornerRadius, style: .continuous))
        }
    }

    private func content(
        spacing: CGFloat,
        minButtonHeight: CGFloat,
        amountFontSize: CGFloat,
        cardPadding: CGFloat,
        showsTagline: Bool,
        showsHelperText: Bool
    ) -> some View {
        VStack(spacing: spacing) {
            header(showsTagline: showsTagline)
            amountCard(fontSize: amountFontSize, cardPadding: cardPadding, showsHelperText: showsHelperText)
            keypad(minButtonHeight: minButtonHeight)
            footerActions(minButtonHeight: minButtonHeight)
        }
    }

    private func header(showsTagline: Bool) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("臭粘记账")
                    .font(.system(size: 15, weight: .bold, design: .rounded))

                if showsTagline {
                    Text("Quick capture")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 10)

            HStack(spacing: 6) {
                statPill(title: "Today", value: entry.todayTotal, tint: .secondary)
                statPill(title: "Month", value: entry.monthTotal, tint: .secondary)
                statPill(title: "Balance", value: entry.monthBalance, tint: entry.monthBalance >= 0 ? .blue : .red)
            }
        }
    }

    private func statPill(title: String, value: Decimal, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)

            Text(CurrencyFormatter.string(from: value))
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            AppTheme.calculatorKeyBackground(for: .subtle, colorScheme: colorScheme),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    AppTheme.calculatorKeyBorder(for: .subtle, colorScheme: colorScheme),
                    lineWidth: 0.9
                )
        }
    }

    private func amountCard(fontSize: CGFloat, cardPadding: CGFloat, showsHelperText: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Amount")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)

                Spacer()

                Button(intent: CycleWidgetCategoryIntent()) {
                    Text(entry.selectedCategoryName)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            AppTheme.calculatorKeyBackground(for: .subtle, colorScheme: colorScheme),
                            in: Capsule()
                        )
                        .overlay {
                            Capsule()
                                .strokeBorder(
                                    AppTheme.calculatorKeyBorder(for: .subtle, colorScheme: colorScheme),
                                    lineWidth: 0.8
                                )
                        }
                }
                .buttonStyle(.plain)
            }

            Text(entry.draftState.displayAmount)
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            if entry.draftState.isShowingConfirmation, let message = entry.draftState.confirmationMessage {
                Text(message)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.12), in: Capsule())
            } else if showsHelperText {
                Text("Tap digits, then save without opening the app")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, cardPadding)
        .padding(.vertical, cardPadding)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial.opacity(colorScheme == .dark ? 0.36 : 0.28))
                .overlay(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(colorScheme == .dark ? 0.08 : 0.16),
                            AppTheme.glassTintBlue.opacity(colorScheme == .dark ? 0.08 : 0.12),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                )
        )
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.12 : 0.18), lineWidth: 0.9)
        }
    }

    private func keypad(minButtonHeight: CGFloat) -> some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(keypadValues, id: \.self) { value in
                Button(intent: AppendWidgetDigitIntent(digit: value)) {
                    WidgetKeypadButton(
                        title: value,
                        style: .normal,
                        minHeight: minButtonHeight
                    )
                }
                .buttonStyle(.plain)
            }

            Button(intent: DeleteWidgetDigitIntent()) {
                WidgetKeypadButton(
                    title: "Delete",
                    systemImage: "delete.left",
                    style: .subtle,
                    minHeight: minButtonHeight
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func footerActions(minButtonHeight: CGFloat) -> some View {
        HStack(spacing: 8) {
            Button(intent: ClearWidgetDraftIntent()) {
                WidgetKeypadButton(title: "Clear", style: .subtle, minHeight: minButtonHeight)
            }
            .buttonStyle(.plain)

            Button(intent: SaveWidgetExpenseIntent()) {
                WidgetKeypadButton(
                    title: "Save",
                    systemImage: "checkmark",
                    style: .prominent,
                    minHeight: minButtonHeight
                )
            }
            .buttonStyle(.plain)
            .opacity(canSave ? 1 : 0.4)
            .saturation(canSave ? 1 : 0.45)
            .allowsHitTesting(canSave)
        }
    }

    private var canSave: Bool {
        CurrencyFormatter.decimal(from: entry.draftState.rawAmount).map { $0 > 0 } ?? false
    }

    private var containerGradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.1, green: 0.12, blue: 0.18),
                Color(red: 0.14, green: 0.16, blue: 0.24),
                Color(red: 0.09, green: 0.18, blue: 0.23)
            ]
        }

        return [
            Color(red: 0.95, green: 0.97, blue: 0.995),
            Color(red: 0.92, green: 0.95, blue: 0.99),
            Color(red: 0.97, green: 0.98, blue: 1.0)
        ]
    }
}
