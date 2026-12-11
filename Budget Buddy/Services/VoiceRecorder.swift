//
//  VoiceRecorder.swift
//  Budget Buddy
//

import AVFoundation
import Foundation
import Observation
import Speech

/// Captures microphone audio and transcribes it live and fully on-device with `SpeechAnalyzer`.
@Observable
final class VoiceRecorder {
    enum State: Equatable {
        case idle
        case preparing
        case listening
        case finishing
        case failed(String)
    }

    enum RecorderError: LocalizedError {
        case unsupportedLanguage
        case noMicrophone

        var errorDescription: String? {
            switch self {
            case .unsupportedLanguage: "Speech recognition isn't available for your language yet."
            case .noMicrophone: "No microphone was found."
            }
        }
    }

    private(set) var state: State = .idle
    /// Finalized text followed by the in-progress (volatile) guess.
    var transcript: String { finalizedText + volatileText }

    private var finalizedText = ""
    private var volatileText = ""
    private var analyzer: SpeechAnalyzer?
    private var captureSession: AVCaptureSession?
    private var resultsTask: Task<Void, Never>?

    // MARK: - Assets

    /// Downloads the on-device speech model for the user's language if needed.
    /// Safe to call repeatedly; returns immediately when assets are installed.
    static func installAssetsIfNeeded(progress: ((Double) -> Void)? = nil) async throws {
        let module = try await makeModule()
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            let observation = request.progress.observe(\.fractionCompleted) { value, _ in
                let fraction = value.fractionCompleted
                Task { @MainActor in progress?(fraction) }
            }
            defer { observation.invalidate() }
            try await request.downloadAndInstall()
        }
        progress?(1)
    }

    /// Prefers the general-purpose `SpeechTranscriber`; falls back to `DictationTranscriber`
    /// on devices that don't support it.
    private static func makeModule() async throws -> any LocaleDependentSpeechModule {
        if let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) {
            return SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
        }
        if let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale.current) {
            return DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
        }
        throw RecorderError.unsupportedLanguage
    }

    // MARK: - Recording

    func start() async {
        guard state == .idle || isFailed else { return }
        finalizedText = ""
        volatileText = ""
        state = .preparing

        do {
            try await Self.installAssetsIfNeeded()
            let module = try await Self.makeModule()

            guard let device = AVCaptureDevice.default(.microphone, for: .audio, position: .unspecified) else {
                throw RecorderError.noMicrophone
            }
            let provider = try await CaptureInputSequenceProvider.providerWithSession(
                from: device,
                compatibleWith: [module]
            )
            let analyzer = SpeechAnalyzer(modules: [module])
            self.analyzer = analyzer
            self.captureSession = provider.captureSession

            resultsTask = Task { [weak self] in
                await self?.consumeResults(of: module)
            }

            try await analyzer.start(inputSequence: provider.analyzerInputs)

            // startRunning() blocks, so keep it off the main thread.
            let session = provider.captureSession
            await Task.detached { session.startRunning() }.value
            state = .listening
        } catch let error as RecorderError {
            await tearDown()
            state = .failed(error.localizedDescription)
        } catch {
            // System errors here are developer-facing (e.g. missing audio format or model),
            // so show a friendly message instead.
            await tearDown()
            state = .failed("Voice input isn't available on this device right now. You can use the keypad instead.")
        }
    }

    /// Stops listening, waits for final results, and returns the full transcript.
    @discardableResult
    func stop() async -> String {
        guard state == .listening || state == .preparing else { return transcript }
        state = .finishing

        if let session = captureSession {
            await Task.detached { session.stopRunning() }.value
        }
        if let analyzer {
            try? await analyzer.finalize(through: nil)
            await analyzer.cancelAndFinishNow()
        }
        await resultsTask?.value

        // Promote any remaining volatile text so nothing the user said is lost.
        finalizedText += volatileText
        volatileText = ""
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        await tearDown()
        state = .idle
        return text
    }

    func cancel() async {
        if let session = captureSession {
            await Task.detached { session.stopRunning() }.value
        }
        await analyzer?.cancelAndFinishNow()
        await tearDown()
        finalizedText = ""
        volatileText = ""
        state = .idle
    }

    private var isFailed: Bool {
        if case .failed = state { return true }
        return false
    }

    private func tearDown() async {
        resultsTask?.cancel()
        resultsTask = nil
        analyzer = nil
        captureSession = nil
    }

    private func consumeResults(of module: any LocaleDependentSpeechModule) async {
        do {
            if let transcriber = module as? SpeechTranscriber {
                for try await result in transcriber.results {
                    apply(text: String(result.text.characters), isFinal: result.isFinal)
                }
            } else if let transcriber = module as? DictationTranscriber {
                for try await result in transcriber.results {
                    apply(text: String(result.text.characters), isFinal: result.isFinal)
                }
            }
        } catch {
            // The stream ends with an error when analysis is cancelled; nothing to surface.
        }
    }

    private func apply(text: String, isFinal: Bool) {
        if isFinal {
            finalizedText += text
            volatileText = ""
        } else {
            volatileText = text
        }
    }
}
