import Foundation

struct SupportedLanguage: Identifiable, Hashable {
    let id: String
    let locale: String
    let flagEmoji: String

    var localizedName: String {
        let loc = Locale(identifier: locale)
        let currentLocale = Locale.current
        return currentLocale.localizedString(forLanguageCode: loc.language.languageCode?.identifier ?? "") ?? locale
    }

    static let all: [SupportedLanguage] = [
        SupportedLanguage(id: "ru-RU", locale: "ru-RU", flagEmoji: "🇷🇺"),
        SupportedLanguage(id: "en-US", locale: "en-US", flagEmoji: "🇺🇸"),
        SupportedLanguage(id: "de-DE", locale: "de-DE", flagEmoji: "🇩🇪"),
        SupportedLanguage(id: "fr-FR", locale: "fr-FR", flagEmoji: "🇫🇷"),
        SupportedLanguage(id: "es-ES", locale: "es-ES", flagEmoji: "🇪🇸"),
        SupportedLanguage(id: "it-IT", locale: "it-IT", flagEmoji: "🇮🇹"),
        SupportedLanguage(id: "zh-CN", locale: "zh-CN", flagEmoji: "🇨🇳"),
        SupportedLanguage(id: "ja-JP", locale: "ja-JP", flagEmoji: "🇯🇵"),
        SupportedLanguage(id: "ko-KR", locale: "ko-KR", flagEmoji: "🇰🇷"),
        SupportedLanguage(id: "pt-BR", locale: "pt-BR", flagEmoji: "🇧🇷"),
        SupportedLanguage(id: "ar-SA", locale: "ar-SA", flagEmoji: "🇸🇦"),
        SupportedLanguage(id: "tr-TR", locale: "tr-TR", flagEmoji: "🇹🇷"),
        SupportedLanguage(id: "pl-PL", locale: "pl-PL", flagEmoji: "🇵🇱"),
    ]
}
