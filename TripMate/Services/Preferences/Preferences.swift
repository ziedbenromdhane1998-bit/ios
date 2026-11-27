import Foundation
import SwiftUI

/// Persisted user preferences. All writes go through UserDefaults so settings survive restarts.
enum PreferenceKey {
    static let theme = "tripmate.preferences.theme"
    static let language = "tripmate.preferences.language"
    static let onboarding = "tripmate.onboarding.completed"
    static let notifications = "tripmate.notifications.enabled"
    static let tripReminders = "tripmate.notifications.tripReminders"
    static let weatherAlerts = "tripmate.notifications.weatherAlerts"
}

@MainActor
final class ThemePreferences: ObservableObject {
    @Published var mode: ThemeMode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: PreferenceKey.theme) }
    }

    init() {
        let stored = UserDefaults.standard.string(forKey: PreferenceKey.theme) ?? ""
        self.mode = ThemeMode(rawValue: stored) ?? .system
    }
}

/// Static access is used by L10n from non-UI code; there is no dependency on an ObservableObject.
enum LanguagePreferences {
    static var currentLanguage: AppLanguage {
        get {
            let stored = UserDefaults.standard.string(forKey: PreferenceKey.language) ?? ""
            return AppLanguage(rawValue: stored) ?? .en
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: PreferenceKey.language) }
    }
}

@MainActor
final class LanguageManager: ObservableObject {
    @Published var language: AppLanguage {
        didSet { LanguagePreferences.currentLanguage = language }
    }

    init() { language = LanguagePreferences.currentLanguage }
}

@MainActor
final class NotificationPreferences: ObservableObject {
    @Published var notificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(notificationsEnabled, forKey: PreferenceKey.notifications) }
    }
    @Published var tripReminders: Bool {
        didSet { UserDefaults.standard.set(tripReminders, forKey: PreferenceKey.tripReminders) }
    }
    @Published var weatherAlerts: Bool {
        didSet { UserDefaults.standard.set(weatherAlerts, forKey: PreferenceKey.weatherAlerts) }
    }

    init() {
        let defaults = UserDefaults.standard
        self.notificationsEnabled = defaults.object(forKey: PreferenceKey.notifications) as? Bool ?? true
        self.tripReminders = defaults.object(forKey: PreferenceKey.tripReminders) as? Bool ?? true
        self.weatherAlerts = defaults.object(forKey: PreferenceKey.weatherAlerts) as? Bool ?? false
    }
}
