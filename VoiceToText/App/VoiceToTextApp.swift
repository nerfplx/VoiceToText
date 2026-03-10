import SwiftUI
import SwiftData

@main
struct VoiceToTextApp: App {    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(for: RecordingEntry.self)
        }
    }
}
