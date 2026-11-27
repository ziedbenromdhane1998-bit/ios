import Foundation
import SwiftUI

@MainActor
final class TripsViewModel: ObservableObject {
    @Published private(set) var trips: [Trip] = []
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
            trips = try await container.firestoreService.trips(uid: uid)
            state = trips.isEmpty ? .empty(L10n["state.empty.trips"]) : .loaded
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    func delete(_ trip: Trip) async {
        guard let uid = container.auth.user?.uid else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            trips.removeAll { $0.id == trip.id }
        }
        do {
            try await container.firestoreService.deleteTrip(uid: uid, tripID: trip.id)
            if trips.isEmpty { state = .empty(L10n["state.empty.trips"]) }
        } catch {
            trips.append(trip)
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }
}
