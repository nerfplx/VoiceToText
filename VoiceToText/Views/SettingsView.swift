import SwiftUI
import SwiftData

struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @Query private var recordings: [RecordingEntry]
    @State private var showLanguageRestartAlert = false
    @AppStorage("app_language") private var appLanguage: String = "ru"

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.Background()
                List {
                    Section {
                        ForEach(viewModel.availableAppLanguages, id: \.code) { lang in
                            Button(action: {
                                if appLanguage != lang.code {
                                    viewModel.applyLanguage(lang.code)
                                    showLanguageRestartAlert = true
                                }
                            }) {
                                HStack {
                                    Text(lang.name)
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Spacer()
                                    if appLanguage == lang.code {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(AppTheme.accentLight)
                                            .fontWeight(.semibold)
                                    }
                                }
                            }
                            .listRowBackground(AppTheme.surface)
                        }
                    } header: {
                        Text(LocalizedStringKey("settings_app_language"))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Section {
                        NavigationLink(destination: DefaultLanguagePickerView(selected: $viewModel.defaultRecognitionLanguage)) {
                            HStack {
                                Text(LocalizedStringKey("settings_default_language"))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                let lang = SupportedLanguage.all.first { $0.locale == viewModel.defaultRecognitionLanguage }
                                Text((lang?.flagEmoji ?? "🌐") + " " + (lang?.localizedName ?? viewModel.defaultRecognitionLanguage))
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .listRowBackground(AppTheme.surface)
                    } header: {
                        Text(LocalizedStringKey("settings_recognition"))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Section {
                        Toggle(isOn: $viewModel.keepAudioFiles) {
                            Label(LocalizedStringKey("settings_keep_audio"), systemImage: "waveform")
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .tint(AppTheme.accent)
                        .listRowBackground(AppTheme.surface)

                        Toggle(isOn: $viewModel.showPartialResults) {
                            Label(LocalizedStringKey("settings_partial_results"), systemImage: "text.badge.plus")
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .tint(AppTheme.accent)
                        .listRowBackground(AppTheme.surface)
                        
                        Toggle(isOn: $viewModel.wordHighlighting) {
                            Label(LocalizedStringKey("settings_word_highlight"), systemImage: "text.word.spacing")
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .tint(AppTheme.accent)
                        .listRowBackground(AppTheme.surface)
                        
                    } header: {
                        Text(LocalizedStringKey("settings_preferences"))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(LocalizedStringKey("tab_settings"))
            .darkNavigationBar()
            .alert(LocalizedStringKey("language_restart_title"), isPresented: $showLanguageRestartAlert) {
                Button("OK") {}
            } message: {
                Text(LocalizedStringKey("language_restart_message"))
            }
        }
    }
}

struct DefaultLanguagePickerView: View {
    @Binding var selected: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppTheme.Background()

            List(SupportedLanguage.all) { language in
                Button(action: {
                    selected = language.locale
                    dismiss()
                }) {
                    HStack {
                        Text(language.flagEmoji).font(.title2)
                        Text(language.localizedName).foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        if selected == language.locale {
                            Image(systemName: "checkmark")
                                .foregroundStyle(AppTheme.accentLight)
                                .fontWeight(.semibold)
                        }
                    }
                }
                .buttonStyle(.plain)
                .listRowBackground(AppTheme.surface)
                .listRowSeparatorTint(AppTheme.surfaceBorder)
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(LocalizedStringKey("select_language"))
        .navigationBarTitleDisplayMode(.inline)
        .darkNavigationBar()
        .listStyle(.insetGrouped)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.accentLight)
                }
            }
        }
    }
}
