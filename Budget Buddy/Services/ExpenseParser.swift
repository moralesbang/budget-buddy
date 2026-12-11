//
//  ExpenseParser.swift
//  Budget Buddy
//

import Foundation
import FoundationModels

/// A structured expense extracted from free-form speech. Any field may be missing;
/// the user confirms and fills gaps on the keypad screen.
nonisolated struct ParsedExpense: Equatable, Sendable {
    var amount: Decimal?
    var merchant: String
    var category: ExpenseCategory
    var date: Date
    /// True when Apple Intelligence produced the result, false for the rule-based fallback.
    var usedIntelligence: Bool
}

nonisolated enum ExpenseParsingError: Error, Equatable {
    case emptyInput
    case noAmount
}

nonisolated protocol ExpenseParsing: Sendable {
    func parse(_ text: String, now: Date) async throws -> ParsedExpense
}

/// Picks Apple Intelligence when it's ready, and falls back to rules when it isn't
/// or when the model call fails.
nonisolated struct SmartExpenseParser: ExpenseParsing {
    private let rules = RuleBasedExpenseParser()

    func parse(_ text: String, now: Date = .now) async throws -> ParsedExpense {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ExpenseParsingError.emptyInput }

        let ruleResult = try? await rules.parse(trimmed, now: now)

        guard SystemLanguageModel.default.isAvailable else {
            if let ruleResult { return ruleResult }
            throw ExpenseParsingError.noAmount
        }

        do {
            var result = try await IntelligentExpenseParser().parse(trimmed, now: now)
            // The rules are reliable at spotting explicit numbers; prefer them if the model missed one.
            if result.amount == nil, let amount = ruleResult?.amount {
                result.amount = amount
            }
            return result
        } catch {
            if let ruleResult { return ruleResult }
            throw error
        }
    }
}

// MARK: - Foundation Models

@Generable(description: "A single expense extracted from what the user said.")
nonisolated struct ExpenseDraft {
    @Guide(description: "The amount of money spent as a plain number without currency symbols, e.g. 20 or 8.95. Use 0 if no amount was mentioned.")
    var amount: Double

    @Guide(description: "The business, store, or person that was paid, with natural capitalization, e.g. \"McDonald's\". Use an empty string if none was mentioned.")
    var merchant: String

    var category: ExpenseCategory

    @Guide(description: "How many days ago the expense happened: 0 for today, 1 for yesterday.", .range(0...30))
    var daysAgo: Int
}

nonisolated struct IntelligentExpenseParser: ExpenseParsing {
    private static let instructions = """
        You extract a single expense from a short phrase a person said out loud, \
        such as "I just spent $20 at McDonald's". \
        Only use information that is in the phrase. Never invent a merchant or an amount. \
        Pick the closest category: food for meals, groceries, and restaurants; coffee for cafés; \
        transport for rides, taxis, fuel, and transit; shopping for retail and online purchases; \
        bills for utilities, rent, and subscriptions; health for pharmacy and doctors; \
        fun for entertainment; travel for flights and hotels; home for repairs and furniture; \
        other when nothing fits.
        """

    func parse(_ text: String, now: Date = .now) async throws -> ParsedExpense {
        let session = LanguageModelSession(instructions: Self.instructions)
        let response = try await session.respond(
            to: "Phrase: \(text)",
            generating: ExpenseDraft.self
        )
        let draft = response.content

        let amount: Decimal? = draft.amount > 0
            ? Decimal(string: String(format: "%.2f", draft.amount), locale: Locale(identifier: "en_US_POSIX"))
            : nil
        let date = Calendar.current.date(byAdding: .day, value: -max(0, draft.daysAgo), to: now) ?? now

        return ParsedExpense(
            amount: amount,
            merchant: draft.merchant.trimmingCharacters(in: .whitespacesAndNewlines),
            category: draft.category,
            date: date,
            usedIntelligence: true
        )
    }
}
