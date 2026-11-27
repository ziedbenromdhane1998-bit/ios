import Foundation
import FirebaseAuth
import UIKit

@MainActor
final class AuthViewModel: ObservableObject {
    @Published private(set) var user: FirebaseAuth.User?
    @Published private(set) var profile: UserProfile?
    @Published var isBusy = false
    @Published var errorMessage: String?

    var isAuthenticated: Bool { user != nil }
    var displayName: String {
        profile?.name ?? user?.displayName ?? user?.email ?? L10n["profile.traveler"]
    }

    private unowned let container: AppContainer
    private var listener: AuthStateDidChangeListenerHandle?
    private var profileTask: Task<Void, Never>?

    init(container: AppContainer) {
        self.container = container
        self.user = container.authService.currentUser
        self.listener = container.authService.listen { [weak self] user in
            Task { @MainActor in self?.handleAuthChange(user) }
        }
    }

    deinit { listener.map { Auth.auth().removeStateDidChangeListener($0) } }

    func register(name: String, email: String, password: String, confirmPassword: String? = nil) async -> Bool {
        clearError()
        if let confirmPassword,
           let message = Validation.validateConfirmPassword(password, confirmPassword) {
            errorMessage = message
            return false
        }
        if let message = Validation.validateName(name) ?? Validation.validateEmail(email)
            ?? Validation.validatePassword(password) {
            errorMessage = message
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let cleanEmail = Validation.normalizedEmail(email)
            try await container.authService.register(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                email: cleanEmail,
                password: password
            )
            return true
        } catch {
            errorMessage = AppError.from(error).errorDescription
            return false
        }
    }

    func login(email: String, password: String) async -> Bool {
        clearError()
        if let message = Validation.validateEmail(email) {
            errorMessage = message
            return false
        }
        guard !password.isEmpty else {
            errorMessage = L10n["validation.password.required"]
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await container.authService.login(
                email: Validation.normalizedEmail(email),
                password: password
            )
            return true
        } catch {
            errorMessage = AppError.from(error).errorDescription
            return false
        }
    }

    func signInWithGoogle() async -> Bool {
        clearError()
        guard let controller = UIApplication.shared.topViewController else {
            errorMessage = L10n["error.google.unavailable"]
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await container.authService.signInWithGoogle(presenting: controller)
            return true
        } catch {
            errorMessage = AppError.from(error).errorDescription
            return false
        }
    }

    func sendPasswordReset(email: String) async {
        clearError()
        guard let message = Validation.validateEmail(email) else {
            isBusy = true
            defer { isBusy = false }
            do {
                try await container.authService.sendPasswordReset(email: Validation.normalizedEmail(email))
            } catch {
                errorMessage = AppError.from(error).errorDescription
            }
            return
        }
        errorMessage = message
    }

    func logout() {
        do {
            try container.authService.logout()
            handleAuthChange(nil)
        } catch {
            errorMessage = AppError.from(error).errorDescription
        }
    }

    func clearError() { errorMessage = nil }

    private func handleAuthChange(_ user: FirebaseAuth.User?) {
        self.user = user
        profileTask?.cancel()
        guard let user else {
            profile = nil
            return
        }
        profileTask = Task { @MainActor in
            await ensureProfile(for: user)
        }
    }

    private func ensureProfile(for user: FirebaseAuth.User) async {
        do {
            if let existing = try await container.firestoreService.profile(uid: user.uid) {
                profile = existing
                container.languageManager.language = AppLanguage(rawValue: existing.preferredLanguage) ?? .en
                container.themePreferences.mode = ThemeMode(rawValue: existing.preferredTheme) ?? .system
            } else {
                let newProfile = UserProfile(
                    id: user.uid,
                    name: user.displayName ?? user.email?.split(separator: "@").first.map(String.init) ?? L10n["profile.traveler"],
                    email: user.email ?? "",
                    photoURL: user.photoURL?.absoluteString,
                    preferredLanguage: container.languageManager.language.rawValue,
                    preferredTheme: container.themePreferences.mode.rawValue
                )
                try await container.firestoreService.saveProfile(newProfile)
                profile = newProfile
            }
        } catch {
            // A profile failure must never leave the user on a blank screen.
            profile = UserProfile(
                id: user.uid,
                name: user.displayName ?? user.email ?? L10n["profile.traveler"],
                email: user.email ?? "",
                photoURL: user.photoURL?.absoluteString
            )
            errorMessage = AppError.from(error).errorDescription
        }
    }

    func updateProfile(_ updated: UserProfile) async -> Bool {
        clearError()
        isBusy = true
        defer { isBusy = false }
        do {
            try await container.firestoreService.saveProfile(updated)
            profile = updated
            return true
        } catch {
            errorMessage = AppError.from(error).errorDescription
            return false
        }
    }
}
