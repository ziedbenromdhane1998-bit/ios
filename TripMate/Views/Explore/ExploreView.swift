import SwiftUI

struct ExploreView: View {
    @EnvironmentObject private var container: AppContainer
    @StateObject private var viewModel = ExploreViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                filterBar

                switch viewModel.state {
                case .idle, .loading:
                    LoadingStateView(message: L10n["state.loading.explore"])
                case .failed(let message):
                    ErrorStateView(message: message) {
                        Task { await viewModel.load() }
                    }
                case .empty(let message):
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: L10n["state.empty.explore"],
                        message: message,
                        actionTitle: L10n["action.retry"],
                        action: { Task { await viewModel.load(forceRefresh: true) } }
                    )
                case .loaded:
                    if viewModel.filtered.isEmpty {
                        EmptyStateView(
                            systemImage: "magnifyingglass",
                            title: L10n["explore.noResults"],
                            message: L10n["explore.noResults.body"],
                            actionTitle: L10n["action.clear"],
                            action: {
                                viewModel.query = ""
                                viewModel.selectedRegion = nil
                            }
                        )
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            ForEach(viewModel.filtered) { destination in
                                NavigationLink(value: AppRoute.destinationDetail(destination)) {
                                    DestinationCardView(destination: destination, compact: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(L10n["explore.title"])
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.map(destinationID: nil)) {
                    Image(systemName: "map").foregroundStyle(Color.brandPrimary)
                }
            }
        }
        .searchable(text: $viewModel.query, prompt: L10n["explore.searchPrompt"])
        .refreshable { await viewModel.load(forceRefresh: true) }
        .task {
            viewModel.configure(with: container)
            await viewModel.load()
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: L10n["filter.allRegions"], isSelected: viewModel.selectedRegion == nil) {
                    viewModel.selectedRegion = nil
                }
                ForEach(viewModel.regions, id: \.self) { region in
                    FilterChip(title: region, isSelected: viewModel.selectedRegion == region) {
                        viewModel.selectedRegion = region
                    }
                }
            }
        }
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.tmCaption)
                .foregroundStyle(isSelected ? .white : Color.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.brandPrimary : Color.surface)
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(isSelected ? Color.clear : Color.divider, lineWidth: 0.5)
                }
        }
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}
