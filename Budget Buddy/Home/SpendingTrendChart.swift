//
//  SpendingTrendChart.swift
//  Budget Buddy
//

import Charts
import SwiftUI

/// The time window shown by the spending chart.
nonisolated enum SpendingRange: String, CaseIterable, Hashable {
    case week
    case month

    var title: String {
        self == .week ? "7 days" : "Month"
    }

    func totals(from totals: [DailyTotal]) -> [DailyTotal] {
        switch self {
        case .week:
            Array(totals.suffix(7))
        case .month:
            totals
        }
    }
}

/// Daily spending bars for the selected range. Drag across the chart to inspect a day.
struct SpendingTrendChart: View {
    let totals: [DailyTotal]
    @Binding var selectedDay: Date?

    private var selectedPoint: DailyTotal? {
        totals.first(where: isSelected)
    }

    var body: some View {
        Chart {
            ForEach(totals) { point in
                BarMark(
                    x: .value("Day", point.day, unit: .day),
                    y: .value("Spent", point.total.doubleValue)
                )
                .foregroundStyle(selectedDay == nil || isSelected(point) ? Theme.chartAccent : Theme.chartBar)
                .cornerRadius(4)
                .accessibilityLabel(point.day.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .accessibilityValue(Currency.format(point.total))

                if isSelected(point) {
                    RuleMark(x: .value("Day", point.day, unit: .day))
                        .foregroundStyle(Theme.summaryMuted.opacity(0.55))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: totals.count > 10 ? 7 : 2)) { _ in
                AxisValueLabel(format: .dateTime.day(), anchor: .top)
                    .foregroundStyle(Theme.summaryMuted)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    .foregroundStyle(Theme.summaryMuted.opacity(0.27))
                if let amount = value.as(Double.self) {
                    AxisValueLabel {
                        Text(amount, format: .number.notation(.compactName))
                            .foregroundStyle(Theme.summaryMuted)
                    }
                }
            }
        }
        .chartYScale(domain: 0...max(1, (totals.map { $0.total.doubleValue }.max() ?? 0) * 1.12))
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let plotFrame = proxy.plotFrame {
                    let plot = geometry[plotFrame]
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .gesture(SpatialTapGesture().onEnded { value in
                            selectDay(at: value.location.x, proxy: proxy, plot: plot)
                        })
                        .simultaneousGesture(DragGesture().onChanged { value in
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            selectDay(at: value.location.x, proxy: proxy, plot: plot)
                        })
                        .frame(width: plot.width, height: plot.height)
                        .position(x: plot.midX, y: plot.midY)
                        .accessibilityHidden(true)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selectedDay)
        .accessibilityLabel("Daily spending bar chart")
        .accessibilityValue(accessibilityValue)
        .accessibilityAdjustableAction { direction in
            let current = totals.firstIndex(where: isSelected)
            let next: Int
            switch direction {
            case .increment: next = (current ?? -1) + 1
            case .decrement: next = (current ?? totals.count) - 1
            @unknown default: return
            }
            if totals.indices.contains(next) { selectedDay = totals[next].day }
        }
    }

    private var accessibilityValue: String {
        guard let selectedPoint else { return "Daily amounts for the selected period" }
        let date = selectedPoint.day.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return "\(date), \(Currency.format(selectedPoint.total))"
    }

    private func selectDay(at x: CGFloat, proxy: ChartProxy, plot: CGRect) {
        guard let day = proxy.value(atX: min(max(0, x), max(0, plot.width - 1)), as: Date.self) else {
            return
        }
        selectedDay = totals.first { Calendar.current.isDate($0.day, inSameDayAs: day) }?.day
    }

    private func isSelected(_ point: DailyTotal) -> Bool {
        guard let selectedDay else { return false }
        return Calendar.current.isDate(point.day, inSameDayAs: selectedDay)
    }

}

extension Decimal {
    var doubleValue: Double { NSDecimalNumber(decimal: self).doubleValue }
}

#Preview {
    @Previewable @State var selected: Date?
    let calendar = Calendar.current
    let start = SpendingMath.monthInterval(containing: .now).start
    let totals = (0..<20).compactMap { offset -> DailyTotal? in
        guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
        return DailyTotal(day: day, total: Decimal(Int.random(in: 0...120)))
    }
    SpendingTrendChart(totals: totals, selectedDay: $selected)
        .frame(height: 160)
        .padding()
}
