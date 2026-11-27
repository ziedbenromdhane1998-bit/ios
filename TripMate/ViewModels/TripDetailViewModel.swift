import Foundation
import SwiftUI

@MainActor
final class TripDetailViewModel: ObservableObject {
    @Published private(set) var trip: Trip
    @Published private(set) var activities: [Activity] = []
    @Published var state: LoadState = .idle

    var groupedActivities: [(date: Date, items: [Activity])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: activities) { activity in
            calendar.startOfDay(for: activity.date)
        }
        return grouped.keys.sorted().map { date in
            let items = grouped[date]?.sorted { $0.time < $1.time } ?? []
            return (date, items)
        }
    }

    private let container: AppContainer
    init(container: AppContainer, trip: Trip) {
        self.container = container
        self.trip = trip
    }

    func load() async {
        state = .loading
        guard let uid = container.auth.user?.uid else {
            state = .failed(L10n["error.unauthorized"])
            return
        }
        do {
            activities = try await container.firestoreService.activities(uid: uid, tripID: trip.id)
            state = .loaded
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    func deleteActivity(_ activity: Activity) async {
        guard let uid = container.auth.user?.uid else { return }
        withAnimation { activities.removeAll { $0.id == activity.id } }
        do {
            try await container.firestoreService.deleteActivity(uid: uid, tripID: trip.id, activityID: activity.id)
        } catch {
            activities.append(activity)
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    func deleteTrip() async -> Bool {
        guard let uid = container.auth.user?.uid else { return false }
        do {
            try await container.firestoreService.deleteTrip(uid: uid, tripID: trip.id)
            return true
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
            return false
        }
    }
}
