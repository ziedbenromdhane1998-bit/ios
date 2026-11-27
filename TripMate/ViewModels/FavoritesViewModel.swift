import Foundation
import SwiftUI

@MainActor
final class FavoritesViewModel: ObservableObject {
    @Published private(set) var favorites: [FavoriteDestination] = []
    @Published private(set) var destinations: [String: Destination] = [:]
    @Published var state: LoadState = .idle

    private var container: AppContainer!

    init() {}
    init(container: AppContainer) { self.container = container }
    func configure(with container: AppContainer) { self.container = container }

    func load() async {
        state = .loading
        guard let container, let uid = container.auth.user?.uid else {
            state = .failed(L10n["error.unauthorized"])
            return
        }
        do {
            favorites = try await container.firestoreService.favorites(uid: uid)
            var resolved: [String: Destination] = [:]
            for favorite in favorites {
                if let destination = try? await container.countriesService.country(withID: favorite.destinationID) {
                    resolved[destination.id] = destination
                }
            }
            destinations = resolved
            state = favorites.isEmpty ? .empty(L10n["state.empty.favorites"]) : .loaded
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    func remove(_ favorite: FavoriteDestination) async {
        guard let uid = container.auth.user?.uid else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            favorites.removeAll { $0.id == favorite.id }
        }
        do {
            try await container.firestoreService.removeFavorite(uid: uid, destinationID: favorite.destinationID)
            if favorites.isEmpty { state = .empty(L10n["state.empty.favorites"]) }
        } catch {
            favorites.append(favorite)
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }
}
