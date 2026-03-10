import SwiftUI
import SwiftData

struct RecordingsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecordingEntry.createdAt, order: .reverse) private var recordings: [RecordingEntry]
    @StateObject private var viewModel = RecordingsViewModel()
    @StateObject private var audioPlayer: AudioPlayerService
    private let speechService: SpeechRecognitionService

    init(speechService: SpeechRecognitionService, audioPlayer: AudioPlayerService) {
        self.speechService = speechService
        _audioPlayer = StateObject(wrappedValue: audioPlayer)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.Background()

                Group {
                    if recordings.isEmpty {
                        emptyState
                    } else {
                        listContent
                    }
                }
            }
            .navigationTitle(LocalizedStringKey("tab_recordings"))
            .darkNavigationBar()
            .searchable(text: $viewModel.searchText, prompt: LocalizedStringKey("search_prompt"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    sortMenu
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.badge.mic")
                .font(.system(size: 64))
                .foregroundStyle(AppTheme.accentLight.opacity(0.7))
            Text(LocalizedStringKey("no_recordings_title"))
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
            Text(LocalizedStringKey("no_recordings_subtitle"))
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }

    private var listContent: some View {
        let filtered = viewModel.filteredRecordings(recordings)
        return ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(filtered) { entry in
                    NavigationLink(destination: RecordingDetailView(
                        entry: entry,
                        speechService: speechService,
                        audioPlayer: audioPlayer
                    )) {
                        RecordingRowView(entry: entry)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.deleteRecordings([entry], from: modelContext, speechService: speechService)
                        } label: {
                            Label(LocalizedStringKey("delete"), systemImage: "trash")
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }

    private var sortMenu: some View {
        Menu {
            ForEach(RecordingsViewModel.SortOrder.allCases, id: \.self) { order in
                Button(action: { viewModel.sortOrder = order }) {
                    Label {
                        Text(LocalizedStringKey(order.rawValue))
                    } icon: {
                        if viewModel.sortOrder == order {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .foregroundStyle(AppTheme.accentLight)
        }
    }
}

struct RecordingRowView: View {
    let entry: RecordingEntry

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    private var languageFlag: String {
        SupportedLanguage.all.first { $0.locale == entry.language }?.flagEmoji ?? "🌐"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.title.isEmpty ? dateFormatter.string(from: entry.createdAt) : entry.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Spacer()
                Text(languageFlag)
                    .font(.body)
            }

            if !entry.transcribedText.isEmpty {
                Text(entry.transcribedText)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
            }

            HStack {
                Image(systemName: "clock")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(formattedDuration(entry.duration))
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text(dateFormatter.string(from: entry.createdAt))
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(14)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(AppTheme.surfaceBorder, lineWidth: 1))
    }

    private func formattedDuration(_ d: TimeInterval) -> String {
        let i = Int(d)
        return String(format: "%02d:%02d", i / 60, i % 60)
    }
}
