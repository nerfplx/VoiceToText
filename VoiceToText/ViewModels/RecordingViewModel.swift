import Foundation
import SwiftData

@MainActor
final class RecordingViewModel: ObservableObject {

    @Published var selectedLanguage: SupportedLanguage = SupportedLanguage.all.first!
    @Published var isShowingLanguagePicker: Bool = false
    @Published var errorMessage: String? = nil
    @Published var isSaving: Bool = false

    let speechService: SpeechRecognitionService
    private var modelContext: ModelContext?

    init(speechService: SpeechRecognitionService) {
        self.speechService = speechService

        speechService.onFinalTranscription = { [weak self] in
            self?.persistEntry()
        }
    }

    func setContext(_ context: ModelContext) {
        self.modelContext = context
    }

    func startRecording() {
        errorMessage = nil
        speechService.recordingDuration = 0
        do {
            try speechService.startRecording(language: selectedLanguage.locale)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopAndSave() {
        guard isRecording || isPaused else { return }
        isSaving = true
        speechService.stopRecording()

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self, self.isSaving else { return }
            if self.speechService.transcribedText.isEmpty {
                self.speechService.transcribedText = self.speechService.partialText
                self.speechService.partialText = ""
            }
            self.persistEntry()
        }
    }

    func cancelRecording() {
        isSaving = false
        speechService.cancelRecording()
        speechService.recordingDuration = 0
    }

    private func persistEntry() {
        guard isSaving else { return }
        isSaving = false
        guard let context = modelContext else { return }

        let text = speechService.transcribedText.trimmingCharacters(in: .whitespaces)
        let audioFile = speechService.currentAudioFileName

        let timingsArray = speechService.wordTimings.map {
            ["w": $0.word, "s": $0.start, "e": $0.end] as [String: Any]
        }
        let wordTimingsJSON = (try? JSONSerialization.data(withJSONObject: timingsArray))
            .flatMap { String(data: $0, encoding: .utf8) } ?? ""

        let entry = RecordingEntry(
            title: makeTitle(from: text),
            transcribedText: text,
            language: selectedLanguage.locale,
            duration: speechService.recordingDuration,
            createdAt: Date(),
            audioFileName: audioFile,
            wordTimingsJSON: wordTimingsJSON
        )
        context.insert(entry)
        try? context.save()

        speechService.transcribedText = ""
        speechService.partialText = ""
        speechService.wordTimings = []
        speechService.recordingDuration = 0
    }

    private func makeTitle(from text: String) -> String {
        guard !text.isEmpty else { return defaultTitle() }
        let end = text.index(text.startIndex, offsetBy: min(15, text.count))
        return String(text[..<end])
    }

    private func defaultTitle() -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: Date())
    }

    var isRecording: Bool {
        if case .recording = speechService.recordingState { return true }
        return false
    }

    var isPaused: Bool {
        if case .paused = speechService.recordingState { return true }
        return false
    }

    var formattedDuration: String {
        let d = Int(speechService.recordingDuration)
        return String(format: "%02d:%02d", d / 60, d % 60)
    }

    var fullTranscribedText: String {
        let base = speechService.transcribedText
        let partial = speechService.partialText
        if base.isEmpty { return partial }
        if partial.isEmpty { return base }
        return base + " " + partial
    }
}
