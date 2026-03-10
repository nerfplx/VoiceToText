import Foundation
import UIKit
import SwiftData

@MainActor
final class RecordingDetailViewModel: ObservableObject {
    
    @Published var isEditing: Bool = false
    @Published var editedTitle: String = ""
    @Published var editedText: String = ""
    @Published var showDeleteConfirmation: Bool = false
    @Published var isCopied: Bool = false
    
    let audioPlayer: AudioPlayerService
    
    init(audioPlayer: AudioPlayerService) {
        self.audioPlayer = audioPlayer
    }
    
    func startEditing(entry: RecordingEntry) {
        editedTitle = entry.title
        editedText = entry.transcribedText
        isEditing = true
    }
    
    func saveEdits(entry: RecordingEntry, context: ModelContext) {
        entry.title = editedTitle
        try? context.save()
        isEditing = false
    }
    
    func cancelEditing() {
        isEditing = false
    }
    
    func copyText(_ text: String) {
        UIPasteboard.general.string = text
        isCopied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.isCopied = false
        }
    }
    
    func togglePlayback(entry: RecordingEntry, speechService: SpeechRecognitionService) {
        if audioPlayer.isPlaying && audioPlayer.playingFileName == entry.audioFileName {
            audioPlayer.pause()
        } else if audioPlayer.playingFileName == entry.audioFileName {
            audioPlayer.resume()
        } else {
            if let url = speechService.audioFileURL(named: entry.audioFileName) {
                audioPlayer.play(url: url, fileName: entry.audioFileName)
            }
        }
    }
    
    func formattedDuration(_ duration: TimeInterval) -> String {
        let d = Int(duration)
        return String(format: "%02d:%02d", d / 60, d % 60)
    }
    
    func languageFlag(for locale: String) -> String {
        SupportedLanguage.all.first { $0.locale == locale }?.flagEmoji ?? "🌐"
    }
}
