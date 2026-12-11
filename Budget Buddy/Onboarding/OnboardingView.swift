//
//  OnboardingView.swift
//  Budget Buddy
//

import SwiftUI

/// Three-step introduction that also requests the microphone and checks Apple Intelligence.
struct OnboardingView: View {
    var onFinish: () -> Void

    @Environment(CapabilityStatus.self) private var capabilities
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var step = 0
    @State private var isRequesting = false

    private let stepCount = 3

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $step) {
                welcomeStep.tag(0)
                voiceStep.tag(1)
                intelligenceStep.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: step)

            footer
        }
        .background(Theme.paper)
        .onChange(of: scenePhase) { _, phase in
            // Pick up changes made in Settings.
            if phase == .active { capabilities.refresh() }
        }
    }

    // MARK: Steps

    private var welcomeStep: some View {
        StepLayout(
            title: "Budget Buddy",
            subtitle: "Log everyday expenses and see where your money goes."
        ) {
            OnboardingIllustration(
                symbol: "chart.bar.xaxis",
                title: "Spending at a glance",
                detail: "Review daily spending and look back at previous months."
            )
        }
    }

    private var voiceStep: some View {
        StepLayout(
            title: "Log it by voice",
            subtitle: "Say what you spent, then review the details before saving."
        ) {
            OnboardingIllustration(
                symbol: "waveform",
                title: "“I just spent $20 at McDonald’s.”",
                detail: "Food · Today"
            )
            StatusRow(
                symbol: microphoneSymbol,
                title: microphoneTitle,
                detail: microphoneDetail
            )
        }
    }

    private var intelligenceStep: some View {
        StepLayout(
            title: "Private by design",
            subtitle: "Your voice entries are processed and your expenses are stored on this device."
        ) {
            OnboardingIllustration(
                symbol: "lock.shield",
                title: "On-device processing",
                detail: "Apple Intelligence can help fill in your expense details."
            )
            StatusRow(
                symbol: capabilities.intelligence == .available ? "checkmark.circle.fill" : "info.circle",
                title: capabilities.intelligence.title,
                detail: capabilities.intelligence.detail
            )
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                ForEach(0..<stepCount, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? Theme.accent : Theme.hairline)
                        .frame(width: index == step ? 22 : 7, height: 7)
                }
            }
            .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: step)
            .accessibilityElement()
            .accessibilityLabel("Step \(step + 1) of \(stepCount)")

            Button(action: primaryAction) {
                if isRequesting {
                    ProgressView()
                        .tint(Theme.onAccent)
                        .accessibilityLabel("Requesting microphone access")
                } else {
                    Text(primaryTitle)
                }
            }
            .buttonStyle(.primary)
            .disabled(isRequesting)

            if let secondaryTitle {
                Button(secondaryTitle, action: secondaryAction)
                    .buttonStyle(.secondary)
            }
        }
        .frame(maxWidth: Theme.contentWidth)
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
    }

    private var primaryTitle: String {
        switch step {
        case 0: "Continue"
        case 1:
            switch capabilities.microphone {
            case .undetermined: "Allow microphone"
            case .granted, .denied: "Continue"
            }
        default: "Get started"
        }
    }

    private var secondaryTitle: String? {
        switch step {
        case 1 where capabilities.microphone == .undetermined: "Not now"
        case 1 where capabilities.microphone == .denied: "Open Settings"
        case 2 where capabilities.intelligence == .notEnabled: "Open Settings"
        default: nil
        }
    }

    private func primaryAction() {
        switch step {
        case 1 where capabilities.microphone == .undetermined:
            Task {
                isRequesting = true
                let granted = await capabilities.requestMicrophone()
                isRequesting = false
                if granted {
                    // Download the speech model in the background while the user continues.
                    Task { await capabilities.prepareSpeech() }
                }
            }
        case 0, 1:
            step += 1
        default:
            onFinish()
        }
    }

    private func secondaryAction() {
        if step == 1 && capabilities.microphone == .undetermined {
            step += 1
        } else {
            capabilities.openSettings()
        }
    }

    // MARK: Microphone copy

    private var microphoneSymbol: String {
        switch capabilities.microphone {
        case .granted:
            if case .downloading = capabilities.speechAssets { "arrow.down.circle" } else { "checkmark.circle.fill" }
        case .denied: "mic.slash"
        case .undetermined: "mic"
        }
    }

    private var microphoneTitle: String {
        switch capabilities.microphone {
        case .granted:
            switch capabilities.speechAssets {
            case .downloading(let fraction): "Preparing speech… \(Int(fraction * 100))%"
            case .failed: "Microphone ready"
            default: "Microphone ready"
            }
        case .denied: "Microphone is off"
        case .undetermined: "Microphone access"
        }
    }

    private var microphoneDetail: String {
        switch capabilities.microphone {
        case .granted: "Speech is transcribed on-device."
        case .denied: "You can still add expenses with the keypad, or turn it on in Settings."
        case .undetermined: "Only used while you're recording. Audio never leaves your iPhone."
        }
    }
}

// MARK: - Building blocks

private struct StepLayout<Illustration: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let illustration: Illustration

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.8)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(Theme.muted)
                illustration
            }
            .frame(maxWidth: Theme.contentWidth, alignment: .leading)
            .padding(.horizontal, Theme.horizontalPadding)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
    }

}

private struct StatusRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .budgetCard()
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingView(onFinish: {})
        .environment(CapabilityStatus())
}
