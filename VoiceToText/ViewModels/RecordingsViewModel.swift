import Foundation
import SwiftData
import Combine

@MainActor
final class RecordingsViewModel: ObservableObject {

    @Published var searchText: String = ""
    @Published var sortOrder: SortOrder = .dateDesc

    enum SortOrder: String, CaseIterable {
        case dateDesc = "sort_date_desc"
        case dateAsc  = "sort_date_asc"
        case titleAsc = "sort_title_asc"
    }

    func filteredRecordings(_ recordings: [RecordingEntry]) -> [RecordingEntry] {
        var result = recordings
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.transcribedText.localizedCaseInsensitiveContains(searchText)
            }
        }
        switch sortOrder {
        case .dateDesc: result.sort { $0.createdAt > $1.createdAt }
        case .dateAsc:  result.sort { $0.createdAt < $1.createdAt }
        case .titleAsc: result.sort { $0.title < $1.title }
        }
        return result
    }

    func deleteRecordings(_ entries: [RecordingEntry], from context: ModelContext, speechService: SpeechRecognitionService) {
        for entry in entries {
            if !entry.audioFileName.isEmpty {
                speechService.deleteAudioFile(named: entry.audioFileName)
            }
            context.delete(entry)
        }
        try? context.save()
    }
}
