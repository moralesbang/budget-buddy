//
//  VoiceCaptureView.swift
//  Budget Buddy
//

import SwiftData
import SwiftUI

/// Listens, shows the live transcript, parses it, then hands off to the keypad screen for confirmation.
struct VoiceCaptureView: View {
    private enum Phase: Equatable {
        case listening
        case thinking
        case confirm(ParsedExpense?, transcript: String)
        case keypadOnly
    }

    @Environment(CapabilityStatus.self) private var capabilities
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @State private var recorder = VoiceRecorder()
    @State private var phase: Phase = .listening

    private let parser: any ExpenseParsing = SmartExpenseParser()

    var body: some View {
        Group {
            switch phase {
            case .listening, .thinking:
                listeningView
            case .confirm(let parsed, let transcript):
                ExpenseEntryView(prefill: parsed, transcript: transcript)
                    .transition(.opacity)
            case .keypadOnly:
                ExpenseEntryView()
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: phase)
        .task { await begin() }
        .onDisappear {
            Task { await recorder.cancel() }
        }
    }

    // MARK: Listening UI

    private var listeningView: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Label {
                        Text(headline)
                            .contentTransition(reduceMotion ? .identity : .opacity)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: headline)
                    } icon: {
                        Image(systemName: statusSymbol)
                            .symbolEffect(
                                .pulse,
                                options: .repeat(.continuous),
                                isActive: recorder.state == .listening && !reduceMotion
                            )
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .accessibilityAddTraits(.isHeader)

                    Text(recorder.transcript.isEmpty ? "“I just spent $20 at McDonald’s”" : recorder.transcript)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(recorder.transcript.isEmpty ? Theme.muted : Theme.ink)
                        .textSelection(.enabled)

                    if case .failed(let message) = recorder.state {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(message)
                                .font(.subheadline)
                                .foregroundStyle(Theme.muted)
                            if capabilities.microphone == .denied {
                                Button("Open Settings") { capabilities.openSettings() }
                                    .buttonStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .budgetCard()
                .frame(maxWidth: Theme.contentWidth)
                .padding(Theme.horizontalPadding)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper)
            .navigationTitle("Voice entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") {
                        Task { await recorder.cancel() }
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { voiceActions }
            .onChange(of: headline) { _, status in
                AccessibilityNotification.Announcement(status).post()
            }
        }
    }

    private var voiceActions: some View {
        VStack(spacing: 10) {
            Button {
                Task { await finish() }
            } label: {
                if isBusy {
                    ProgressView()
                        .tint(Theme.onAccent)
                        .accessibilityLabel(headline)
                } else {
                    Label(
                        recorder.state == .listening ? "Finish recording" : "Start recording",
                        systemImage: recorder.state == .listening ? "stop.fill" : "mic.fill"
                    )
                }
            }
            .buttonStyle(.primary)
            .disabled(isBusy)

            Button("Use keypad instead", systemImage: "keyboard") {
                Task { await recorder.cancel() }
                phase = .keypadOnly
            }
            .buttonStyle(.secondary)
        }
        .frame(maxWidth: Theme.contentWidth)
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(Theme.paper.ignoresSafeArea(edges: .bottom))
    }

    private var isBusy: Bool {
        phase == .thinking || recorder.state == .preparing || recorder.state == .finishing
    }

    private var headline: String {
        if phase == .thinking { return "Preparing your expense…" }
        switch recorder.state {
        case .preparing: return "Getting the microphone ready…"
        case .listening: return "Listening"
        case .finishing: return "Finishing recording…"
        case .failed: return "Recording unavailable"
        case .idle: return "Ready to record"
        }
    }

    private var statusSymbol: String {
        if case .failed = recorder.state { return "exclamationmark.circle" }
        return "waveform"
    }

    // MARK: Flow

    private func begin() async {
        capabilities.refresh()
        if capabilities.microphone == .undetermined {
            await capabilities.requestMicrophone()
        }
        guard capabilities.microphone == .granted else {
            // Without the microphone, go straight to the keypad.
            phase = .keypadOnly
            return
        }
        await recorder.start()
    }

    private func finish() async {
        switch recorder.state {
        case .idle, .failed:
            await recorder.start()
            return
        default:
            break
        }

        let transcript = await recorder.stop()
        guard !transcript.isEmpty else { return }

        phase = .thinking
        let parsed = try? await parser.parse(transcript, now: .now)
        phase = .confirm(parsed, transcript: transcript)
    }
}

#Preview {
    VoiceCaptureView()
        .environment(CapabilityStatus())
        .modelContainer(for: Expense.self, inMemory: true)
}
