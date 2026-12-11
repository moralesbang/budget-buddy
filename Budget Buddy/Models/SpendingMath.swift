//
//  SpendingMath.swift
//  Budget Buddy
//

import Foundation

/// Total spent on a single calendar day.
nonisolated struct DailyTotal: Identifiable, Hashable, Sendable {
    let day: Date
    let total: Decimal
    var id: Date { day }
}

nonisolated enum SpendingMath {
    /// The half-open date interval covering the month that contains `date`.
    static func monthInterval(containing date: Date, calendar: Calendar = .current) -> DateInterval {
        calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
    }

    /// One entry per day of the month (zero-filled), summing `entries` that fall on each day.
    /// Days after `today` are omitted so the trend line stops at the present.
    static func dailyTotals(
        for entries: [(date: Date, amount: Decimal)],
        inMonthContaining month: Date,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> [DailyTotal] {
        let interval = monthInterval(containing: month, calendar: calendar)
        var sums: [Date: Decimal] = [:]
        for entry in entries where interval.contains(entry.date) {
            sums[calendar.startOfDay(for: entry.date), default: 0] += entry.amount
        }

        let lastDay = min(interval.end.addingTimeInterval(-1), max(today, interval.start))
        var result: [DailyTotal] = []
        var day = interval.start
        while day <= lastDay {
            result.append(DailyTotal(day: day, total: sums[day] ?? 0))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result
    }
}

/// Where dragged items should land, mirroring SwiftUI's `ReorderDifference` destination.
nonisolated enum ReorderPosition<ID: Hashable> {
    case before(ID)
    case end
}

nonisolated enum DayOrdering {
    /// Returns `ids` with `moving` removed and reinserted at `position`, preserving the
    /// relative order of the moved items.
    static func move<ID: Hashable>(_ ids: [ID], moving: [ID], to position: ReorderPosition<ID>) -> [ID] {
        let movingSet = Set(moving)
        guard !movingSet.isEmpty else { return ids }
        let moved = ids.filter { movingSet.contains($0) }
        var remaining = ids.filter { !movingSet.contains($0) }
        switch position {
        case .before(let target):
            let index = remaining.firstIndex(of: target) ?? remaining.endIndex
            remaining.insert(contentsOf: moved, at: index)
        case .end:
            remaining.append(contentsOf: moved)
        }
        return remaining
    }
}

nonisolated enum Currency {
    /// The user's local currency, falling back to USD.
    static var code: String { Locale.current.currency?.identifier ?? "USD" }

    static func format(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: code).precision(.fractionLength(2)))
    }

    /// The currency symbol for the user's locale (e.g. "$", "€").
    static var symbol: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.currencySymbol ?? "$"
    }
}
