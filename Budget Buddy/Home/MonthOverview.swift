//
//  MonthOverview.swift
//  Budget Buddy
//

import SwiftData
import SwiftUI

/// Total, trend chart, and day-grouped expense list for a single month.
struct MonthOverview<Header: View>: View {
    let month: Date
    var openExpense: (Expense) -> Void
    let header: Header

    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var expenses: [Expense]
    @State private var selectedDay: Date?
    @ScaledMetric(relativeTo: .caption) private var chartHeight = 104
    @State private var range: SpendingRange = .week

    init(month: Date, openExpense: @escaping (Expense) -> Void, @ViewBuilder header: () -> Header) {
        self.month = month
        self.openExpense = openExpense
        self.header = header()

        let interval = SpendingMath.monthInterval(containing: month)
        let start = interval.start
        let end = interval.end
        _expenses = Query(
            filter: #Predicate<Expense> { $0.date >= start && $0.date < end },
            sort: [SortDescriptor(\.date, order: .reverse)]
        )
    }

    var body: some View {
        let groups = DayGroup.make(from: expenses)
        let totals = SpendingMath.dailyTotals(
            for: expenses.map { ($0.date, $0.amount) },
            inMonthContaining: month
        )

        List {
            VStack(alignment: .leading, spacing: 20) {
                header
                summary(monthTotal: groups.reduce(0) { $0 + $1.total }, totals: range.totals(from: totals))
                Text("Activity")
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.top, 8)
            .padding(.bottom, 8)
            .listRowInsets(rowInsets)
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            if groups.isEmpty {
                emptyState
                    .listRowInsets(rowInsets)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.items) { expense in
                            Button { openExpense(expense) } label: {
                                ExpenseRow(expense: expense)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    delete(expense)
                                }
                            }
                        }
                        .reorderable(collectionID: group.day)
                        .listRowSeparator(.hidden)
                        .listRowInsets(rowInsets)
                        .listRowBackground(Color.clear)
                    } header: {
                        DayHeader(day: group.day, total: group.total)
                            .listRowInsets(rowInsets)
                    }
                }
            }
        }
        .listStyle(.plain)
        .listSectionSpacing(8)
        .environment(\.defaultMinListHeaderHeight, 0)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .bottom)
        .frame(maxWidth: Theme.contentWidth)
        .frame(maxWidth: .infinity)
        .background(Theme.paper)
        .reorderContainer(for: Expense.self, in: Date.self) { difference in
            applyReorder(difference, groups: groups)
        }
        .onChange(of: month) { selectedDay = nil }
        .onChange(of: range) { selectedDay = nil }
    }

    private var rowInsets: EdgeInsets {
        EdgeInsets(top: 3, leading: Theme.horizontalPadding, bottom: 3, trailing: Theme.horizontalPadding)
    }

    private func summary(monthTotal: Decimal, totals: [DailyTotal]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Total spent in \(month.formatted(.dateTime.month(.wide)))")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.summaryMuted)
                Text(Currency.format(monthTotal))
                    .font(.largeTitle.weight(.bold).monospacedDigit())
                    .tracking(-0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(reduceMotion ? .identity : .numericText(value: monthTotal.doubleValue))
                    .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: monthTotal)
            }
            .accessibilityElement(children: .combine)

            Rectangle()
                .fill(Theme.summaryMuted.opacity(0.28))
                .frame(height: 1)
                .accessibilityHidden(true)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    trendTitle.fixedSize()
                    Spacer(minLength: 0)
                    rangeTabs.fixedSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    trendTitle
                    rangeTabs
                }
            }
            SpendingTrendChart(totals: totals, selectedDay: $selectedDay)
                .frame(height: chartHeight)
            chartDetail(totals)
        }
        .foregroundStyle(Theme.summaryInk)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Theme.cardRadius)
                .fill(
                    LinearGradient(
                        colors: [Theme.summaryTop, Theme.summaryBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private var trendTitle: some View {
        Text("Daily spending")
            .font(.subheadline.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
    }

    private var rangeTabs: some View {
        HStack(spacing: 4) {
            ForEach(SpendingRange.allCases, id: \.self) { option in
                Button {
                    range = option
                } label: {
                    Text(option.title)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .foregroundStyle(range == option ? Theme.summaryBottom : Theme.summaryInk)
                        .background {
                            Capsule()
                                .fill(Theme.chartAccent)
                                .opacity(range == option ? 1 : 0)
                        }
                        .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: range)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(range == option ? .isSelected : [])
            }
        }
    }

    private func chartDetail(_ totals: [DailyTotal]) -> some View {
        let selected = selectedDay.flatMap { day in
            totals.first { Calendar.current.isDate($0.day, inSameDayAs: day) }
        }
        let amount = selected?.total ?? totals.reduce(0) { $0 + $1.total }
        let dateLabel: String
        if let selected {
            dateLabel = selected.day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        } else if let first = totals.first, let last = totals.last {
            dateLabel = (first.day..<last.day).formatted(.interval.month(.abbreviated).day())
        } else {
            dateLabel = "Selected period"
        }

        let amountLabel = Text(Currency.format(amount))
            .fontWeight(.semibold)
            .monospacedDigit()
            .contentTransition(reduceMotion ? .identity : .numericText(value: amount.doubleValue))
            .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: amount)

        return ViewThatFits(in: .horizontal) {
            HStack {
                Text(dateLabel).fixedSize()
                Spacer(minLength: 8)
                amountLabel.fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(dateLabel)
                amountLabel
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.summaryMuted)
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "receipt")
                .font(.title2)
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text("No expenses this month")
                .font(.headline)
            Text("Log an expense by voice or enter it manually.")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .budgetCard()
    }

    // MARK: Actions

    private func delete(_ expense: Expense) {
        withAnimation {
            modelContext.delete(expense)
            try? modelContext.save()
        }
    }

    /// Reorders items within a single day. Moves across days are ignored to keep the date intact.
    private func applyReorder(_ difference: ReorderDifference<UUID, Date>, groups: [DayGroup]) {
        guard let firstID = difference.sources.first,
              let group = groups.first(where: { $0.items.contains { $0.id == firstID } }),
              group.day == difference.destination.collectionID
        else { return }

        let position: ReorderPosition<UUID>
        switch difference.destination.position {
        case .before(let id): position = .before(id)
        case .end: position = .end
        }

        let newOrder = DayOrdering.move(group.items.map(\.id), moving: difference.sources, to: position)
        let byID = Dictionary(uniqueKeysWithValues: group.items.map { ($0.id, $0) })
        withAnimation {
            for (index, id) in newOrder.enumerated() {
                byID[id]?.sortIndex = Double(index)
            }
        }
        try? modelContext.save()
    }
}

// MARK: - Grouping

struct DayGroup: Identifiable {
    let day: Date
    let items: [Expense]
    var id: Date { day }
    var total: Decimal { items.reduce(0) { $0 + $1.amount } }

    /// Groups expenses by calendar day (newest day first), ordered within a day by `sortIndex`.
    static func make(from expenses: [Expense], calendar: Calendar = .current) -> [DayGroup] {
        Dictionary(grouping: expenses) { calendar.startOfDay(for: $0.date) }
            .map { day, items in
                DayGroup(
                    day: day,
                    items: items.sorted {
                        $0.sortIndex == $1.sortIndex ? $0.date > $1.date : $0.sortIndex < $1.sortIndex
                    }
                )
            }
            .sorted { $0.day > $1.day }
    }
}

private struct DayHeader: View {
    let day: Date
    let total: Decimal

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).fixedSize()
                Spacer(minLength: 10)
                Text(Currency.format(-total)).monospacedDigit().fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(Currency.format(-total)).monospacedDigit()
            }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Theme.muted)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.paper)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var title: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }
}
