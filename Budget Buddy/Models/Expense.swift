//
//  Expense.swift
//  Budget Buddy
//

import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID = UUID()
    var amount: Decimal = 0
    var merchant: String = ""
    var categoryRaw: String = ExpenseCategory.other.rawValue
    var date: Date = Date.now
    /// Manual position within the expense's day. Lower values appear first.
    var sortIndex: Double = 0
    /// The spoken phrase this expense was parsed from, if any.
    var transcript: String?

    init(
        amount: Decimal,
        merchant: String,
        category: ExpenseCategory,
        date: Date,
        sortIndex: Double = 0,
        transcript: String? = nil
    ) {
        self.amount = amount
        self.merchant = merchant
        self.categoryRaw = category.rawValue
        self.date = date
        self.sortIndex = sortIndex
        self.transcript = transcript
    }

    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }
}

extension Expense {
    /// Sample data for previews.
    static func samples(now: Date = .now) -> [Expense] {
        let calendar = Calendar.current
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: -offset, to: now) ?? now }
        return [
            Expense(amount: 179.99, merchant: "petco", category: .shopping, date: day(0), sortIndex: 0),
            Expense(amount: 8.95, merchant: "starbucks", category: .coffee, date: day(0), sortIndex: 1),
            Expense(amount: 75, merchant: "jude contractor", category: .home, date: day(1), sortIndex: 0),
            Expense(amount: 15, merchant: "uber", category: .transport, date: day(1), sortIndex: 1),
            Expense(amount: 42.30, merchant: "trader joe's", category: .food, date: day(3), sortIndex: 0),
            Expense(amount: 12, merchant: "cinema", category: .fun, date: day(5), sortIndex: 0),
            Expense(amount: 60, merchant: "electric co", category: .bills, date: day(8), sortIndex: 0),
        ]
    }
}
