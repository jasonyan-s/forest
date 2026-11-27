// Adapted from the SpeechRecorder Jason wrote for re:chat (his A2-A3 project).
import Foundation
import AVFoundation
import Speech
import Observation

/// Records the user's own voice memo and transcribes it live, on-device when supported.
@Observable
final class SpeechRecorder {
    var transcript = ""
    var isRecording = false
    var elapsed: TimeInterval = 0
    var errorMessage: String?

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?
    @ObservationIgnored private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    @ObservationIgnored private var timer: Timer?
    /// Text from segments the recogniser has finished with. After a pause, on-device recognition
    /// starts a fresh segment and its results no longer include the earlier words.
    @ObservationIgnored private var committed = ""
    @ObservationIgnored private var partial = ""

    func requestAccess() async -> Bool {
        let speechOK = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0 == .authorized) }
        }
        let micOK = await AVAudioApplication.requestRecordPermission()
        return speechOK && micOK
    }

    func start() {
        guard !isRecording else { return }
        guard let recognizer else {
            errorMessage = "Speech-to-text isn't supported for this language. You can type instead."
            return
        }
        transcript = ""
        committed = ""; partial = ""
        errorMessage = nil
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = makeRequest(recognizer)
            request = req
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            // With no usable microphone the format is empty, and installing a tap on it would crash rather than throw.
            guard format.sampleRate > 0, format.channelCount > 0 else {
                errorMessage = "No microphone is available. You can type instead."
                stop()
                return
            }
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.request?.append(buffer)
            }
            engine.prepare()
            try engine.start()

            startTask(recognizer, req)

            isRecording = true
            elapsed = 0
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.elapsed += 1
                if self.elapsed >= 180 { self.stop() }   // three minutes is plenty for a debrief
            }
        } catch {
            errorMessage = "Couldn't start recording: \(error.localizedDescription)"
            stop()
        }
    }

    private func makeRequest(_ recognizer: SFSpeechRecognizer) -> SFSpeechAudioBufferRecognitionRequest {
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.addsPunctuation = true
        #if !targetEnvironment(simulator)
        // Keep audio on the phone when the device supports it.
        if recognizer.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
        #endif
        return req
    }

    private func startTask(_ recognizer: SFSpeechRecognizer, _ req: SFSpeechAudioBufferRecognitionRequest) {
        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            guard let self else { return }
            if let result {
                let text = result.bestTranscription.formattedString
                let isFinal = result.isFinal
                DispatchQueue.main.async {
                    guard self.isRecording else { return }
                    if self.startsNewSegment(text) { self.commit(self.partial) }
                    self.partial = text
                    if isFinal {
                        // The recogniser ended this task (long pause or its time limit): keep what it heard
                        // and carry on listening with a new task on the same microphone stream.
                        self.commit(text)
                        self.partial = ""
                        let next = self.makeRequest(recognizer)
                        self.request = next
                        self.startTask(recognizer, next)
                    }
                    self.transcript = self.joined()
                }
            } else if let error {
                DispatchQueue.main.async {
                    guard self.isRecording else { return }
                    self.commit(self.partial); self.partial = ""
                    self.transcript = self.joined()
                    self.errorMessage = "Speech-to-text stopped (\(error.localizedDescription)). Keep typing, or tap the mic again."
                    self.stop()
                }
            }
        }
    }

    /// A shorter result that doesn't begin like the previous one means the recogniser started over.
    private func startsNewSegment(_ text: String) -> Bool {
        guard !partial.isEmpty, text.count < partial.count else { return false }
        let firstWords = { (s: String) in s.lowercased().split(separator: " ").prefix(2).joined(separator: " ") }
        return firstWords(text) != firstWords(partial)
    }

    private func commit(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        committed = committed.isEmpty ? t : committed + " " + t
    }

    private func joined() -> String {
        [committed, partial].filter { !$0.isEmpty }.joined(separator: " ")
    }

    func stop() {
        timer?.invalidate(); timer = nil
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.cancel()
        request = nil; task = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
