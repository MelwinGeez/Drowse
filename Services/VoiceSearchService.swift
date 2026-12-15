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

    func startRecording() async {
        guard !isRecording else { return }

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
            let session = AVAudioSession.sharedInstance()

            previousCategory = session.category
            previousMode = session.mode
            previousOptions = session.categoryOptions

            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.defaultToSpeaker, .duckOthers]
            )

            try session.setActive(true)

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

        restoreAudioSession()
    }

    private func restoreAudioSession() {
        let session = AVAudioSession.sharedInstance()

        if let category = previousCategory,
           let mode = previousMode,
           let options = previousOptions {

            try? session.setCategory(
                category,
                mode: mode,
                options: options
            )

            try? session.setActive(true)
        }

        previousCategory = nil
        previousMode = nil
        previousOptions = nil
    }

    private func showError(_ message: String) {
        errorMessage = message
        showErrorAlert = true
    }
}
