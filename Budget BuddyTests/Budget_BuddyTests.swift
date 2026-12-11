//
//  Budget_BuddyTests.swift
//  Budget BuddyTests
//

import Foundation
import Testing
@testable import Budget_Buddy

@Suite("Rule-based expense parser")
struct RuleBasedExpenseParserTests {
    let parser = RuleBasedExpenseParser()
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func parsesDollarAmountAndMerchant() async throws {
        let result = try await parser.parse("I just spent $20 at McDonald's.", now: now)
        #expect(result.amount == 20)
        #expect(result.merchant == "McDonald's")
        #expect(result.category == .food)
        #expect(result.usedIntelligence == false)
    }

    @Test func parsesDecimalsCategoryAndYesterday() async throws {
        let result = try await parser.parse("spent 4.50 on coffee at Starbucks yesterday", now: now)
        #expect(result.amount == Decimal(string: "4.5"))
        #expect(result.merchant == "Starbucks")
        #expect(result.category == .coffee)
        let expected = Calendar.current.date(byAdding: .day, value: -1, to: now)
        #expect(result.date == expected)
    }

    @Test func parsesSpelledOutAmount() async throws {
        let result = try await parser.parse("twenty five dollars at Uber", now: now)
        #expect(result.amount == 25)
        #expect(result.category == .transport)
    }

    @Test func handlesThousandsSeparators() async throws {
        let result = try await parser.parse("paid 1,200 for rent", now: now)
        #expect(result.amount == 1200)
        #expect(result.category == .bills)
    }

    @Test func throwsWithoutAmount() async {
        await #expect(throws: ExpenseParsingError.noAmount) {
            try await parser.parse("lunch at the corner place", now: now)
        }
    }

    @Test func throwsOnEmptyInput() async {
        await #expect(throws: ExpenseParsingError.emptyInput) {
            try await parser.parse("   ", now: now)
        }
    }
}

@Suite("Daily totals")
struct DailyTotalsTests {
    let calendar = Calendar.current

    @Test func zeroFillsAndSumsPerDay() throws {
        let monthStart = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 1)))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 5, hour: 12)))
        let day2 = try #require(calendar.date(byAdding: .hour, value: 30, to: monthStart)) // Oct 2, 6am
        let day4 = try #require(calendar.date(byAdding: .day, value: 3, to: monthStart))
        let outside = try #require(calendar.date(byAdding: .day, value: -1, to: monthStart))

        let totals = SpendingMath.dailyTotals(
            for: [(day2, 10), (day2, 5.5), (day4, 20), (outside, 99)],
            inMonthContaining: monthStart,
            today: today,
            calendar: calendar
        )

        #expect(totals.count == 5) // Oct 1...5, stopping at today
        #expect(totals.map(\.total) == [0, 15.5, 0, 20, 0])
    }

    @Test func pastMonthIncludesEveryDay() throws {
        let february = try #require(calendar.date(from: DateComponents(year: 2026, month: 2, day: 10)))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 1)))
        let totals = SpendingMath.dailyTotals(for: [], inMonthContaining: february, today: today, calendar: calendar)
        #expect(totals.count == 28)
    }
}

@Suite("Chart range selection")
struct SpendingRangeTests {
    let totals = (1...10).map {
        DailyTotal(day: Date(timeIntervalSince1970: TimeInterval($0)), total: Decimal($0))
    }

    @Test func weekUsesTrailingSevenDays() {
        #expect(SpendingRange.week.totals(from: totals).map(\.total) == [4, 5, 6, 7, 8, 9, 10])
    }

    @Test func weekKeepsShortMonthsIntact() {
        let shortTotals = Array(totals.prefix(4))
        #expect(SpendingRange.week.totals(from: shortTotals).map(\.total) == [1, 2, 3, 4])
    }
}

@Suite("Reordering within a day")
struct DayOrderingTests {
    @Test func movesItemBeforeTarget() {
        let result = DayOrdering.move(["a", "b", "c", "d"], moving: ["d"], to: .before("b"))
        #expect(result == ["a", "d", "b", "c"])
    }

    @Test func movesItemToEnd() {
        let result = DayOrdering.move(["a", "b", "c"], moving: ["a"], to: .end)
        #expect(result == ["b", "c", "a"])
    }

    @Test func keepsRelativeOrderOfMultipleItems() {
        let result = DayOrdering.move(["a", "b", "c", "d"], moving: ["d", "b"], to: .before("a"))
        #expect(result == ["b", "d", "a", "c"])
    }

    @Test func unknownTargetAppends() {
        let result = DayOrdering.move(["a", "b"], moving: ["a"], to: .before("zzz"))
        #expect(result == ["b", "a"])
    }
}

@Suite("Keypad amount input")
struct AmountInputTests {
    @Test func enforcesSingleDecimalPointAndTwoPlaces() {
        var text = ""
        for key in ["1", "2", ".", "5", "0", "9", "."] {
            text = AmountInput.appending(key, to: text)
        }
        #expect(text == "12.50")
    }

    @Test func leadingDecimalGetsZero() {
        #expect(AmountInput.appending(".", to: "") == "0.")
    }

    @Test func replacesLeadingZero() {
        #expect(AmountInput.appending("7", to: "0") == "7")
    }

    @Test func formatsStoredAmountsForEditing() {
        #expect(AmountInput.text(for: 20) == "20")
        #expect(AmountInput.text(for: Decimal(string: "8.5")!) == "8.50")
    }
}
