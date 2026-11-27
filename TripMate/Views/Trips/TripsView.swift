// L10N_KEYS: trips.title action.delete action.cancel action.ok trip.delete.confirmTitle trip.delete.confirmMessage

import SwiftUI

struct TripsView: View {
    @EnvironmentObject private var container: AppContainer
    @StateObject private var viewModel = TripsViewModel()
    @State private var showError = false
    @State private var tripToDelete: Trip?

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
                        systemImage: "suitcase",
                        title: L10n["state.empty.trips"],
                        message: message
                    )
                case .loaded:
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.trips) { trip in
                            NavigationLink(value: AppRoute.tripDetail(trip)) {
                                TripCardView(trip: trip)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    tripToDelete = trip
                                } label: {
                                    Label(L10n["action.delete"], systemImage: "trash.fill")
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
        .navigationTitle(L10n["trips.title"])
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.createTrip(destinationID: nil)) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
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
        .confirmationDialog(
            L10n["trip.delete.confirmTitle"],
            isPresented: Binding(
                get: { tripToDelete != nil },
                set: { presented in if !presented { tripToDelete = nil } }
            ),
            presenting: tripToDelete
        ) { trip in
            Button(L10n["action.delete"], role: .destructive) {
                Task { await viewModel.delete(trip) }
            }
            Button(L10n["action.cancel"], role: .cancel) {}
        } message: { trip in
            Text(String(format: L10n["trip.delete.confirmMessage"], trip.title))
        }
        .task {
            viewModel.configure(with: container)
            await viewModel.load()
        }
    }
}

private struct TripCardView: View {
    let trip: Trip

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: "suitcase.fill")
                    .font(.title3)
                    .foregroundStyle(Color.brandSecondary)
                    .frame(width: 44, height: 44)
                    .background(Color.brandSecondary.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text(trip.title)
                        .font(.tmHeadline)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                    Text(trip.destination)
                        .font(.tmCaption)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(L10n[trip.statusKey])
                    .font(.tmCaption)
                    .foregroundStyle(Color.brandSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.brandSecondary.opacity(0.12))
                    .clipShape(Capsule())
            }

            HStack {
                Text("\(trip.startDate.formatted(date: .abbreviated, time: .omitted)) – \(trip.endDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
                Spacer(minLength: 8)
                Text(String(format: "%.0f %@", trip.budget, trip.currency))
                    .font(.tmCaption)
                    .foregroundStyle(Color.brandPrimary)
            }
        }
        .tmCard(padding: 12, radius: 16)
    }
}
