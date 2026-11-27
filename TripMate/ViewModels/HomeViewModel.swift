import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var popular: [Destination] = []
    @Published private(set) var trips: [Trip] = []
    @Published private(set) var favorites: [FavoriteDestination] = []
    @Published private(set) var weather: WeatherInfo?
    @Published private(set) var weatherDestination: Destination?
    @Published var state: LoadState = .idle

    var isWeatherUnavailable: Bool {
        state == .loaded && weather == nil
    }

    private var container: AppContainer!

    init() {}
    init(container: AppContainer) { self.container = container }
    func configure(with container: AppContainer) { self.container = container }

    func load() async {
        guard state != .loading else { return }
        state = .loading
        guard let container, let uid = container.auth.user?.uid else {
            state = .failed(L10n["error.unauthorized"])
            return
        }

        do {
            async let countries = container.countriesService.popularDestinations()
            async let userTrips = container.firestoreService.trips(uid: uid)
            async let userFavorites = container.firestoreService.favorites(uid: uid)
            let destinations = try await countries
            let loadedTrips = try await userTrips
            let loadedFavorites = try await userFavorites

            let enriched = await enrich(destinations)
            popular = enriched
            trips = Array(loadedTrips.prefix(3))
            favorites = Array(loadedFavorites.prefix(4))

            if let weatherTarget = enriched.first(where: { $0.hasCoordinates }) {
                weatherDestination = weatherTarget
                weather = try? await container.weatherService.weather(
                    latitude: weatherTarget.latitude ?? 0,
                    longitude: weatherTarget.longitude ?? 0
                )
            }
            state = .loaded
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    private func enrich(_ destinations: [Destination]) async -> [Destination] {
        guard let container else { return destinations }
        var result = destinations
        // Sequential enrichment keeps actor isolation simple; the cache makes repeat loads cheap.
        for index in result.indices {
            guard let capital = result[index].capital else { continue }
            if let summary = try? await container.photoService.summary(for: capital) {
                result[index].photoURL = summary.photoURL ?? result[index].photoURL
                result[index].summary = summary.text
            }
        }
        return result
    }
}
