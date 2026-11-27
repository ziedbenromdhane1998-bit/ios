import Foundation
import SwiftUI

@MainActor
final class DestinationDetailViewModel: ObservableObject {
    @Published private(set) var destination: Destination
    @Published private(set) var weather: WeatherInfo?
    @Published private(set) var isFavorite = false
    @Published private(set) var isLoadingWeather = true
    @Published var state: LoadState = .idle

    private let container: AppContainer
    private let destinationID: String

    init(container: AppContainer, destination: Destination) {
        self.container = container
        self.destination = destination
        self.destinationID = destination.id
    }

    func load() async {
        state = .loading
        guard let uid = container.auth.user?.uid else {
            state = .failed(L10n["error.unauthorized"])
            return
        }

        do {
            isFavorite = try await container.firestoreService.isFavorite(uid: uid, destinationID: destinationID)
            if let fresh = try await container.countriesService.country(withID: destinationID) {
                destination = fresh
            }
            if let summary = try? await container.photoService.summary(for: destination.capital ?? destination.name) {
                destination.photoURL = summary.photoURL ?? destination.photoURL
                destination.summary = summary.text
            }
            if destination.hasCoordinates {
                weather = try? await container.weatherService.weather(
                    latitude: destination.latitude ?? 0,
                    longitude: destination.longitude ?? 0
                )
            }
            isLoadingWeather = false
            state = .loaded
        } catch {
            isLoadingWeather = false
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    func toggleFavorite() async {
        guard let uid = container.auth.user?.uid else { return }
        let wasFavorite = isFavorite
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { isFavorite.toggle() }
        do {
            if wasFavorite {
                try await container.firestoreService.removeFavorite(uid: uid, destinationID: destinationID)
            } else {
                let favorite = FavoriteDestination(
                    destinationID: destination.id,
                    destinationName: destination.name,
                    countryCode: destination.id
                )
                try await container.firestoreService.addFavorite(uid: uid, favorite: favorite)
            }
        } catch {
            withAnimation { isFavorite = wasFavorite }
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }
}
