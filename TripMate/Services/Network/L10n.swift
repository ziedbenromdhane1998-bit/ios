import Foundation

/// Lightweight localization helper.
/// It reads the .strings bundle selected in LanguagePreferences so language changes apply
/// immediately without restarting the app. SwiftUI views observe LanguagePreferences.
enum L10n {
    static subscript(key: String) -> String {
        let language = LanguagePreferences.currentLanguage
        if let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj"),
           let bundle = Bundle(path: path),
           let translated = bundle.localizedString(forKey: key, value: nil, table: "Localizable"),
           translated != key {
            return translated
        }
        // Fallback keeps the UI readable while a translation is being added.
        return key.replacingOccurrences(of: ".", with: " ").capitalized
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: self[key], arguments: arguments)
    }
}
