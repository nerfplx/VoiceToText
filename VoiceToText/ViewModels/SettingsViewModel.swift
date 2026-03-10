import Foundation
import SwiftUI

@MainActor
final class SettingsViewModel: ObservableObject {

    @AppStorage("app_language") var appLanguage: String = "ru"
    @AppStorage("default_recognition_language") var defaultRecognitionLanguage: String = "ru-RU"
    @AppStorage("keep_audio_files") var keepAudioFiles: Bool = true
    @AppStorage("show_partial_results") var showPartialResults: Bool = true
    @AppStorage("word_highlighting") var wordHighlighting: Bool = false

    let availableAppLanguages: [(code: String, name: String)] = [
        ("ru", "Русский"),
        ("en", "English")
    ]

    func applyLanguage(_ code: String) {
        appLanguage = code
        UserDefaults.standard.set([code], forKey: "AppleLanguages")
        NotificationCenter.default.post(name: .languageChanged, object: code)
    }
}

extension Notification.Name {
    static let languageChanged = Notification.Name("languageChanged")
}
