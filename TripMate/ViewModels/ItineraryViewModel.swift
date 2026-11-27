import Foundation
import SwiftUI

@MainActor
final class ItineraryViewModel: ObservableObject {
    @Published private(set) var trip: Trip
    @Published private(set) var activities: [Activity] = []
    @Published var state: LoadState = .idle

    @Published var title = ""
    @Published var activityDescription = ""
    @Published var date = Date()
    @Published var time = "09:00"
    @Published var location = ""
    @Published var category: ActivityCategory = .sightseeing
    @Published var editingActivityID: String?
    @Published var isShowingEditor = false
    @Published var isSaving = false
    @Published var errorMessage: String?

    var groupedActivities: [(date: Date, items: [Activity])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: activities) { calendar.startOfDay(for: $0.date) }
        return grouped.keys.sorted().map { date in
            (date, grouped[date]?.sorted { $0.time < $1.time } ?? [])
        }
    }

    private let container: AppContainer
    init(container: AppContainer, trip: Trip) {
        self.container = container
        self.trip = trip
        self.date = trip.startDate
    }

    func load() async {
        state = .loading
        guard let uid = container.auth.user?.uid else {
            state = .failed(L10n["error.unauthorized"])
            return
        }
        do {
            activities = try await container.firestoreService.activities(uid: uid, tripID: trip.id)
            state = activities.isEmpty ? .empty(L10n["state.empty.activities"]) : .loaded
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    func prepareNewActivity() {
        isShowingEditor = false
        editingActivityID = nil
        title = ""
        activityDescription = ""
        date = trip.startDate
        time = "09:00"
        location = ""
        category = .sightseeing
        errorMessage = nil
    }

    func beginNewActivity() {
        prepareNewActivity()
        isShowingEditor = true
    }

    func edit(_ activity: Activity) {
        isShowingEditor = true
        editingActivityID = activity.id
        title = activity.title
        activityDescription = activity.activityDescription
        date = activity.date
        time = activity.time
        location = activity.location
        category = activity.categoryValue
        errorMessage = nil
    }

    func save() async -> Bool {
        errorMessage = nil
        if let message = Validation.validateActivity(title: title, date: date, time: time) {
            errorMessage = message
            return false
        }
        let calendar = Calendar.current
        if date < calendar.startOfDay(for: trip.startDate) || date > calendar.startOfDay(for: trip.endDate) {
            errorMessage = L10n["validation.activity.range"]
            return false
        }
        guard let uid = container.auth.user?.uid else {
            errorMessage = L10n["error.unauthorized"]
            return false
        }

        let activity = Activity(
            id: editingActivityID ?? UUID().uuidString,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            activityDescription: activityDescription,
            date: date,
            time: time,
            location: location,
            category: category
        )
        isSaving = true
        defer { isSaving = false }
        do {
            if editingActivityID != nil {
                try await container.firestoreService.updateActivity(uid: uid, tripID: trip.id, activity: activity)
                if let index = activities.firstIndex(where: { $0.id == activity.id }) {
                    activities[index] = activity
                }
            } else {
                try await container.firestoreService.addActivity(uid: uid, tripID: trip.id, activity: activity)
                activities.append(activity)
            }
            state = activities.isEmpty ? .empty(L10n["state.empty.activities"]) : .loaded
            prepareNewActivity()
            return true
        } catch {
            errorMessage = AppError.from(error).errorDescription
            return false
        }
    }

    func delete(_ activity: Activity) async {
        guard let uid = container.auth.user?.uid else { return }
        withAnimation { activities.removeAll { $0.id == activity.id } }
        do {
            try await container.firestoreService.deleteActivity(uid: uid, tripID: trip.id, activityID: activity.id)
            if activities.isEmpty { state = .empty(L10n["state.empty.activities"]) }
        } catch {
            activities.append(activity)
            errorMessage = AppError.from(error).errorDescription
        }
    }
}
