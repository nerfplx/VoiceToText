import SwiftUI

struct LanguagePickerView: View {
    @Binding var selected: SupportedLanguage
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.Background()
                
                List(SupportedLanguage.all) { language in
                    Button(action: {
                        selected = language
                        dismiss()
                    }) {
                        HStack {
                            Text(language.flagEmoji)
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(language.localizedName)
                                    .font(.body)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(language.locale)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            if selected.id == language.id {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(AppTheme.accentLight)
                                    .fontWeight(.semibold)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(AppTheme.surface)
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
            }
            .navigationTitle(LocalizedStringKey("select_language"))
            .navigationBarTitleDisplayMode(.inline)
            .darkNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedStringKey("cancel")) { dismiss() }
                        .foregroundStyle(AppTheme.accentLight)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
