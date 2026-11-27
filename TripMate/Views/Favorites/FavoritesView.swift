// L10N_KEYS: favorites.title action.ok

import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject private var container: AppContainer
    @StateObject private var viewModel = FavoritesViewModel()
    @State private var showError = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                switch viewModel.state {
                case .idle, .loading:
                    LoadingStateView(message: L10n["state.loading"])
                case .failed(let message):
                    ErrorStateView(message: message) {
                        Task { await viewModel.load() }
                    }
                case .empty(let message):
                    EmptyStateView(
                        systemImage: "heart.slash",
                        title: L10n["state.empty.favorites"],
                        message: message
                    )
                case .loaded:
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.favorites) { favorite in
                            FavoritesRow(
                                favorite: favorite,
                                destination: viewModel.destinations[favorite.destinationID]
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await viewModel.remove(favorite) }
                                } label: {
                                    Label(L10n["action.removeFavorite"], systemImage: "heart.slash.fill")
                                }
                                .tint(Color.danger)
                            }
                        }

                        BannerAdView()
                            .frame(height: 50)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(L10n["favorites.title"])
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.map(destinationID: nil)) {
                    Image(systemName: "map")
                        .foregroundStyle(Color.brandPrimary)
                }
            }
        }
        .refreshable { await viewModel.load() }
        .alert(L10n["state.error.title"], isPresented: $showError) {
            Button(L10n["action.ok"], role: .cancel) {}
        } message: {
            Text(viewModel.state.errorMessage ?? "")
        }
        .onChange(of: viewModel.state.errorMessage) { _, newValue in
            showError = newValue != nil
        }
        .task {
            viewModel.configure(with: container)
            await viewModel.load()
        }
    }
}

private struct FavoritesRow: View {
    let favorite: FavoriteDestination
    let destination: Destination?

    var body: some View {
        Group {
            if let destination {
                NavigationLink(value: AppRoute.destinationDetail(destination)) {
                    DestinationCardView(destination: destination, compact: true)
                }
                .buttonStyle(.plain)
            } else {
                rowContent(
                    title: favorite.destinationName,
                    subtitle: favorite.countryCode,
                    photoURL: nil
                )
            }
        }
    }

    @ViewBuilder
    private func rowContent(title: String, subtitle: String, photoURL: URL?) -> some View {
        HStack(spacing: 14) {
            RemoteImageView(url: photoURL) {
                PhotoPlaceholder(title: title, systemImage: "heart.fill")
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.tmHeadline)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.tmCaption)
                .foregroundStyle(Color.textSecondary)
        }
        .tmCard(padding: 12, radius: 16)
    }
}
