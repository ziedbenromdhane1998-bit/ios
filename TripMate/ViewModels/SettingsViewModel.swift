import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var resetEmail: String = "" { didSet { errorMessage = nil } }
    @Published var errorMessage: String?
    @Published var infoMessage: String?
    @Published var isSendingReset = false

    private var container: AppContainer!

    init() {}
    init(container: AppContainer) {
        self.container = container
        self.resetEmail = container.auth.user?.email ?? ""
    }

    func configure(with container: AppContainer) {
        self.container = container
        resetEmail = container.auth.user?.email ?? ""
    }

    var theme: ThemeMode {
        get { container?.themePreferences.mode ?? .system }
        set {
            container.themePreferences.mode = newValue
            persistPreferences()
        }
    }

    var language: AppLanguage {
        get { container.languageManager.language }
        set {
            container.languageManager.language = newValue
            persistPreferences()
        }
    }

    var notificationsEnabled: Bool {
        get { container.notificationPreferences.notificationsEnabled }
        set {
            container.notificationPreferences.notificationsEnabled = newValue
            persistPreferences()
        }
    }

    var tripReminders: Bool {
        get { container.notificationPreferences.tripReminders }
        set {
            container.notificationPreferences.tripReminders = newValue
            persistPreferences()
        }
    }

    var weatherAlerts: Bool {
        get { container.notificationPreferences.weatherAlerts }
        set {
            container.notificationPreferences.weatherAlerts = newValue
            persistPreferences()
        }
    }

    func sendPasswordReset() async {
        errorMessage = nil
        infoMessage = nil
        isSendingReset = true
        defer { isSendingReset = false }
        await container.auth.sendPasswordReset(email: resetEmail)
        if let error = container.auth.errorMessage {
            errorMessage = error
        } else {
            infoMessage = L10n["settings.reset.sent"]
        }
        container.auth.clearError()
    }

    func logout() { container.auth.logout() }

    private func persistPreferences() {
        guard let profile = container.auth.profile else { return }
        var updated = profile
        updated.preferredLanguage = language.rawValue
        updated.preferredTheme = theme.rawValue
        Task { await container.auth.updateProfile(updated) }
    }
}
