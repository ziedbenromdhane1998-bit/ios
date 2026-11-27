import Foundation
import MapKit

@MainActor
final class MapViewModel: ObservableObject {
    @Published private(set) var destinations: [Destination] = []
    @Published var query = ""
    @Published var selectedDestinationID: String?
    @Published var state: LoadState = .idle

    var visibleDestinations: [Destination] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return destinations.filter { destination in
            guard destination.hasCoordinates else { return false }
            guard !needle.isEmpty else { return true }
            return destination.name.lowercased().contains(needle)
                || (destination.capital ?? "").lowercased().contains(needle)
        }
    }

    var selectedDestination: Destination? {
        destinations.first { $0.id == selectedDestinationID }
    }

    var initialRegion: MKCoordinateRegion {
        let coordinates = visibleDestinations.compactMap { destination -> CLLocationCoordinate2D? in
            guard let latitude = destination.latitude, let longitude = destination.longitude else { return nil }
            return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
        guard !coordinates.isEmpty else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 20, longitude: 0),
                span: MKCoordinateSpan(latitudeDelta: 80, longitudeDelta: 140)
            )
        }
        let center = CLLocationCoordinate2D(
            latitude: coordinates.map(\.latitude).reduce(0, +) / Double(coordinates.count),
            longitude: coordinates.map(\.longitude).reduce(0, +) / Double(coordinates.count)
        )
        return MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 70, longitudeDelta: 120))
    }

    private var container: AppContainer!

    init() {}
    init(container: AppContainer) { self.container = container }
    func configure(with container: AppContainer) { self.container = container }

    func load() async {
        state = .loading
        guard let container else {
            state = .failed(L10n["state.error.title"])
            return
        }
        do {
            destinations = try await container.countriesService.allCountries()
            state = .loaded
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }
}
