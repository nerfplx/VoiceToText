import Foundation
import Speech
import AVFoundation

enum RecordingState {
    case idle
    case recording
    case paused
    case error(String)
}

@MainActor
final class SpeechRecognitionService: NSObject, ObservableObject {

    @Published var recordingState: RecordingState = .idle
    @Published var transcribedText: String = ""
    @Published var partialText: String = ""
    @Published var recordingDuration: TimeInterval = 0
    @Published var audioLevel: Float = 0
    @Published var permissionGranted: Bool = false
    @Published var wordTimings: [(word: String, start: TimeInterval, end: TimeInterval)] = []

    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var audioEngine = AVAudioEngine()
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    private var recognitionTimer: Timer?
    private var currentLanguage: String = ""
    private(set) var currentAudioFileName: String = ""

    var onFinalTranscription: (() -> Void)?

    override init() {
        super.init()
        checkPermissions()
    }

    func checkPermissions() {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.permissionGranted = (status == .authorized)
            }
        }
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                if !granted { self?.permissionGranted = false }
            }
        }
    }

    func startRecording(language: String) throws {
        guard permissionGranted else {
            recordingState = .error("no_permission")
            return
        }

        resetEngine()

        currentLanguage = language
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: language))
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            recordingState = .error("recognizer_unavailable")
            return
        }

        transcribedText = ""
        partialText = ""
        recordingDuration = 0
        currentAudioFileName = "\(UUID().uuidString).m4a"

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        let fileURL = documentsURL.appendingPathComponent(currentAudioFileName)
        let recorderSettings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        audioRecorder = try AVAudioRecorder(url: fileURL, settings: recorderSettings)
        audioRecorder?.isMeteringEnabled = true
        audioRecorder?.record()

        startRecognitionSession()
        installAudioTap()

        audioEngine.prepare()
        try audioEngine.start()

        recordingState = .recording
        startTimer()
        startRecognitionRestartTimer()
    }

    func pauseRecording() {
        guard case .recording = recordingState else { return }
        audioEngine.pause()
        audioRecorder?.pause()
        timer?.invalidate()
        recognitionTimer?.invalidate()
        recordingState = .paused
    }

    func resumeRecording() {
        guard case .paused = recordingState else { return }
        try? audioEngine.start()
        audioRecorder?.record()
        startTimer()
        startRecognitionRestartTimer()
        recordingState = .recording
    }

    func stopRecording() {
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        audioRecorder?.stop()
        audioRecorder = nil
        timer?.invalidate()
        timer = nil
        recognitionTimer?.invalidate()
        recognitionTimer = nil
        audioLevel = 0
        recordingState = .idle
        try? AVAudioSession.sharedInstance().setActive(false)
    }

    func cancelRecording() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionTimer?.invalidate()
        recognitionTimer = nil
        stopRecording()
        deleteAudioFile(named: currentAudioFileName)
        transcribedText = ""
        partialText = ""
        currentAudioFileName = ""
    }

    private func startRecognitionSession() {
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let request = recognitionRequest,
              let recognizer = speechRecognizer else { return }
        request.shouldReportPartialResults = true

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                DispatchQueue.main.async {
                    if result.isFinal {
                        let newTimings = result.bestTranscription.segments.map {
                            (word: $0.substring, start: $0.timestamp, end: $0.timestamp + $0.duration)
                        }
                        self.wordTimings.append(contentsOf: newTimings)

                        let newText = result.bestTranscription.formattedString
                        self.transcribedText += (self.transcribedText.isEmpty ? "" : " ") + newText
                        self.partialText = ""
                        self.onFinalTranscription?()
                    } else {
                        self.partialText = result.bestTranscription.formattedString
                    }
                }
            }
        }
    }

    private func installAudioTap() {
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frames = Int(buffer.frameLength)
            let rms = sqrt((0..<frames).reduce(Float(0)) { $0 + channelData[$1] * channelData[$1] } / Float(frames))
            DispatchQueue.main.async { self?.audioLevel = rms }
        }
    }

    private func startRecognitionRestartTimer() {
        recognitionTimer?.invalidate()
        recognitionTimer = Timer.scheduledTimer(withTimeInterval: 50, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, case .recording = self.recordingState else { return }
                self.restartRecognition()
            }
        }
    }

    private func restartRecognition() {
        if !partialText.isEmpty {
            transcribedText += (transcribedText.isEmpty ? "" : " ") + partialText
            partialText = ""
        }

        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil

        startRecognitionSession()
        installAudioTap()
    }

    private func resetEngine() {
        if audioEngine.isRunning {
            audioEngine.inputNode.removeTap(onBus: 0)
            audioEngine.stop()
        }
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        audioRecorder?.stop()
        audioRecorder = nil
        recognitionTimer?.invalidate()
        recognitionTimer = nil
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.recordingDuration += 1
            }
        }
    }

    var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func deleteAudioFile(named fileName: String) {
        guard !fileName.isEmpty else { return }
        try? FileManager.default.removeItem(at: documentsURL.appendingPathComponent(fileName))
    }

    func audioFileURL(named fileName: String) -> URL? {
        guard !fileName.isEmpty else { return nil }
        let url = documentsURL.appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}
