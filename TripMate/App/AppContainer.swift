import Combine
import Foundation
import SwiftUI

/// Lightweight dependency container. Views receive it through environmentObject; view models
/// receive only the services they need, which keeps SwiftUI views free of business logic.
@MainActor
final class AppContainer: ObservableObject {
    let authService: AuthServing
    let firestoreService: FirestoreServing
    let countriesService: CountriesService
    let weatherService: WeatherService
    let photoService: DestinationPhotoService
    let imageCache: ImageCache
    let notificationService: NotificationService
    let adService: AdService

    let themePreferences: ThemePreferences
    let languageManager: LanguageManager
    let notificationPreferences: NotificationPreferences

    private var cancellables = Set<AnyCancellable>()

    @Published var auth: AuthViewModel!

    init(
        authService: AuthServing? = nil,
        firestoreService: FirestoreServing? = nil,
        countriesService: CountriesService? = nil,
        weatherService: WeatherService? = nil,
        photoService: DestinationPhotoService? = nil,
        imageCache: ImageCache? = nil,
        notificationService: NotificationService? = nil,
        adService: AdService? = nil
    ) {
        // Default values are created here, inside the @MainActor initializer, so no
        // main-actor-isolated singleton or initializer is referenced from a nonisolated context.
        self.authService = authService ?? AuthService()
        self.firestoreService = firestoreService ?? FirestoreService()
        self.countriesService = countriesService ?? .shared
        self.weatherService = weatherService ?? .shared
        self.photoService = photoService ?? .shared
        self.imageCache = imageCache ?? .shared
        self.notificationService = notificationService ?? .shared
        self.adService = adService ?? AdService()
        self.themePreferences = ThemePreferences()
        self.languageManager = LanguageManager()
        self.notificationPreferences = NotificationPreferences()
        // Initialize the published property first so `self` is fully initialized before the
        // view model receives its back-reference to this container.
        self.auth = nil
        self.auth = AuthViewModel(container: self)
        forwardNestedChanges()
    }

    /// SwiftUI only observes the container. Forward nested ObservableObject emissions so
    /// auth, theme, language and notification changes actually refresh the view hierarchy.
    private func forwardNestedChanges() {
        auth.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        themePreferences.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        languageManager.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        notificationPreferences.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }
}
