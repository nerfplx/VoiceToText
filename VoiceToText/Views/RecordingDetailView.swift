import SwiftUI
import SwiftData

struct RecordingDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let entry: RecordingEntry
    private let speechService: SpeechRecognitionService
    @StateObject private var viewModel: RecordingDetailViewModel
    @ObservedObject private var audioPlayer: AudioPlayerService
    
    init(entry: RecordingEntry, speechService: SpeechRecognitionService, audioPlayer: AudioPlayerService) {
        self.entry = entry
        self.speechService = speechService
        self.audioPlayer = audioPlayer
        _viewModel = StateObject(wrappedValue: RecordingDetailViewModel(audioPlayer: audioPlayer))
    }
    
    var body: some View {
        ZStack {
            AppTheme.Background()
            
            VStack(alignment: .leading, spacing: 16) {
                metadataCard
                if !entry.audioFileName.isEmpty { audioPlayerCard }
                ScrollView {
                    transcriptionCard
                }
            }
            .padding()
        }
        .navigationTitle(entry.title.isEmpty ? Text(LocalizedStringKey("recording")) : Text(entry.title))
        .navigationBarTitleDisplayMode(.inline)
        .darkNavigationBar()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.accentLight)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack {
                    Button(action: { viewModel.showDeleteConfirmation = true }) {
                        Image(systemName: "trash")
                            .foregroundStyle(.red.opacity(0.85))
                    }
                    Button(action: {
                        viewModel.isEditing ? viewModel.cancelEditing() : viewModel.startEditing(entry: entry)
                    }) {
                        Image(systemName: viewModel.isEditing ? "xmark" : "pencil")
                            .foregroundStyle(AppTheme.accentLight)
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
            }
            if viewModel.isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedStringKey("save")) {
                        viewModel.saveEdits(entry: entry, context: modelContext)
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.accentLight)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .alert(LocalizedStringKey("delete_recording"), isPresented: $viewModel.showDeleteConfirmation) {
            Button(LocalizedStringKey("delete"), role: .destructive) {
                audioPlayer.stop()
                speechService.deleteAudioFile(named: entry.audioFileName)
                modelContext.delete(entry)
                try? modelContext.save()
                dismiss()
            }
            Button(LocalizedStringKey("cancel"), role: .cancel) {}
        } message: {
            Text(LocalizedStringKey("delete_confirmation"))
        }
    }
    
    private var metadataCard: some View {
        AppTheme.Card {
            if viewModel.isEditing {
                TextField(LocalizedStringKey("recording_title"), text: $viewModel.editedTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .tint(AppTheme.accentLight)
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(formattedDate(entry.createdAt), systemImage: "calendar")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                        Label(viewModel.formattedDuration(entry.duration), systemImage: "clock")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        Text(viewModel.languageFlag(for: entry.language))
                            .font(.largeTitle)
                        Text(localizedLanguageName(entry.language))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
        }
    }
    
    private var audioPlayerCard: some View {
        let isThisPlaying = audioPlayer.isPlaying && audioPlayer.playingFileName == entry.audioFileName
        let progress = audioPlayer.playingFileName == entry.audioFileName ? audioPlayer.currentTime : 0
        let total = max(1, audioPlayer.playingFileName == entry.audioFileName ? audioPlayer.duration : entry.duration)
        
        return AppTheme.Card {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    Button(action: { viewModel.togglePlayback(entry: entry, speechService: speechService) }) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.accentGradient)
                                .frame(width: 52, height: 52)
                                .shadow(color: AppTheme.accent.opacity(0.5), radius: 8)
                            Image(systemName: isThisPlaying ? "pause.fill" : "play.fill")
                                .foregroundStyle(.white)
                                .font(.system(size: 20, weight: .semibold))
                                .contentTransition(.symbolEffect(.replace))
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(AppTheme.surfaceBorder)
                                    .frame(height: 6)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(AppTheme.accentGradient)
                                    .frame(width: geo.size.width * CGFloat(progress / total), height: 6)
                                    .animation(.linear(duration: 0.1), value: progress)
                                
                                Rectangle()
                                    .fill(Color.clear)
                                    .frame(height: 28)
                                    .contentShape(Rectangle())
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                let ratio = min(max(value.location.x / geo.size.width, 0), 1)
                                                audioPlayer.seek(to: total * Double(ratio))
                                            }
                                    )
                            }
                        }
                        .frame(height: 6)
                        .padding(.vertical, 10)
                        
                        HStack {
                            Text(viewModel.formattedDuration(progress))
                                .font(.caption.monospaced())
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                            Text(viewModel.formattedDuration(entry.duration))
                                .font(.caption.monospaced())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
            }
        }
    }
    
    private var transcriptionCard: some View {
        @AppStorage("word_highlighting") var highlighting: Bool = false
        
        return AppTheme.Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(LocalizedStringKey("transcription"), systemImage: "text.alignleft")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Button(action: { viewModel.copyText(entry.transcribedText) }) {
                        Label(
                            viewModel.isCopied ? LocalizedStringKey("copied") : LocalizedStringKey("copy"),
                            systemImage: viewModel.isCopied ? "checkmark" : "doc.on.doc"
                        )
                        .font(.caption.weight(.medium))
                        .foregroundStyle(viewModel.isCopied ? .green : AppTheme.accentLight)
                    }
                }
                
                Rectangle()
                    .fill(AppTheme.surfaceBorder)
                    .frame(height: 1)
                
                if highlighting && !entry.wordTimingsJSON.isEmpty {
                    highlightedText
                } else {
                    Text(entry.transcribedText.isEmpty
                         ? NSLocalizedString("no_transcription", comment: "")
                         : entry.transcribedText)
                    .font(.body)
                    .foregroundStyle(entry.transcribedText.isEmpty ? AppTheme.textSecondary : AppTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
    
    private var highlightedText: some View {
        let timings = parseTimings(entry.wordTimingsJSON)
        let currentTime = audioPlayer.playingFileName == entry.audioFileName ? audioPlayer.currentTime : -1
        
        var attributed = AttributedString()
        for (index, timing) in timings.enumerated() {
            var wordAttr = AttributedString(timing.word)
            if currentTime >= timing.start && currentTime <= timing.end {
                wordAttr.foregroundColor = UIColor(AppTheme.accentLight)
                wordAttr.backgroundColor = UIColor(AppTheme.accent.opacity(0.25))
            } else if currentTime > timing.end {
                wordAttr.foregroundColor = UIColor(AppTheme.textSecondary)
            } else {
                wordAttr.foregroundColor = UIColor(AppTheme.textPrimary)
            }
            attributed.append(wordAttr)
            if index < timings.count - 1 {
                attributed.append(AttributedString(" "))
            }
        }
        
        return Text(attributed)
            .font(.body)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func parseTimings(_ json: String) -> [(word: String, start: TimeInterval, end: TimeInterval)] {
        guard let data = json.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return array.compactMap { dict in
            guard let word = dict["w"] as? String,
                  let start = dict["s"] as? TimeInterval,
                  let end = dict["e"] as? TimeInterval else { return nil }
            return (word: word, start: start, end: end)
        }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .short
        return f.string(from: date)
    }
    
    private func localizedLanguageName(_ locale: String) -> String {
        let l = Locale(identifier: locale)
        return Locale.current.localizedString(forLanguageCode: l.language.languageCode?.identifier ?? "") ?? locale
    }
}
