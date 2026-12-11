//
//  ExpenseCategory.swift
//  Budget Buddy
//

import Foundation
import FoundationModels

/// The fixed set of spending categories. Raw values are persisted, so never rename them.
@Generable(description: "The category that best describes what the money was spent on.")
nonisolated enum ExpenseCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case food
    case coffee
    case transport
    case shopping
    case bills
    case health
    case fun
    case travel
    case home
    case other

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .food: "🍔"
        case .coffee: "☕️"
        case .transport: "🚕"
        case .shopping: "🛍️"
        case .bills: "🧾"
        case .health: "💊"
        case .fun: "🎉"
        case .travel: "✈️"
        case .home: "🛠️"
        case .other: "💸"
        }
    }

    var name: String { rawValue }

    var symbol: String {
        switch self {
        case .food: "fork.knife"
        case .coffee: "cup.and.saucer.fill"
        case .transport: "car.fill"
        case .shopping: "bag.fill"
        case .bills: "doc.text.fill"
        case .health: "cross.case.fill"
        case .fun: "party.popper.fill"
        case .travel: "airplane"
        case .home: "house.fill"
        case .other: "questionmark.circle.fill"
        }
    }
}
