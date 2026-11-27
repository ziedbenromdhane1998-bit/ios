// L10N_KEYS: trip.status trip.destination trip.dates trip.duration trip.budget trip.notes trip.itinerary trip.edit action.delete action.cancel action.ok trip.delete.confirmTitle trip.delete.confirmMessage

import SwiftUI

struct TripDetailView: View {
    let container: AppContainer
    @StateObject private var viewModel: TripDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showError = false
    @State private var tripToDelete = false

    init(container: AppContainer, trip: Trip) {
        self.container = container
        _viewModel = StateObject(wrappedValue: TripDetailViewModel(container: container, trip: trip))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                summaryCard
                actionGrid
                notesCard
                activitiesSection
                deleteButton

                BannerAdView()
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(viewModel.trip.title)
        .navigationBarTitleDisplayMode(.inline)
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
            isPresented: $tripToDelete
        ) {
            Button(L10n["action.delete"], role: .destructive) {
                Task { await deleteTrip() }
            }
            Button(L10n["action.cancel"], role: .cancel) {}
        } message: {
            Text(String(format: L10n["trip.delete.confirmMessage"], viewModel.trip.title))
        }
        .task { await viewModel.load() }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "suitcase.fill")
                    .font(.title2)
                    .foregroundStyle(Color.brandSecondary)
                Text(viewModel.trip.title)
                    .font(.tmTitle)
                    .foregroundStyle(Color.textPrimary)
                Spacer(minLength: 8)
                Text(L10n[viewModel.trip.statusKey])
                    .font(.tmCaption)
                    .foregroundStyle(Color.brandSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.brandSecondary.opacity(0.12))
                    .clipShape(Capsule())
            }

            Divider().background(Color.divider)

            DetailRow(
                label: L10n["trip.destination"],
                value: viewModel.trip.destination
            )
            DetailRow(
                label: L10n["trip.dates"],
                value: "\(viewModel.trip.startDate.formatted(date: .abbreviated, time: .omitted)) – \(viewModel.trip.endDate.formatted(date: .abbreviated, time: .omitted))"
            )
            DetailRow(label: L10n["trip.duration"], value: "\(viewModel.trip.durationDays)")
            DetailRow(
                label: L10n["trip.budget"],
                value: String(format: "%.2f %@", viewModel.trip.budget, viewModel.trip.currency)
            )
        }
        .tmCard()
    }

    private var actionGrid: some View {
        VStack(spacing: 12) {
            NavigationLink(value: AppRoute.itinerary(viewModel.trip)) {
                ActionRow(title: L10n["trip.itinerary"], systemImage: "calendar.badge.clock")
            }
            .buttonStyle(.plain)

            NavigationLink {
                CreateTripView(
                    container: container,
                    destinationID: viewModel.trip.destinationID,
                    trip: viewModel.trip
                )
            } label: {
                ActionRow(title: L10n["trip.edit"], systemImage: "square.and.pencil")
            }
            .buttonStyle(.plain)

            NavigationLink(value: AppRoute.map(destinationID: viewModel.trip.destinationID)) {
                ActionRow(title: L10n["map.title"], systemImage: "map")
            }
            .buttonStyle(.plain)
            .disabled(viewModel.trip.destinationID == nil)
        }
    }

    @ViewBuilder
    private var notesCard: some View {
        if !viewModel.trip.notes.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: L10n["trip.notes"])
                Text(viewModel.trip.notes)
                    .font(.tmBody)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .tmCard()
        }
    }

    @ViewBuilder
    private var activitiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: L10n["trip.itinerary"])
            switch viewModel.state {
            case .idle, .loading:
                LoadingStateView(message: L10n["state.loading"])
            case .failed(let message):
                ErrorStateView(message: message) {
                    Task { await viewModel.load() }
                }
            case .empty(let message):
                EmptyStateView(systemImage: "calendar", title: L10n["state.empty.activities"], message: message)
            case .loaded:
                ForEach(Array(viewModel.groupedActivities.enumerated()), id: \.offset) { _, group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                            .font(.tmCaption)
                            .foregroundStyle(Color.textSecondary)
                        ForEach(group.items) { activity in
                            ActivitySummaryRow(activity: activity)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        Task { await viewModel.deleteActivity(activity) }
                                    } label: {
                                        Label(L10n["action.delete"], systemImage: "trash.fill")
                                    }
                                    .tint(Color.danger)
                                }
                        }
                    }
                }
            }
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            tripToDelete = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash.fill")
                Text(L10n["action.delete"])
                    .font(.tmHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.danger.opacity(0.12))
            .foregroundStyle(Color.danger)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func deleteTrip() async {
        if await viewModel.deleteTrip() {
            dismiss()
        }
    }
}

private struct DetailRow: View {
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

private struct ActionRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(Color.brandSecondary)
                .frame(width: 28)
            Text(title)
                .font(.tmHeadline)
                .foregroundStyle(Color.textPrimary)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.tmCaption)
                .foregroundStyle(Color.textSecondary)
        }
        .tmCard(padding: 12, radius: 16)
    }
}

private struct ActivitySummaryRow: View {
    let activity: Activity

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.success)
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.tmBody)
                    .foregroundStyle(Color.textPrimary)
                HStack(spacing: 8) {
                    Text(activity.time)
                    Text("•")
                    Text(L10n[activity.categoryValue.localizationKey])
                    if !activity.location.isEmpty {
                        Text("•")
                        Text(activity.location)
                    }
                }
                .font(.tmCaption)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(2)
            }
            Spacer(minLength: 4)
        }
        .tmCard(padding: 12, radius: 14)
    }
}
