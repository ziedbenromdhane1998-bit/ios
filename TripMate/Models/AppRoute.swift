import Foundation

/// Routes used by every NavigationStack in the tab bar.
enum AppRoute: Hashable {
    case destinationDetail(Destination)
    case createTrip(destinationID: String?)
    case tripDetail(Trip)
    case itinerary(Trip)
    case map(destinationID: String?)
}

enum AuthRoute: Hashable {
    case register
}

enum LoadState: Equatable {
    case idle
    case loading
    case loaded
    case empty(String)
    case failed(String)

    var errorMessage: String? {
        if case .failed(let message) = self { return message }
        return nil
    }

    var emptyMessage: String? {
        if case .empty(let message) = self { return message }
        return nil
    }
}
