import Charts
import SwiftData
import SwiftUI

private struct TimeBucket: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let startDate: Date
    let dateInterval: DateInterval
    let transactionCount: Int
}

private struct HorizontalBucketStrip: View {
    let buckets: [TimeBucket]
    @Binding var selectionID: String

    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var selectionAnimation

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(buckets) { bucket in
                        let isSelected = selectionID == bucket.id
                        let hasTransactions = bucket.transactionCount > 0

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                selectionID = isSelected ? "" : bucket.id
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Text(bucket.subtitle.uppercased())
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? Color.white.opacity(0.9) : .secondary)
                                    .lineLimit(1)

                                Text(bucket.title)
                                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                                    .foregroundStyle(isSelected ? .white : AppTheme.ink)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)

                                ZStack {
                                    Circle()
                                        .fill(hasTransactions ? AppTheme.accent.opacity(isSelected ? 0.24 : 0.18) : Color.clear)
                                        .frame(width: 14, height: 14)

                                    Circle()
                                        .fill(hasTransactions
                                            ? (isSelected ? Color.white.opacity(0.92) : AppTheme.accent.opacity(0.92))
                                            : Color.clear
                                        )
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .frame(width: 88, height: 82)
                            .background {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    AppTheme.accent.opacity(0.92),
                                                    AppTheme.accentSoft.opacity(0.82),
                                                    Color.white.opacity(0.14)
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .matchedGeometryEffect(id: "selectedDate", in: selectionAnimation)
                                } else {
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .fill(Color.white.opacity(colorScheme == .dark ? 0.07 : 0.12))
                                        .overlay {
                                            LinearGradient(
                                                colors: [
                                                    Color.white.opacity(colorScheme == .dark ? 0.1 : 0.18),
                                                    AppTheme.glassTintBlue.opacity(colorScheme == .dark ? 0.04 : 0.09),
                                                    Color.clear
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                        }
                                }
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(
                                        isSelected
                                            ? Color.white.opacity(0.22)
                                            : Color.white.opacity(colorScheme == .dark ? 0.12 : 0.24),
                                        lineWidth: 0.9
                                    )
                            }
                            .shadow(
                                color: isSelected ? AppTheme.accent.opacity(0.22) : Color.black.opacity(0.02),
                                radius: isSelected ? 18 : 10,
                                y: isSelected ? 10 : 5
                            )
                        }
                        .buttonStyle(.plain)
                        .id(bucket.id)
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 4)
            }
            .onAppear {
                scrollToSelection(using: proxy, animated: false)
            }
            .onChange(of: selectionID) { _, _ in
                scrollToSelection(using: proxy, animated: true)
            }
            .onChange(of: buckets) { _, _ in
                scrollToSelection(using: proxy, animated: false)
            }
        }
    }

    private func scrollToSelection(using proxy: ScrollViewProxy, animated: Bool) {
        guard let targetID = buckets.contains(where: { $0.id == selectionID }) ? selectionID : buckets.last?.id else { return }
        if animated {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                proxy.scrollTo(targetID, anchor: .center)
            }
        } else {
            proxy.scrollTo(targetID, anchor: .center)
        }
    }
}

private struct HorizontalDayStrip: View {
    let dates: [Date]
    let activeDates: Set<Date>
    @Binding var selectedDate: Date?

    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var selectionAnimation
    private let calendar = Calendar.current

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 8) {
                    ForEach(dates, id: \.self) { date in
                        let isSelected = selectedDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false
                        let hasTransactions = activeDates.contains(calendar.startOfDay(for: date))

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                selectedDate = isSelected ? nil : date
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Text(date.formatted(.dateTime.weekday(.narrow)))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? Color.white.opacity(0.9) : .secondary)

                                Text(date.formatted(.dateTime.day()))
                                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                                    .foregroundStyle(isSelected ? .white : AppTheme.ink)
                                    .monospacedDigit()

                                Circle()
                                    .fill(hasTransactions
                                        ? (isSelected ? Color.white.opacity(0.92) : AppTheme.accent.opacity(0.92))
                                        : Color.clear
                                    )
                                    .frame(width: 5, height: 5)
                            }
                            .frame(width: 56, height: 68)
                            .background {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    AppTheme.accent.opacity(0.92),
                                                    AppTheme.accentSoft.opacity(0.82),
                                                    Color.white.opacity(0.14)
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .matchedGeometryEffect(id: "selectedDay", in: selectionAnimation)
                                } else {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.white.opacity(colorScheme == .dark ? 0.06 : 0.1))
                                }
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Color.white.opacity(isSelected ? 0.2 : (colorScheme == .dark ? 0.1 : 0.18)), lineWidth: 0.8)
                            }
                        }
                        .buttonStyle(.plain)
                        .id(dayID(for: date))
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 2)
            }
            .onAppear {
                scrollToSelection(using: proxy, animated: false)
            }
            .onChange(of: selectedDate) { _, _ in
                scrollToSelection(using: proxy, animated: true)
            }
            .onChange(of: dates) { _, _ in
                scrollToSelection(using: proxy, animated: false)
            }
        }
    }

    private func dayID(for date: Date) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
    }

    private func scrollToSelection(using proxy: ScrollViewProxy, animated: Bool) {
        guard let target = selectedDate ?? dates.first(where: { calendar.isDateInToday($0) }) ?? dates.first else { return }
        let targetID = dayID(for: target)
        if animated {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                proxy.scrollTo(targetID, anchor: .center)
            }
        } else {
            proxy.scrollTo(targetID, anchor: .center)
        }
    }
}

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
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]

    @State private var editingTransaction: Transaction?
    @State private var deleteErrorMessage: String?
    @State private var period: AnalyticsPeriod = .month
    @State private var selectedYear: Int = Calendar.current.component(.year, from: .now)
    @State private var selectedMonth: Int = Calendar.current.component(.month, from: .now)
    @State private var selectedWeekID: String = ""
    @State private var selectedDay: Date? = nil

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
        let filteredTransactions = scopedTransactions
        let sections = viewModel.sections(from: filteredTransactions)
        let categoriesById = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        let categorySummaries = TransactionAnalytics.categorySummaries(from: filteredTransactions, categoriesById: categoriesById)
        let buckets = filterBuckets
        let selectionBinding = bucketSelectionBinding
        let dayStripDates = visibleDayDates
        let dayDots = visibleDayMarkers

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
                .onChange(of: period) { _, _ in
                    syncSelectionState()
                }

                GlassPanel {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(dateFilterTitle)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.secondary)

                                Text(dateFilterSubtitle)
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary.opacity(0.9))
                            }

                            Spacer()
                        }

                        HorizontalBucketStrip(
                            buckets: buckets,
                            selectionID: selectionBinding
                        )

                        if !dayStripDates.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Daily View")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.secondary)

                                HorizontalDayStrip(
                                    dates: dayStripDates,
                                    activeDates: dayDots,
                                    selectedDate: $selectedDay
                                )
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }

                        HStack(spacing: 8) {
                            Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            Text(scopeDescription)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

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
                        message: "Try another time bucket or add new expenses."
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
        .onAppear {
            syncSelectionState()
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

    private var scopedTransactions: [Transaction] {
        guard let interval = selectedInterval else { return transactions.sorted { $0.date > $1.date } }
        let scoped = transactions
            .filter { interval.contains($0.date) }
            .sorted { $0.date > $1.date }
        guard let selectedDay else { return scoped }
        return scoped.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDay) }
    }

    private var dateFilterTitle: String {
        switch period {
        case .week:
            return weekFilterHeader
        case .month:
            return monthFilterHeader
        case .year:
            return "Timeline"
        }
    }

    private var dateFilterSubtitle: String {
        switch period {
        case .week:
            return "Pick a week bucket inside \(monthFilterHeader.lowercased())."
        case .month:
            return "Pick one of the 12 months in \(selectedYear)."
        case .year:
            return "Swipe across years from your first record until now."
        }
    }

    private var availableYearOptions: [Int] {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: .now)
        let minYear = transactions
            .map { calendar.component(.year, from: $0.date) }
            .min() ?? currentYear
        return Array(minYear...currentYear)
    }

    private var filterBuckets: [TimeBucket] {
        switch period {
        case .week:
            return weekBuckets
        case .month:
            return monthBuckets
        case .year:
            return yearBuckets
        }
    }

    private var bucketSelectionBinding: Binding<String> {
        Binding(
            get: {
                switch period {
                case .week:
                    return selectedWeekID
                case .month:
                    return selectedMonth == 0 ? "" : String(selectedMonth)
                case .year:
                    return selectedYear == 0 ? "" : String(selectedYear)
                }
            },
            set: { newValue in
                withAnimation(.spring(response: 0.26, dampingFraction: 0.9)) {
                    selectedDay = nil
                    switch period {
                    case .week:
                        selectedWeekID = newValue
                    case .month:
                        selectedMonth = Int(newValue) ?? 0
                    case .year:
                        selectedYear = Int(newValue) ?? 0
                    }
                }
            }
        )
    }

    private var selectedInterval: DateInterval? {
        let calendar = Calendar.current
        switch period {
        case .week:
            if let selected = weekBuckets.first(where: { $0.id == selectedWeekID })?.dateInterval {
                return selected
            }
            guard
                let monthDate = calendar.date(from: DateComponents(year: selectedYear, month: selectedMonth, day: 1))
            else { return nil }
            return calendar.dateInterval(of: .month, for: monthDate)
        case .month:
            if let selected = monthBuckets.first(where: { $0.id == String(selectedMonth) })?.dateInterval {
                return selected
            }
            guard selectedYear != 0,
                  let yearDate = calendar.date(from: DateComponents(year: selectedYear, month: 1, day: 1))
            else { return nil }
            return calendar.dateInterval(of: .year, for: yearDate)
        case .year:
            if let selected = yearBuckets.first(where: { $0.id == String(selectedYear) })?.dateInterval {
                return selected
            }
            return nil
        }
    }

    private var visibleDayDates: [Date] {
        let calendar = Calendar.current
        guard period == .week else { return [] }
        guard let interval = selectedInterval else { return [] }
        let days = calendar.dateComponents([.day], from: interval.start, to: interval.end).day ?? 0
        guard days <= 31 else { return [] }

        var dates: [Date] = []
        var cursor = calendar.startOfDay(for: interval.start)
        let end = calendar.startOfDay(for: interval.end)

        while cursor < end {
            dates.append(cursor)
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return dates
    }

    private var visibleDayMarkers: Set<Date> {
        let calendar = Calendar.current
        guard period == .week else { return [] }
        guard let interval = selectedInterval else { return [] }
        return Set(
            transactions
                .filter { interval.contains($0.date) }
                .map { calendar.startOfDay(for: $0.date) }
        )
    }

    private var weekBuckets: [TimeBucket] {
        let calendar = Calendar.current
        guard
            let monthDate = calendar.date(from: DateComponents(year: selectedYear, month: selectedMonth, day: 1)),
            let monthInterval = calendar.dateInterval(of: .month, for: monthDate)
        else { return [] }

        var buckets: [TimeBucket] = []
        var cursor = monthInterval.start
        var index = 1

        while cursor < monthInterval.end {
            guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: cursor) else { break }

            let start = max(weekInterval.start, monthInterval.start)
            let end = min(weekInterval.end, monthInterval.end)
            let bucketInterval = DateInterval(start: start, end: end)
            let count = transactions.filter { bucketInterval.contains($0.date) }.count
            let rangeEnd = calendar.date(byAdding: .day, value: -1, to: end) ?? end
            let title = compactRangeTitle(from: start, to: rangeEnd, calendar: calendar)

            buckets.append(
                TimeBucket(
                    id: weekID(for: weekInterval.start),
                    title: title,
                    subtitle: "Week \(index)",
                    startDate: weekInterval.start,
                    dateInterval: bucketInterval,
                    transactionCount: count
                )
            )

            index += 1
            cursor = weekInterval.end
        }

        return buckets
    }

    private var monthBuckets: [TimeBucket] {
        let calendar = Calendar.current

        return (1...12).compactMap { month in
            guard
                let date = calendar.date(from: DateComponents(year: selectedYear, month: month, day: 1)),
                let interval = calendar.dateInterval(of: .month, for: date)
            else { return nil }

            let count = transactions.filter { interval.contains($0.date) }.count
            return TimeBucket(
                id: String(month),
                title: date.formatted(.dateTime.month(.abbreviated)),
                subtitle: "\(month)",
                startDate: date,
                dateInterval: interval,
                transactionCount: count
            )
        }
    }

    private var yearBuckets: [TimeBucket] {
        let calendar = Calendar.current

        return availableYearOptions.compactMap { year in
            guard
                let date = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
                let interval = calendar.dateInterval(of: .year, for: date)
            else { return nil }

            let count = transactions.filter { interval.contains($0.date) }.count
            return TimeBucket(
                id: String(year),
                title: String(year),
                subtitle: count > 0 ? "\(count) items" : "No data",
                startDate: date,
                dateInterval: interval,
                transactionCount: count
            )
        }
    }

    private var monthFilterHeader: String {
        let calendar = Calendar.current
        let date = calendar.date(from: DateComponents(year: selectedYear, month: selectedMonth, day: 1)) ?? .now
        return date.formatted(.dateTime.month(.wide).year())
    }

    private var weekFilterHeader: String {
        selectedInterval.map {
            compactRangeTitle(from: $0.start, to: $0.end.addingTimeInterval(-1), calendar: Calendar.current)
        } ?? "Weekly View"
    }

    private var scopeDescription: String {
        if let selectedDay {
            return "Showing \(selectedDay.formatted(.dateTime.month(.abbreviated).day().year())) only. Tap again to return."
        }

        switch period {
        case .week:
            return selectedWeekID.isEmpty
                ? "Showing all records from \(monthFilterHeader)."
                : "Showing records from the selected week in \(monthFilterHeader)."
        case .month:
            return selectedMonth == 0
                ? "Showing all records from \(selectedYear)."
                : "Showing records for \(monthFilterHeader)."
        case .year:
            return selectedYear == 0
                ? "Showing all records across every year."
                : "Showing all records from \(selectedYear)."
        }
    }

    private func syncSelectionState() {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: .now)
        let currentMonth = calendar.component(.month, from: .now)

        if period != .year && selectedYear == 0 {
            selectedYear = availableYearOptions.last(where: { $0 == currentYear }) ?? availableYearOptions.last ?? currentYear
        }

        if selectedYear != 0 && !availableYearOptions.contains(selectedYear) {
            selectedYear = availableYearOptions.first ?? currentYear
        }

        if period == .year {
            return
        }

        if selectedYear == currentYear {
            selectedMonth = min(max(selectedMonth, 1), 12)
        } else if !(1...12).contains(selectedMonth) {
            selectedMonth = currentMonth
        }

        let buckets = weekBuckets
        if !buckets.contains(where: { $0.id == selectedWeekID }) {
            if let currentWeek = buckets.first(where: { $0.dateInterval.contains(.now) }) {
                selectedWeekID = currentWeek.id
            } else {
                selectedWeekID = buckets.first?.id ?? ""
            }
        }

        if let selectedDay, let interval = selectedInterval, !interval.contains(selectedDay) {
            self.selectedDay = nil
        }
    }

    private func weekID(for date: Date) -> String {
        let components = Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return "\(components.yearForWeekOfYear ?? 0)-W\(components.weekOfYear ?? 0)"
    }

    private func compactRangeTitle(from start: Date, to end: Date, calendar: Calendar) -> String {
        if calendar.isDate(start, equalTo: end, toGranularity: .month) {
            let month = start.formatted(.dateTime.month(.abbreviated))
            let startDay = start.formatted(.dateTime.day())
            let endDay = end.formatted(.dateTime.day())
            return "\(month) \(startDay) - \(endDay)"
        }

        return "\(start.formatted(.dateTime.month(.abbreviated).day())) - \(end.formatted(.dateTime.month(.abbreviated).day()))"
    }
}
