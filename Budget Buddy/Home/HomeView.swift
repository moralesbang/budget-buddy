//
//  HomeView.swift
//  Budget Buddy
//

import SwiftData
import SwiftUI

struct HomeView: View {
    private enum Sheet: Identifiable {
        case voice
        case keypad
        case development
        case edit(Expense)

        var id: String {
            switch self {
            case .voice: "voice"
            case .keypad: "keypad"
            case .development: "development"
            case .edit(let expense): "edit-\(expense.id)"
            }
        }
    }

    @Environment(CapabilityStatus.self) private var capabilities
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var month = SpendingMath.monthInterval(containing: .now).start
    @State private var sheet: Sheet?
    @State private var showMicrophoneOff = false

    var body: some View {
        MonthOverview(month: month, openExpense: { sheet = .edit($0) }) {
            dashboardHeader
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .sheet(item: $sheet) { sheet in
            Group {
                switch sheet {
                case .voice: VoiceCaptureView()
                case .keypad: ExpenseEntryView()
                case .development: DevelopmentToolsView()
                case .edit(let expense): ExpenseEntryView(expense: expense)
                }
            }
            .presentationDragIndicator(.visible)
        }
        .alert("Microphone is off", isPresented: $showMicrophoneOff) {
            Button("Open Settings") { capabilities.openSettings() }
            Button("Use keypad") { sheet = .keypad }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Turn on microphone access in Settings to log expenses by voice.")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { capabilities.refresh() }
        }
    }

    private var dashboardHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Budget Buddy", systemImage: "waveform")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .labelStyle(.titleAndIcon)
                Spacer()
                Menu {
                    Button("Development tools", systemImage: "wrench.and.screwdriver") {
                        sheet = .development
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .background(Theme.surface, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.hairline))
                }
                .accessibilityLabel("More options")
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) {
                    dashboardTitle.fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 12)
                    monthMenu.fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: 8) {
                    dashboardTitle
                    monthMenu
                }
            }
        }
    }

    private var dashboardTitle: some View {
        Text("Spending")
            .font(.largeTitle.weight(.bold))
            .tracking(-0.8)
            .accessibilityAddTraits(.isHeader)
    }

    private var monthMenu: some View {
        Menu {
            Picker("Month", selection: $month) {
                ForEach(recentMonths, id: \.self) { start in
                    Text(monthLabel(for: start)).tag(start)
                }
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "calendar")
                    .accessibilityHidden(true)
                Text(monthLabel(for: month))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.hairline))
        }
        .accessibilityLabel("Month")
        .accessibilityValue(monthLabel(for: month))
    }

    private var recentMonths: [Date] {
        let calendar = Calendar.current
        let current = SpendingMath.monthInterval(containing: .now).start
        return (0..<12).compactMap { calendar.date(byAdding: .month, value: -$0, to: current) }
    }

    private func monthLabel(for start: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDate(start, equalTo: .now, toGranularity: .year) {
            return start.formatted(.dateTime.month(.wide))
        }
        return start.formatted(.dateTime.month(.abbreviated).year())
    }

    private var bottomBar: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))

        return layout {
            Button {
                if capabilities.microphone == .denied {
                    showMicrophoneOff = true
                } else {
                    sheet = .voice
                }
            } label: {
                Label("Log by voice", systemImage: capabilities.microphone == .denied ? "mic.slash" : "mic.fill")
            }
            .buttonStyle(.primary)
            .accessibilityHint(capabilities.microphone == .denied ? "Microphone access is off" : "")

            Button {
                sheet = .keypad
            } label: {
                Label("Manual entry", systemImage: "keyboard")
            }
            .buttonStyle(.secondary)
        }
        .frame(maxWidth: Theme.contentWidth)
        .padding(.horizontal, Theme.horizontalPadding)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background {
            Theme.paper.ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.hairline).frame(height: 1)
        }
    }

}

#Preview {
    let container = try! ModelContainer(
        for: Expense.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    for expense in Expense.samples() {
        container.mainContext.insert(expense)
    }
    return HomeView()
        .environment(CapabilityStatus())
        .modelContainer(container)
}
