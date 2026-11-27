import Foundation

@MainActor
final class CreateTripViewModel: ObservableObject {
    @Published var title = ""
    @Published var destination = ""
    @Published var destinationID: String?
    @Published var startDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @Published var endDate = Calendar.current.date(byAdding: .day, value: 10, to: Date()) ?? Date()
    @Published var budget = ""
    @Published var currency = "USD"
    @Published var notes = ""
    @Published var isSaving = false
    @Published var errorMessage: String?

    private let container: AppContainer
    private let editingTrip: Trip?

    var isEditing: Bool { editingTrip != nil }

    init(container: AppContainer, destination: Destination? = nil, trip: Trip? = nil) {
        self.container = container
        self.editingTrip = trip
        if let trip {
            title = trip.title
            // `destination` is also the initializer's parameter name; use `self.` to
            // assign the published property instead of the immutable parameter.
            self.destination = trip.destination
            self.destinationID = trip.destinationID
            startDate = trip.startDate
            endDate = trip.endDate
            budget = String(format: "%.2f", trip.budget)
            currency = trip.currency
            notes = trip.notes
        } else if let destination {
            self.destination = destination.name
            self.destinationID = destination.id
        }
    }

    func save() async -> Trip? {
        errorMessage = nil
        if let message = Validation.validateTrip(
            title: title,
            destination: destination,
            start: startDate,
            end: endDate,
            budget: budget
        ) {
            errorMessage = message
            return nil
        }
        guard let uid = container.auth.user?.uid else {
            errorMessage = L10n["error.unauthorized"]
            return nil
        }
        isSaving = true
        defer { isSaving = false }

        let value = Double(budget.replacingOccurrences(of: ",", with: ".")) ?? 0
        let trip = Trip(
            id: editingTrip?.id ?? UUID().uuidString,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            destination: destination.trimmingCharacters(in: .whitespacesAndNewlines),
            destinationID: destinationID,
            startDate: startDate,
            endDate: endDate,
            budget: value,
            currency: currency,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            status: editingTrip?.status ?? "planned",
            createdAt: editingTrip?.createdAt ?? Date()
        )
        do {
            if isEditing {
                try await container.firestoreService.updateTrip(uid: uid, trip: trip)
            } else {
                try await container.firestoreService.createTrip(uid: uid, trip: trip)
                await container.notificationService.scheduleTripReminder(title: trip.title, startDate: trip.startDate)
            }
            return trip
        } catch {
            errorMessage = AppError.from(error).errorDescription
            return nil
        }
    }
}
