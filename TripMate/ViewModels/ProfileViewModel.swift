import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published private(set) var tripCount = 0
    @Published private(set) var favoriteCount = 0
    @Published var isEditing = false
    @Published var editedName = ""
    @Published var errorMessage: String?
    @Published var isSaving = false

    private var container: AppContainer!

    init() {}
    init(container: AppContainer) {
        self.container = container
        self.editedName = container.auth.displayName
    }

    func configure(with container: AppContainer) {
        self.container = container
        editedName = container.auth.displayName
    }

    var profile: UserProfile? { container?.auth.profile }
    var name: String { container?.auth.displayName ?? L10n["profile.traveler"] }
    var email: String { container?.auth.user?.email ?? "" }
    var photoURL: URL? { profile?.photoURLValue ?? container?.auth.user?.photoURL }

    func load() async {
        guard let container, let uid = container.auth.user?.uid else { return }
        async let trips = container.firestoreService.trips(uid: uid)
        async let favorites = container.firestoreService.favorites(uid: uid)
        do {
            let loadedTrips = try await trips
            let loadedFavorites = try await favorites
            tripCount = loadedTrips.count
            favoriteCount = loadedFavorites.count
        } catch {
            errorMessage = AppError.from(error).errorDescription
        }
        editedName = name
    }

    func saveProfile() async -> Bool {
        guard let existing = profile else { return false }
        if let message = Validation.validateName(editedName) {
            errorMessage = message
            return false
        }
        isSaving = true
        defer { isSaving = false }
        var updated = existing
        updated.name = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        let success = await container.auth.updateProfile(updated)
        if success { isEditing = false }
        errorMessage = container.auth.errorMessage
        return success
    }

    func logout() { container.auth.logout() }
}
