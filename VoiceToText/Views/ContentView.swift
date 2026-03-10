import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject private var speechService = SpeechRecognitionService()
    @StateObject private var audioPlayer = AudioPlayerService()
    @StateObject private var settingsVM = SettingsViewModel()
    @AppStorage("app_language") private var appLanguage: String = "ru"

    var body: some View {
        TabView {
            RecordingsListView(speechService: speechService, audioPlayer: audioPlayer)
                .tabItem {
                    Label(LocalizedStringKey("tab_recordings"), systemImage: "list.bullet.rectangle")
                }

            RecordingView(speechService: speechService)
                .tabItem {
                    Label(LocalizedStringKey("tab_record"), systemImage: "mic.circle.fill")
                }

            SettingsView(viewModel: settingsVM)
                .tabItem {
                    Label(LocalizedStringKey("tab_settings"), systemImage: "gearshape")
                }
        }
        .environment(\.locale, Locale(identifier: appLanguage))
        .accentColor(.indigo)
    }
}
