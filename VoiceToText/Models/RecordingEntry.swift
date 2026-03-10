import Foundation
import SwiftData

@Model
final class RecordingEntry {
    var id: UUID
    var title: String
    var transcribedText: String
    var language: String
    var duration: TimeInterval
    var createdAt: Date
    var audioFileName: String
    var wordTimingsJSON: String = ""

    init(
        id: UUID = UUID(),
        title: String = "",
        transcribedText: String = "",
        language: String = "en-US",
        duration: TimeInterval = 0,
        createdAt: Date = Date(),
        audioFileName: String = "",
        wordTimingsJSON: String = "",
    ) {
        self.id = id
        self.title = title
        self.transcribedText = transcribedText
        self.language = language
        self.duration = duration
        self.createdAt = createdAt
        self.audioFileName = audioFileName
        self.wordTimingsJSON = wordTimingsJSON
    }
}
