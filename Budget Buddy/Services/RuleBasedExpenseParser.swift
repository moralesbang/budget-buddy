//
//  RuleBasedExpenseParser.swift
//  Budget Buddy
//

import Foundation

/// A heuristic parser used when Apple Intelligence isn't available.
/// Handles phrases like "I just spent $20 at McDonald's" or "4.50 on coffee at Starbucks yesterday".
nonisolated struct RuleBasedExpenseParser: ExpenseParsing {

    func parse(_ text: String, now: Date = .now) async throws -> ParsedExpense {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ExpenseParsingError.emptyInput }

        guard let amount = Self.amount(in: trimmed) else { throw ExpenseParsingError.noAmount }
        let merchant = Self.merchant(in: trimmed)
        let category = Self.category(for: trimmed, merchant: merchant)
        let date = Self.date(in: trimmed, now: now)

        return ParsedExpense(
            amount: amount,
            merchant: merchant,
            category: category,
            date: date,
            usedIntelligence: false
        )
    }

    // MARK: Amount

    static func amount(in text: String) -> Decimal? {
        // Drop thousands separators ("1,200" -> "1200").
        let cleaned = text.replacing(/(\d),(\d{3})/) { "\($0.1)\($0.2)" }

        let patterns: [Regex<(Substring, Substring)>] = [
            /[$€£]\s*(\d+(?:\.\d{1,2})?)/,
            /(\d+(?:\.\d{1,2})?)\s*(?:dollars?|bucks|usd|euros?|pounds?)/.ignoresCase(),
            /(\d+(?:\.\d{1,2})?)/,
        ]
        for pattern in patterns {
            if let match = cleaned.firstMatch(of: pattern),
               let value = Decimal(string: String(match.1), locale: Locale(identifier: "en_US_POSIX")),
               value > 0 {
                return value
            }
        }
        return wordNumber(in: cleaned)
    }

    /// Parses simple spelled-out amounts such as "twenty five dollars" or "a hundred bucks".
    static func wordNumber(in text: String) -> Decimal? {
        let units: [String: Int] = [
            "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
            "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13,
            "fourteen": 14, "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18,
            "nineteen": 19, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50,
            "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90,
        ]
        let words = text.lowercased()
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)

        var total = 0
        var current = 0
        var found = false
        for word in words {
            if let value = units[word] {
                current += value
                found = true
            } else if word == "hundred" {
                current = max(current, 1) * 100
                found = true
            } else if word == "thousand" {
                total += max(current, 1) * 1000
                current = 0
                found = true
            } else if found && (word == "and" || word == "a") {
                continue
            } else if found {
                break
            }
        }
        let value = total + current
        return found && value > 0 ? Decimal(value) : nil
    }

    // MARK: Merchant

    static func merchant(in text: String) -> String {
        // Capture the words after "at"/"from" (or "on" as a weaker signal) up to a time word,
        // another preposition, punctuation, or the end of the phrase.
        let patterns: [Regex<(Substring, Substring)>] = [
            /\b(?:at|from)\s+(.+?)(?=\s+(?:yesterday|today|tonight|this|last|for|on|and)\b|[.!?,]|$)/.ignoresCase(),
            /\bon\s+(.+?)(?=\s+(?:yesterday|today|tonight|this|last|for|at|and)\b|[.!?,]|$)/.ignoresCase(),
        ]
        for pattern in patterns {
            if let match = text.firstMatch(of: pattern) {
                let name = String(match.1).trimmingCharacters(in: .whitespacesAndNewlines)
                if name.rangeOfCharacter(from: .letters) != nil {
                    return name
                }
            }
        }
        return ""
    }

    // MARK: Category

    static let keywords: [ExpenseCategory: [String]] = [
        .coffee: ["coffee", "starbucks", "latte", "cafe", "café", "espresso", "dunkin", "cappuccino"],
        .food: ["mcdonald", "burger", "pizza", "lunch", "dinner", "breakfast", "restaurant", "grocer",
                "food", "taco", "chipotle", "subway", "kfc", "sushi", "trader joe", "whole foods", "wendy"],
        .transport: ["uber", "lyft", "taxi", "cab", "gas", "fuel", "bus", "train", "metro", "parking", "subway fare"],
        .shopping: ["amazon", "target", "walmart", "clothes", "shoes", "shopping", "store", "mall", "petco"],
        .bills: ["rent", "bill", "electric", "water", "internet", "phone", "netflix", "spotify", "subscription", "insurance"],
        .health: ["pharmacy", "doctor", "medicine", "cvs", "walgreens", "dentist", "gym", "hospital"],
        .fun: ["movie", "cinema", "concert", "bar", "drinks", "game", "tickets", "party"],
        .travel: ["flight", "hotel", "airbnb", "airline", "trip", "vacation"],
        .home: ["repair", "furniture", "ikea", "home depot", "plumber", "contractor", "cleaning"],
    ]

    static func category(for text: String, merchant: String) -> ExpenseCategory {
        let haystack = (merchant + " " + text).lowercased()
        // Check the merchant first, since it's the strongest signal.
        for source in [merchant.lowercased(), haystack] where !source.isEmpty {
            for category in ExpenseCategory.allCases {
                if keywords[category, default: []].contains(where: { source.contains($0) }) {
                    return category
                }
            }
        }
        return .other
    }

    // MARK: Date

    static func date(in text: String, now: Date) -> Date {
        let lower = text.lowercased()
        let calendar = Calendar.current
        if lower.contains("day before yesterday") {
            return calendar.date(byAdding: .day, value: -2, to: now) ?? now
        }
        if lower.contains("yesterday") || lower.contains("last night") {
            return calendar.date(byAdding: .day, value: -1, to: now) ?? now
        }
        if let match = lower.firstMatch(of: /(\d+)\s+days?\s+ago/), let days = Int(match.1) {
            return calendar.date(byAdding: .day, value: -min(days, 30), to: now) ?? now
        }
        return now
    }
}
