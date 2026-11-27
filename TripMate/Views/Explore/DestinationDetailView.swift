// L10N_KEYS: destination.facts destination.notAvailable destination.capital destination.region destination.population destination.coordinates destination.currencies destination.languages destination.summary destination.createTrip map.viewOnMap

import SwiftUI

struct DestinationDetailView: View {
    let container: AppContainer
    @StateObject private var viewModel: DestinationDetailViewModel

    init(container: AppContainer, destination: Destination) {
        self.container = container
        _viewModel = StateObject(
            wrappedValue: DestinationDetailViewModel(container: container, destination: destination)
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                hero
                actionButtons
                loadState
                factsCard

                if let summary = viewModel.destination.summary, !summary.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: L10n["destination.summary"])
                        Text(summary)
                            .font(.tmBody)
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .tmCard()
                }

                weatherSection

                BannerAdView()
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(viewModel.destination.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                FavoriteButton(isFavorite: viewModel.isFavorite) {
                    Task { await viewModel.toggleFavorite() }
                }
            }
        }
        .refreshable { await viewModel.load() }
        .task { await viewModel.load() }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImageView(url: viewModel.destination.photoURLValue) {
                PhotoPlaceholder(title: viewModel.destination.name, systemImage: "globe.americas")
            }
            .frame(height: 280)
            .clipped()

            LinearGradient(
                colors: [.clear, Color.brandPrimary.opacity(0.85)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 280)

            VStack(alignment: .leading, spacing: 6) {
                if let flagURL = viewModel.destination.flagURLValue {
                    RemoteImageView(url: flagURL) {
                        Color.white.opacity(0.8)
                    }
                    .frame(width: 48, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.white.opacity(0.7), lineWidth: 0.5)
                    }
                }
                Text(viewModel.destination.name)
                    .font(.tmLargeTitle)
                    .foregroundStyle(.white)
                Text(viewModel.destination.capital ?? viewModel.destination.region)
                    .font(.tmBody)
                    .foregroundStyle(.white.opacity(0.88))
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            NavigationLink(value: AppRoute.createTrip(destinationID: viewModel.destination.id)) {
                SecondaryButton(title: L10n["destination.createTrip"], systemImage: "plus.circle.fill") {}
                    .allowsHitTesting(false)
            }
            .buttonStyle(.plain)

            NavigationLink(value: AppRoute.map(destinationID: viewModel.destination.id)) {
                SecondaryButton(title: L10n["map.viewOnMap"], systemImage: "map.fill") {}
                    .allowsHitTesting(false)
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.destination.hasCoordinates)
        }
    }

    @ViewBuilder
    private var loadState: some View {
        switch viewModel.state {
        case .idle, .loading:
            LoadingStateView(message: L10n["state.loading"])
        case .failed(let message):
            ErrorStateView(message: message) {
                Task { await viewModel.load() }
            }
        case .empty, .loaded:
            EmptyView()
        }
    }

    private var factsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: L10n["destination.facts"])
            FactRow(label: L10n["destination.capital"], value: viewModel.destination.capital ?? L10n["destination.notAvailable"])
            FactRow(label: L10n["destination.region"], value: viewModel.destination.region)
            FactRow(label: L10n["destination.population"], value: viewModel.destination.populationLabel)
            FactRow(label: L10n["destination.coordinates"], value: viewModel.destination.coordinateLabel)
            FactRow(label: L10n["destination.currencies"], value: currenciesLabel)
            FactRow(label: L10n["destination.languages"], value: languagesLabel)
        }
        .tmCard()
    }

    private var currenciesLabel: String {
        let values = viewModel.destination.currencies.map { currency -> String in
            let parts = [currency.code, currency.name].filter { !$0.isEmpty }
            return parts.joined(separator: " — ")
        }
        return values.isEmpty ? L10n["destination.notAvailable"] : values.joined(separator: ", ")
    }

    private var languagesLabel: String {
        let values = viewModel.destination.languages.filter { !$0.isEmpty }
        return values.isEmpty ? L10n["destination.notAvailable"] : values.joined(separator: ", ")
    }

    @ViewBuilder
    private var weatherSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: L10n["home.weather"])
            if viewModel.isLoadingWeather {
                LoadingStateView(message: L10n["state.loading"])
            } else if let weather = viewModel.weather {
                WeatherCardView(weather: weather, showForecast: true)
            } else {
                Text(L10n["weather.unavailable"])
                    .font(.tmBody)
                    .foregroundStyle(Color.textSecondary)
                    .tmCard()
            }
        }
    }
}

private struct FactRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.tmCaption)
                .foregroundStyle(Color.textSecondary)
            Spacer(minLength: 12)
            Text(value)
                .font(.tmBody)
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }
}
