//
//  CapabilityStatus.swift
//  Budget Buddy
//

import AVFAudio
import FoundationModels
import Observation
import UIKit

/// Tracks the permissions and on-device features Budget Buddy relies on.
@Observable
final class CapabilityStatus {
    enum Microphone: Equatable {
        case undetermined, granted, denied
    }

    enum Intelligence: Equatable {
        case available
        case notEnabled
        case downloading
        case unsupportedDevice
        case unknown

        var title: String {
            switch self {
            case .available: "Apple Intelligence is ready"
            case .notEnabled: "Apple Intelligence is turned off"
            case .downloading: "Apple Intelligence is downloading"
            case .unsupportedDevice: "Not supported on this iPhone"
            case .unknown: "Apple Intelligence is unavailable"
            }
        }

        var detail: String {
            switch self {
            case .available:
                "Your words are turned into expenses privately, on your iPhone."
            case .notEnabled:
                "Turn it on in Settings › Apple Intelligence & Siri for smarter parsing. Until then, we'll use basic parsing."
            case .downloading:
                "The model is still downloading. You can keep going; basic parsing works in the meantime."
            case .unsupportedDevice:
                "No problem. We'll use basic parsing, and you can always confirm on the keypad."
            case .unknown:
                "We'll use basic parsing, and you can always confirm on the keypad."
            }
        }
    }

    enum SpeechAssets: Equatable {
        case unknown, downloading(Double), ready, failed(String)
    }

    private(set) var microphone: Microphone = .undetermined
    private(set) var actualMicrophone: Microphone = .undetermined
    private(set) var intelligence: Intelligence = .unknown
    private(set) var actualIntelligence: Intelligence = .unknown
    private(set) var speechAssets: SpeechAssets = .unknown

    var debugMicrophoneOverride = UserDefaults.standard.bool(forKey: "debugMicrophoneOverride")
    var debugMicrophoneGranted = UserDefaults.standard.bool(forKey: "debugMicrophoneGranted")
    var debugIntelligenceOverride = UserDefaults.standard.bool(forKey: "debugIntelligenceOverride")
    var debugIntelligenceAvailable = UserDefaults.standard.bool(forKey: "debugIntelligenceAvailable")

    init() {
        refresh()
    }

    func refresh() {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: actualMicrophone = .granted
        case .denied: actualMicrophone = .denied
        default: actualMicrophone = .undetermined
        }
        microphone = debugMicrophoneOverride
            ? (debugMicrophoneGranted ? .granted : .denied)
            : actualMicrophone

        switch SystemLanguageModel.default.availability {
        case .available:
            actualIntelligence = .available
        case .unavailable(.appleIntelligenceNotEnabled):
            actualIntelligence = .notEnabled
        case .unavailable(.modelNotReady):
            actualIntelligence = .downloading
        case .unavailable(.deviceNotEligible):
            actualIntelligence = .unsupportedDevice
        default:
            actualIntelligence = .unknown
        }
        intelligence = debugIntelligenceOverride
            ? (debugIntelligenceAvailable ? .available : .notEnabled)
            : actualIntelligence
    }

    func setDebugMicrophoneOverride(_ enabled: Bool) {
        debugMicrophoneOverride = enabled
        UserDefaults.standard.set(enabled, forKey: "debugMicrophoneOverride")
        refresh()
    }

    func setDebugMicrophoneGranted(_ granted: Bool) {
        debugMicrophoneGranted = granted
        UserDefaults.standard.set(granted, forKey: "debugMicrophoneGranted")
        refresh()
    }

    func setDebugIntelligenceOverride(_ enabled: Bool) {
        debugIntelligenceOverride = enabled
        UserDefaults.standard.set(enabled, forKey: "debugIntelligenceOverride")
        refresh()
    }

    func setDebugIntelligenceAvailable(_ available: Bool) {
        debugIntelligenceAvailable = available
        UserDefaults.standard.set(available, forKey: "debugIntelligenceAvailable")
        refresh()
    }

    /// Shows the system microphone prompt (only the first time) and returns whether access was granted.
    @discardableResult
    func requestMicrophone() async -> Bool {
        let granted = await AVAudioApplication.requestRecordPermission()
        microphone = granted ? .granted : .denied
        return granted
    }

    /// Downloads the on-device speech model for the user's language.
    func prepareSpeech() async {
        if speechAssets == .ready { return }
        speechAssets = .downloading(0)
        do {
            try await VoiceRecorder.installAssetsIfNeeded { [weak self] fraction in
                self?.speechAssets = .downloading(fraction)
            }
            speechAssets = .ready
        } catch {
            speechAssets = .failed(error.localizedDescription)
        }
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
