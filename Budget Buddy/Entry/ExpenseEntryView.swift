//
//  ExpenseEntryView.swift
//  Budget Buddy
//

import SwiftData
import SwiftUI

/// Keypad screen for adding, confirming a voice-parsed, or editing an expense.
struct ExpenseEntryView: View {
    private let expense: Expense?
    private let transcript: String?
    private let usedIntelligence: Bool

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var amountText: String
    @State private var merchant: String
    @State private var category: ExpenseCategory
    @State private var date: Date
    @FocusState private var merchantFocused: Bool

    /// - Parameters:
    ///   - expense: An existing expense to edit, or `nil` to create a new one.
    ///   - prefill: Values parsed from speech to start with.
    ///   - transcript: What the user said, shown for reference.
    init(expense: Expense? = nil, prefill: ParsedExpense? = nil, transcript: String? = nil) {
        self.expense = expense
        self.transcript = transcript ?? expense?.transcript
        self.usedIntelligence = prefill?.usedIntelligence ?? false

        let amount = expense?.amount ?? prefill?.amount
        self.amountText = amount.map(AmountInput.text(for:)) ?? ""
        self.merchant = expense?.merchant ?? prefill?.merchant ?? ""
        self.category = expense?.category ?? prefill?.category ?? .other
        self.date = expense?.date ?? prefill?.date ?? .now
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    amountDisplay
                    expenseDetails
                    if let transcript, !transcript.isEmpty {
                        transcriptLabel(transcript)
                    }
                    keypad
                }
                .frame(maxWidth: Theme.contentWidth)
                .padding(.horizontal, Theme.horizontalPadding)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.paper)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(expense == nil ? "Save expense" : "Save changes", action: save)
                    .buttonStyle(.primary)
                    .disabled(!canSave)
                    .frame(maxWidth: Theme.contentWidth)
                    .padding(.horizontal, Theme.horizontalPadding)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Theme.paper.ignoresSafeArea(edges: .bottom))
            }
        }
        .sensoryFeedback(.selection, trigger: amountText)
    }

    private var title: String {
        if expense != nil { return "Edit expense" }
        return transcript == nil ? "New expense" : "Review expense"
    }

    private var amountDisplay: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Amount")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            Text(Currency.symbol + (amountText.isEmpty ? "0" : AmountInput.localized(amountText)))
                .font(.largeTitle.weight(.bold).monospacedDigit())
                .tracking(-0.8)
                .foregroundStyle(amountText.isEmpty ? Theme.muted : Theme.ink)
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(amountText) ?? 0))
                .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: amountText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel("Amount")
                .accessibilityValue(Currency.symbol + (amountText.isEmpty ? "0" : AmountInput.localized(amountText)))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .budgetCard()
    }

    private var expenseDetails: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Date")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.muted)
                Text(date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .accessibilityElement(children: .combine)

            DateStrip(selection: $date)
                .contentMargins(.horizontal, 12, for: .scrollContent)
                .padding(.vertical, 8)

            Divider().padding(.horizontal, 12)

            Menu {
                Picker("Category", selection: $category) {
                    ForEach(ExpenseCategory.allCases) { option in
                        Label(option.name.capitalized, systemImage: option.symbol).tag(option)
                    }
                }
            } label: {
                HStack {
                    Label("Category", systemImage: category.symbol)
                    Spacer(minLength: 8)
                    Text(category.name.capitalized)
                        .foregroundStyle(Theme.accent)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Category")
            .accessibilityValue(category.name.capitalized)

            Divider().padding(.horizontal, 12)

            HStack(spacing: 8) {
                Label("Merchant", systemImage: "storefront")
                    .accessibilityHidden(true)
                TextField("Optional", text: $merchant)
                    .multilineTextAlignment(.trailing)
                    .focused($merchantFocused)
                    .submitLabel(.done)
                    .onSubmit { merchantFocused = false }
                    .textInputAutocapitalization(.words)
                    .accessibilityLabel("Merchant")
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
        }
        .budgetCard()
    }

    private func transcriptLabel(_ text: String) -> some View {
        Label {
            Text("“\(text)”")
        } icon: {
            Image(systemName: usedIntelligence ? "sparkles" : "waveform")
        }
        .font(.footnote)
        .foregroundStyle(Theme.muted)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .budgetCard()
    }

    private var keypad: some View {
        let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0"]
        return Grid(horizontalSpacing: 8, verticalSpacing: 7) {
            ForEach(0..<4) { row in
                GridRow {
                    ForEach(0..<3) { column in
                        let index = row * 3 + column
                        if index < keys.count {
                            let key = keys[index]
                            Button(key == "." ? AmountInput.decimalSeparator : key) {
                                merchantFocused = false
                                amountText = AmountInput.appending(key, to: amountText)
                            }
                            .buttonStyle(KeypadKeyStyle())
                        } else {
                            Button("Delete digit", systemImage: "delete.left") {
                                amountText = AmountInput.deletingLast(from: amountText)
                            }
                            .labelStyle(.iconOnly)
                            .buttonStyle(KeypadKeyStyle())
                            .simultaneousGesture(LongPressGesture().onEnded { _ in amountText = "" })
                            .accessibilityAction(named: Text("Clear amount")) { amountText = "" }
                        }
                    }
                }
            }
        }
    }

    // MARK: Saving

    private var amountValue: Decimal? {
        guard let value = Decimal(string: amountText, locale: Locale(identifier: "en_US_POSIX")), value > 0 else {
            return nil
        }
        return value
    }

    private var canSave: Bool { amountValue != nil }

    private func save() {
        guard let amount = amountValue else { return }
        let trimmedMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)

        if let expense {
            let dayChanged = !Calendar.current.isDate(expense.date, inSameDayAs: date)
            expense.amount = amount
            expense.merchant = trimmedMerchant
            expense.category = category
            expense.date = date
            if dayChanged {
                expense.sortIndex = topSortIndex(forDayOf: date, excluding: expense.id)
            }
        } else {
            let newExpense = Expense(
                amount: amount,
                merchant: trimmedMerchant,
                category: category,
                date: date,
                sortIndex: topSortIndex(forDayOf: date, excluding: nil),
                transcript: transcript
            )
            modelContext.insert(newExpense)
        }
        try? modelContext.save()
        dismiss()
    }

    /// A sort index that places an item above everything already on that day.
    private func topSortIndex(forDayOf date: Date, excluding id: UUID?) -> Double {
        let start = Calendar.current.startOfDay(for: date)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return 0 }
        let descriptor = FetchDescriptor<Expense>(
            predicate: #Predicate { $0.date >= start && $0.date < end }
        )
        let sameDay = ((try? modelContext.fetch(descriptor)) ?? []).filter { $0.id != id }
        guard let minIndex = sameDay.map(\.sortIndex).min() else { return 0 }
        return minIndex - 1
    }
}

// MARK: - Amount input rules

nonisolated enum AmountInput {
    static let maxIntegerDigits = 7

    /// The user's decimal separator ("." or ","). Typed text always uses "." internally.
    static var decimalSeparator: String { Locale.current.decimalSeparator ?? "." }

    static func localized(_ text: String) -> String {
        text.replacingOccurrences(of: ".", with: decimalSeparator)
    }

    /// Applies a keypad press to the typed amount, enforcing a single decimal point,
    /// at most two decimal places, and no leading zeros.
    static func appending(_ key: String, to text: String) -> String {
        if key == "." {
            if text.contains(".") { return text }
            return text.isEmpty ? "0." : text + "."
        }
        guard key.count == 1, key.first?.isNumber == true else { return text }

        if let dot = text.firstIndex(of: ".") {
            let decimals = text[text.index(after: dot)...]
            return decimals.count >= 2 ? text : text + key
        }
        if text == "0" { return key }
        if text.count >= maxIntegerDigits { return text }
        return text + key
    }

    static func deletingLast(from text: String) -> String {
        var text = text
        if !text.isEmpty { text.removeLast() }
        if text == "0" { text = "" }
        return text
    }

    /// Text representation of a stored amount for editing, e.g. 20 -> "20", 8.5 -> "8.50".
    static func text(for amount: Decimal) -> String {
        var rounded = Decimal()
        var value = amount
        NSDecimalRound(&rounded, &value, 2, .plain)
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = rounded == rounded.rounded() ? 0 : 2
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = false
        return formatter.string(from: rounded as NSDecimalNumber) ?? ""
    }
}

private extension Decimal {
    nonisolated func rounded() -> Decimal {
        var result = Decimal()
        var value = self
        NSDecimalRound(&result, &value, 0, .down)
        return result
    }
}

// MARK: - Date strip

/// Horizontal strip of the last 30 days, like "12 mon · 13 tue · 14 wed".
private struct DateStrip: View {
    @Binding var selection: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visibleDay: Date?

    private var days: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<30).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(days, id: \.self) { day in
                    let isSelected = Calendar.current.isDate(day, inSameDayAs: selection)
                    Button {
                        selection = keepingTime(of: selection, on: day)
                    } label: {
                        VStack(spacing: 2) {
                            Text(day, format: .dateTime.day())
                                .font(.title3.weight(.medium))
                            Text(day, format: .dateTime.weekday(.abbreviated))
                                .font(.caption)
                                .foregroundStyle(isSelected ? Theme.onAccent : Theme.muted)
                        }
                        .padding(.horizontal, 8)
                        .frame(minWidth: 48, minHeight: 48)
                        .foregroundStyle(isSelected ? Theme.onAccent : Theme.ink)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(isSelected ? Theme.accent : Theme.keyFill)
                        )
                        .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: isSelected)
                    }
                    .buttonStyle(.plain)
                    .id(day)
                    .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide).month().day()))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.trailing)
        .scrollPosition(id: $visibleDay, anchor: .trailing)
        .onAppear {
            let selectedDay = Calendar.current.startOfDay(for: selection)
            visibleDay = days.contains(selectedDay) ? selectedDay : days.last
        }
    }

    /// Moves to another day but keeps the current time so same-day ordering stays sensible.
    private func keepingTime(of time: Date, on day: Date) -> Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.hour, .minute, .second], from: time)
        return calendar.date(
            bySettingHour: parts.hour ?? 12,
            minute: parts.minute ?? 0,
            second: parts.second ?? 0,
            of: day
        ) ?? day
    }
}

#Preview("New") {
    ExpenseEntryView()
        .modelContainer(for: Expense.self, inMemory: true)
}

#Preview("From voice") {
    ExpenseEntryView(
        prefill: ParsedExpense(amount: 20, merchant: "McDonald's", category: .food, date: .now, usedIntelligence: true),
        transcript: "I just spent $20 at McDonald's"
    )
    .modelContainer(for: Expense.self, inMemory: true)
}
