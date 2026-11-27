import SwiftUI

struct MainTabView: View {
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                HomeView(selectedTab: $selection)
                    .modifier(RouteNavigation())
            }
            .tabItem { Label(L10n["tab.home"], systemImage: "house.fill") }
            .tag(0)

            NavigationStack {
                ExploreView()
                    .modifier(RouteNavigation())
            }
            .tabItem { Label(L10n["tab.explore"], systemImage: "magnifyingglass") }
            .tag(1)

            NavigationStack {
                TripsView()
                    .modifier(RouteNavigation())
            }
            .tabItem { Label(L10n["tab.trips"], systemImage: "suitcase.fill") }
            .tag(2)

            NavigationStack {
                FavoritesView()
                    .modifier(RouteNavigation())
            }
            .tabItem { Label(L10n["tab.favorites"], systemImage: "heart.fill") }
            .tag(3)

            NavigationStack {
                ProfileView()
                    .modifier(RouteNavigation())
            }
            .tabItem { Label(L10n["tab.profile"], systemImage: "person.fill") }
            .tag(4)
        }
        .tint(Color.brandSecondary)
    }
}

struct RouteNavigation: ViewModifier {
    func body(content: Content) -> some View {
        content.navigationDestination(for: AppRoute.self) { route in
            RouteDestination(route: route)
        }
    }
}

struct RouteDestination: View {
    @EnvironmentObject private var container: AppContainer
    let route: AppRoute

    var body: some View {
        switch route {
        case .destinationDetail(let destination):
            DestinationDetailView(container: container, destination: destination)
        case .createTrip(let destinationID):
            CreateTripView(container: container, destinationID: destinationID, trip: nil)
        case .tripDetail(let trip):
            TripDetailView(container: container, trip: trip)
        case .itinerary(let trip):
            ItineraryView(container: container, trip: trip)
        case .map(let destinationID):
            MapScreenView(container: container, initialSelectionID: destinationID)
        }
    }
}
