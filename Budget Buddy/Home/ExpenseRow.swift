//
//  ExpenseRow.swift
//  Budget Buddy
//

import SwiftUI

struct ExpenseRow: View {
    let expense: Expense

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let detailsLayout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            Image(systemName: expense.category.symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 38, height: 38)
                .background(Theme.keyFill, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)

            detailsLayout {
                VStack(alignment: .leading, spacing: 3) {
                    Text(expense.merchant.isEmpty ? expense.category.name.capitalized : expense.merchant)
                        .font(.subheadline.weight(.semibold))
                    if !expense.merchant.isEmpty {
                        Text(expense.category.name.capitalized)
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(Currency.format(-expense.amount))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .layoutPriority(1)
            }

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Edits this expense")
    }
}
