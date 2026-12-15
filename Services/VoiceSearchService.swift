//  VoiceSearchService.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-15.

import Foundation
import Combine
import AVFoundation
import Speech

@MainActor
final class VoiceSearchService: ObservableObject {
    @Published private(set) var isRecording = false
    @Published var transcribedText = ""
    @Published var errorMessage: String?
    @Published var showErrorAlert = false

    private let audioEngine = AVAudioEngine()

    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    private var previousCategory: AVAudioSession.Category?
    private var previousMode: AVAudioSession.Mode?
    private var previousOptions: AVAudioSession.CategoryOptions?

    // Keeps audio-session restoration from racing with a new recording.
    private var audioSessionRestoreTask: Task<Void, Never>?

    func startRecording() async {
        guard !isRecording else { return }

        // Wait for any previous recording's audio session restoration.
        if let restoreTask = audioSessionRestoreTask {
            await restoreTask.value
            audioSessionRestoreTask = nil
        }

        // Request speech-recognition permission.
        let speechStatus = await withCheckedContinuation {
            (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in

            SFSpeechRecognizer.requestAuthorization {
                continuation.resume(returning: $0)
            }
        }

        guard speechStatus == .authorized else {
            showError("Drowse needs speech-recognition permission to transcribe voice searches.")
            return
        }

        // Request microphone permission.
        let microphoneAllowed = await withCheckedContinuation {
            (continuation: CheckedContinuation<Bool, Never>) in

            AVAudioApplication.requestRecordPermission {
                continuation.resume(returning: $0)
            }
        }

        guard microphoneAllowed else {
            showError("Drowse needs microphone permission to listen to your search.")
            return
        }

        guard let recognizer = SFSpeechRecognizer(locale: Locale.current),
              recognizer.isAvailable else {
            showError("Speech recognition is currently unavailable.")
            return
        }

        do {
            // Remember the audio configuration so it can be restored later.
            let session = AVAudioSession.sharedInstance()

            previousCategory = session.category
            previousMode = session.mode
            previousOptions = session.categoryOptions

            // Perform audio-session changes away from the main thread.
            try await deactivateAudioSession()

            try await configureAudioSession(
                category: .playAndRecord,
                mode: .measurement,
                options: [.defaultToSpeaker, .duckOthers]
            )

            try await activateAudioSession()

            transcribedText = ""

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            recognitionRequest = request

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)

            inputNode.installTap(
                onBus: 0,
                bufferSize: 1024,
                format: format
            ) { buffer, _ in
                request.append(buffer)
            }

            recognitionTask = recognizer.recognitionTask(
                with: request
            ) { [weak self] result, error in

                if let result {
                    let transcript = result.bestTranscription.formattedString

                    Task { @MainActor [weak self] in
                        self?.transcribedText = transcript
                    }
                }

                if let error {
                    let message = error.localizedDescription

                    Task { @MainActor [weak self] in
                        guard let self, self.isRecording else { return }

                        self.stopRecording()
                        self.showError(message)
                    }
                }
            }

            audioEngine.prepare()
            try audioEngine.start()

            isRecording = true

        } catch {
            stopRecording()
            showError(error.localizedDescription)
        }
    }

    func stopRecording() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }

        audioEngine.inputNode.removeTap(onBus: 0)

        recognitionRequest?.endAudio()
        recognitionTask?.finish()

        recognitionRequest = nil
        recognitionTask = nil

        isRecording = false

        // Restore the previous audio configuration asynchronously.
        audioSessionRestoreTask = Task { [weak self] in
            await self?.restoreAudioSession()
        }
    }

    private func restoreAudioSession() async {
        do {
            try await deactivateAudioSession()

            try await configureAudioSession(
                category: category,
                mode: mode,
                options: options
            )

            try await activateAudioSession()

        } catch {
            print("[Drowse Voice Search] Audio session restoration failed: \(error)")
        }
        
        let session = AVAudioSession.sharedInstance()

        guard let category = previousCategory,
              let mode = previousMode,
              let options = previousOptions else {
            return
        }

        // Clear the saved configuration before awaiting.
        previousCategory = nil
        previousMode = nil
        previousOptions = nil

        do {
            // Deactivate before restoring the previous category.
            try session.setActive(false)

            try session.setCategory(
                category,
                mode: mode,
                options: options
            )

            // Reactivate asynchronously after restoring the configuration.
            try session.setActive(true)

        } catch {
            // Restoration is best-effort; don't interrupt the UI with an alert.
            print("[Drowse Voice Search] Audio session restoration failed: \(error)")
        }
    }
    
    // MARK: - Background audio-session operations

    private func deactivateAudioSession() async throws {
        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try AVAudioSession.sharedInstance().setActive(false)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func activateAudioSession() async throws {
        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try AVAudioSession.sharedInstance().setActive(true)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func configureAudioSession(
        category: AVAudioSession.Category,
        mode: AVAudioSession.Mode,
        options: AVAudioSession.CategoryOptions
    ) async throws {
        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try AVAudioSession.sharedInstance().setCategory(
                        category,
                        mode: mode,
                        options: options
                    )
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func showError(_ message: String) {
        errorMessage = message
        showErrorAlert = true
    }
}
