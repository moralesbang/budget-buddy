//
//  DevelopmentToolsView.swift
//  Budget Buddy
//

import SwiftData
import SwiftUI

/// Development-only controls for testing capability-dependent flows.
struct DevelopmentToolsView: View {
    @Environment(CapabilityStatus.self) private var capabilities
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage("showOnboardingPreview") private var showOnboardingPreview = false
    @State private var isPreparingSpeech = false
    @State private var dummyDataMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Simulate microphone permission", isOn: overrideMicrophoneBinding)

                    if capabilities.debugMicrophoneOverride {
                        Toggle("Microphone is granted", isOn: grantedMicrophoneBinding)
                    }

                    CapabilityStatusRow(
                        title: "Microphone",
                        actualValue: microphoneStatusText,
                        effectiveValue: effectiveMicrophoneStatusText,
                        symbol: microphoneSymbol
                    )
                } header: {
                    Text("Permissions")
                } footer: {
                    Text("Simulation changes the app's behavior without changing the system permission.")
                }

                Section {
                    Toggle("Simulate Apple Intelligence", isOn: overrideIntelligenceBinding)

                    if capabilities.debugIntelligenceOverride {
                        Toggle("Foundation Models available", isOn: intelligenceAvailableBinding)
                    }

                    CapabilityStatusRow(
                        title: "Foundation Models",
                        actualValue: capabilities.actualIntelligence.title,
                        effectiveValue: capabilities.intelligence.title,
                        symbol: capabilities.intelligence == .available ? "checkmark.circle.fill" : "info.circle"
                    )

                    CapabilityStatusRow(
                        title: "Siri & Apple Intelligence",
                        actualValue: capabilities.actualIntelligence == .available ? "Enabled" : "Not enabled",
                        effectiveValue: capabilities.intelligence == .available ? "Enabled" : "Not enabled",
                        symbol: "sparkles"
                    )

                    Button("Open Siri & Apple Intelligence Settings", systemImage: "arrow.up.right") {
                        capabilities.openSettings()
                    }
                } header: {
                    Text("On-device intelligence")
                } footer: {
                    Text("Foundation Models availability is the app's on-device Apple Intelligence check. Siri settings are opened through the system Settings app.")
                }

                Section {
                    Button("Add rich dummy data", systemImage: "chart.bar.xaxis") {
                        addDummyData()
                    }

                    Button("Clear dummy data", systemImage: "trash", role: .destructive) {
                        clearDummyData()
                    }

                    if let dummyDataMessage {
                        Text(dummyDataMessage)
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                } header: {
                    Text("Sample data")
                } footer: {
                    Text("Adds expenses and events across the last 30 days, including multiple entries on several days, so the chart and grouped list have realistic data.")
                }

                Section {
                    Toggle("Show onboarding on launch", isOn: $showOnboardingPreview)

                    Button("Preview onboarding now", systemImage: "rectangle.stack") {
                        showOnboardingPreview = true
                        dismiss()
                    }

                    Button("Reset onboarding", systemImage: "arrow.counterclockwise") {
                        showOnboardingPreview = false
                        UserDefaults.standard.set(false, forKey: "hasOnboarded")
                        dismiss()
                    }
                } header: {
                    Text("Onboarding")
                } footer: {
                    Text("Close this screen after enabling the preview to see onboarding. Finishing onboarding turns the preview back off.")
                }

                Section("Speech assets") {
                    HStack {
                        Label("On-device speech model", systemImage: speechSymbol)
                        Spacer()
                        Text(speechStatusText)
                            .foregroundStyle(Theme.muted)
                    }

                    Button(isPreparingSpeech ? "Preparing…" : "Prepare speech model") {
                        isPreparingSpeech = true
                        Task {
                            await capabilities.prepareSpeech()
                            isPreparingSpeech = false
                        }
                    }
                    .disabled(isPreparingSpeech)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Development")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                capabilities.refresh()
            }
        }
    }

    private let dummyDataMarker = "development-dummy-data"

    private func addDummyData() {
        clearDummyData()

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let entries: [(Int, Int, Decimal, String, ExpenseCategory)] = [
            (0, 8, 6.50, "morning coffee", .coffee),
            (0, 13, 18.75, "lunch spot", .food),
            (1, 9, 42.00, "groceries", .food),
            (1, 18, 14.25, "bus pass", .transport),
            (2, 12, 9.80, "coffee shop", .coffee),
            (3, 19, 36.00, "movie night", .fun),
            (4, 8, 24.60, "pharmacy", .health),
            (5, 13, 31.40, "neighborhood market", .food),
            (6, 10, 12.00, "ride share", .transport),
            (6, 20, 68.00, "dinner out", .food),
            (7, 7, 7.25, "coffee", .coffee),
            (8, 15, 55.00, "house supplies", .home),
            (9, 18, 21.00, "concert ticket", .fun),
            (10, 9, 11.50, "breakfast", .food),
            (11, 17, 86.00, "utility bill", .bills),
            (12, 12, 19.99, "online shopping", .shopping),
            (14, 8, 5.75, "espresso", .coffee),
            (15, 18, 44.00, "taxi", .transport),
            (16, 13, 27.30, "lunch", .food),
            (18, 11, 120.00, "weekend shopping", .shopping),
            (19, 19, 16.00, "streaming night", .fun),
            (21, 8, 8.25, "coffee", .coffee),
            (22, 14, 62.00, "home repair", .home),
            (24, 12, 38.50, "market run", .food),
            (26, 18, 74.00, "restaurant", .food),
            (28, 9, 13.00, "breakfast", .food),
            (29, 16, 29.00, "train ticket", .travel)
        ]

        for (index, entry) in entries.enumerated() {
            let date = calendar.date(
                byAdding: .hour,
                value: entry.1,
                to: calendar.date(byAdding: .day, value: -entry.0, to: today) ?? today
            ) ?? today
            modelContext.insert(
                Expense(
                    amount: entry.2,
                    merchant: entry.3,
                    category: entry.4,
                    date: date,
                    sortIndex: Double(index),
                    transcript: dummyDataMarker
                )
            )
        }

        do {
            try modelContext.save()
            dummyDataMessage = "Added \(entries.count) dummy expenses across the last 30 days."
        } catch {
            dummyDataMessage = "Could not save dummy data."
        }
    }

    private func clearDummyData() {
        do {
            let descriptor = FetchDescriptor<Expense>(
                predicate: #Predicate<Expense> { $0.transcript == "development-dummy-data" }
            )
            for expense in try modelContext.fetch(descriptor) {
                modelContext.delete(expense)
            }
            try modelContext.save()
            dummyDataMessage = "Dummy data cleared."
        } catch {
            dummyDataMessage = "Could not clear dummy data."
        }
    }

    private var overrideMicrophoneBinding: Binding<Bool> {
        Binding(
            get: { capabilities.debugMicrophoneOverride },
            set: { capabilities.setDebugMicrophoneOverride($0) }
        )
    }

    private var grantedMicrophoneBinding: Binding<Bool> {
        Binding(
            get: { capabilities.debugMicrophoneGranted },
            set: { capabilities.setDebugMicrophoneGranted($0) }
        )
    }

    private var overrideIntelligenceBinding: Binding<Bool> {
        Binding(
            get: { capabilities.debugIntelligenceOverride },
            set: { capabilities.setDebugIntelligenceOverride($0) }
        )
    }

    private var intelligenceAvailableBinding: Binding<Bool> {
        Binding(
            get: { capabilities.debugIntelligenceAvailable },
            set: { capabilities.setDebugIntelligenceAvailable($0) }
        )
    }

    private var microphoneStatusText: String {
        switch capabilities.actualMicrophone {
        case .granted: "Granted"
        case .denied: "Denied"
        case .undetermined: "Not requested"
        }
    }

    private var effectiveMicrophoneStatusText: String {
        switch capabilities.microphone {
        case .granted: "Granted"
        case .denied: "Denied"
        case .undetermined: "Not requested"
        }
    }

    private var microphoneSymbol: String {
        capabilities.microphone == .granted ? "checkmark.circle.fill" : "mic.slash"
    }

    private var speechSymbol: String {
        switch capabilities.speechAssets {
        case .ready: "checkmark.circle.fill"
        case .downloading: "arrow.down.circle"
        case .failed: "exclamationmark.triangle"
        case .unknown: "questionmark.circle"
        }
    }

    private var speechStatusText: String {
        switch capabilities.speechAssets {
        case .ready: "Ready"
        case .downloading(let fraction): "\(Int(fraction * 100))%"
        case .failed: "Failed"
        case .unknown: "Unknown"
        }
    }
}

private struct CapabilityStatusRow: View {
    let title: String
    let actualValue: String
    let effectiveValue: String
    let symbol: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                Text("Actual: \(actualValue)")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                Text("App sees: \(effectiveValue)")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    DevelopmentToolsView()
        .environment(CapabilityStatus())
}
