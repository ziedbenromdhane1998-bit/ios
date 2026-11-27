import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var container: AppContainer
    @Binding var selectedTab: Int
    @StateObject private var viewModel = HomeViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                switch viewModel.state {
                case .idle, .loading:
                    LoadingStateView(message: L10n["state.loading"])
                case .failed(let message):
                    ErrorStateView(message: message) { Task { await viewModel.load() } }
                case .empty:
                    EmptyStateView(
                        systemImage: "globe",
                        title: L10n["state.empty.home.title"],
                        message: L10n["state.empty.home.body"],
                        actionTitle: L10n["action.explore"],
                        action: { selectedTab = 1 }
                    )
                case .loaded:
                    popularSection
                    weatherSection
                    tripsSection
                    favoritesSection
                }

                quickNavigation
                BannerAdView()
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(L10n["home.title"])
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.map(destinationID: nil)) {
                    Image(systemName: "map").foregroundStyle(Color.brandPrimary)
                }
            }
        }
        .refreshable { await viewModel.load() }
        .task {
            viewModel.configure(with: container)
            await viewModel.load()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(format: L10n["home.greeting"], container.auth.displayName))
                .font(.tmTitle).foregroundStyle(Color.textPrimary)
            Text(L10n["home.subtitle"]).font(.tmBody).foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var popularSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: L10n["home.popular"], actionTitle: L10n["action.seeAll"]) {
                selectedTab = 1
            }
            if let hero = viewModel.popular.first {
                NavigationLink(value: AppRoute.destinationDetail(hero)) {
                    ZStack(alignment: .bottomLeading) {
                        RemoteImageView(url: hero.photoURLValue) {
                            PhotoPlaceholder(title: hero.name, systemImage: "globe.americas")
                        }
                        .frame(height: 210)
                        .clipped()

                        LinearGradient(
                            colors: [.clear, Color.brandPrimary.opacity(0.82)],
                            startPoint: .center,
                            endPoint: .bottom
                        )
                        .frame(height: 210)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(hero.name).font(.tmTitle).foregroundStyle(.white)
                            Text(hero.capital ?? hero.region)
                                .font(.tmCaption).foregroundStyle(.white.opacity(0.85))
                        }
                        .padding(18)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if viewModel.popular.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(viewModel.popular.dropFirst()) { destination in
                            NavigationLink(value: AppRoute.destinationDetail(destination)) {
                                DestinationCardView(destination: destination, compact: true)
                                    .frame(width: 190)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    @ViewBuilder
    private var weatherSection: some View {
        if let weather = viewModel.weather {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: L10n["home.weather"])
                WeatherCardView(weather: weather)
                if let destination = viewModel.weatherDestination {
                    Text(String(format: L10n["home.weather.location"], destination.name))
                        .font(.tmCaption).foregroundStyle(Color.textSecondary)
                }
            }
        } else if viewModel.isWeatherUnavailable {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: L10n["home.weather"])
                Text(L10n["weather.unavailable"])
                    .font(.tmBody).foregroundStyle(Color.textSecondary)
                    .tmCard()
            }
        }
    }

    private var tripsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: L10n["home.upcomingTrips"], actionTitle: L10n["action.seeAll"]) {
                selectedTab = 2
            }
            if viewModel.trips.isEmpty {
                EmptyStateView(
                    systemImage: "suitcase",
                    title: L10n["state.empty.trips"],
                    message: L10n["state.empty.trips.body"],
                    actionTitle: L10n["trip.create"],
                    action: { selectedTab = 2 }
                )
            } else {
                ForEach(viewModel.trips) { trip in
                    NavigationLink(value: AppRoute.tripDetail(trip)) {
                        TripRow(trip: trip)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: L10n["home.favorites"], actionTitle: L10n["action.seeAll"]) {
                selectedTab = 3
            }
            if viewModel.favorites.isEmpty {
                Text(L10n["state.empty.favorites"])
                    .font(.tmBody).foregroundStyle(Color.textSecondary)
                    .tmCard()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(viewModel.favorites) { favorite in
                            VStack(spacing: 6) {
                                RemoteImageView(url: nil) {
                                    PhotoPlaceholder(title: favorite.destinationName, systemImage: "heart.fill")
                                }
                                .frame(width: 64, height: 64)
                                .clipShape(Circle())
                                Text(favorite.destinationName)
                                    .font(.tmCaption).foregroundStyle(Color.textPrimary)
                                    .lineLimit(1)
                            }
                            .frame(width: 90)
                        }
                    }
                }
            }
        }
    }

    private var quickNavigation: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: L10n["home.quickActions"])
            HStack(spacing: 12) {
                Button { selectedTab = 1 } label: {
                    QuickAction(icon: "magnifyingglass", title: L10n["tab.explore"], isLink: true)
                }
                .buttonStyle(.plain)

                NavigationLink(value: AppRoute.createTrip(destinationID: nil)) {
                    QuickAction(icon: "plus.circle.fill", title: L10n["trip.create"], isLink: true)
                }
                .buttonStyle(.plain)

                NavigationLink(value: AppRoute.map(destinationID: nil)) {
                    QuickAction(icon: "map.fill", title: L10n["map.title"], isLink: true)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct TripRow: View {
    let trip: Trip

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "suitcase.fill")
                .font(.title3)
                .foregroundStyle(Color.brandSecondary)
                .frame(width: 44, height: 44)
                .background(Color.brandSecondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(trip.title).font(.tmHeadline).foregroundStyle(Color.textPrimary)
                Text("\(trip.startDate.formatted(date: .abbreviated, time: .omitted)) – \(trip.endDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.tmCaption).foregroundStyle(Color.textSecondary)
            }
            Spacer()
            Text(String(format: "%.0f %@", trip.budget, trip.currency))
                .font(.tmCaption).foregroundStyle(Color.brandPrimary)
        }
        .tmCard(padding: 12, radius: 16)
    }
}

private struct QuickAction: View {
    let icon: String
    let title: String
    var isLink: Bool = false

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(Color.brandSecondary)
            Text(title).font(.tmCaption).foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
