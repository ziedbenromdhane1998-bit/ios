// L10N_KEYS: itinerary.title activity.add action.edit action.cancel action.save action.ok action.delete field.activityTitle field.date field.description field.time field.location activity.category activity.category.sightseeing activity.category.food activity.category.transport activity.category.lodging activity.category.adventure activity.category.shopping activity.category.other

import SwiftUI

struct ItineraryView: View {
    let container: AppContainer
    @StateObject private var viewModel: ItineraryViewModel
    @State private var showError = false

    init(container: AppContainer, trip: Trip) {
        self.container = container
        _viewModel = StateObject(wrappedValue: ItineraryViewModel(container: container, trip: trip))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                tripBanner
                switch viewModel.state {
                case .idle, .loading:
                    LoadingStateView(message: L10n["state.loading"])
                case .failed(let message):
                    ErrorStateView(message: message) {
                        Task { await viewModel.load() }
                    }
                case .empty(let message):
                    EmptyStateView(
                        systemImage: "calendar.badge.plus",
                        title: L10n["state.empty.activities"],
                        message: message,
                        actionTitle: L10n["activity.add"],
                        action: { viewModel.beginNewActivity() }
                    )
                case .loaded:
                    LazyVStack(spacing: 14) {
                        ForEach(Array(viewModel.groupedActivities.enumerated()), id: \.offset) { _, group in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(group.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                                    .font(.tmCaption)
                                    .foregroundStyle(Color.textSecondary)
                                ForEach(group.items) { activity in
                                    ActivityRow(activity: activity) {
                                        viewModel.edit(activity)
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            Task { await viewModel.delete(activity) }
                                        } label: {
                                            Label(L10n["action.delete"], systemImage: "trash.fill")
                                        }
                                        .tint(Color.danger)
                                    }
                                }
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
        .navigationTitle(L10n["itinerary.title"])
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.beginNewActivity()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.brandPrimary)
                }
            }
        }
        .refreshable { await viewModel.load() }
        .sheet(isPresented: $viewModel.isShowingEditor) {
            editorView
        }
        .onChange(of: viewModel.isShowingEditor) { _, isShowing in
            if !isShowing { viewModel.prepareNewActivity() }
        }
        .alert(L10n["state.error.title"], isPresented: $showError) {
            Button(L10n["action.ok"], role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onChange(of: viewModel.errorMessage) { _, newValue in
            showError = newValue != nil
        }
        .task { await viewModel.load() }
    }

    private var tripBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "suitcase.fill")
                .foregroundStyle(Color.brandSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.trip.title)
                    .font(.tmHeadline)
                    .foregroundStyle(Color.textPrimary)
                Text(viewModel.trip.destination)
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 4)
        }
        .tmCard(padding: 12, radius: 16)
    }

    private var editorView: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L10n["field.activityTitle"], text: $viewModel.title)
                    TextField(L10n["field.time"], text: $viewModel.time)
                        .keyboardType(.numbersAndPunctuation)
                    DatePicker(
                        L10n["field.date"],
                        selection: dateBinding,
                        in: tripDateRange,
                        displayedComponents: .date
                    )
                    Picker(L10n["activity.category"], selection: $viewModel.category) {
                        ForEach(ActivityCategory.allCases) { category in
                            Text(L10n[category.localizationKey]).tag(category)
                        }
                    }
                    TextField(L10n["field.location"], text: $viewModel.location)
                    TextField(L10n["field.description"], text: $viewModel.activityDescription, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    PrimaryButton(title: L10n["action.save"], isLoading: viewModel.isSaving) {
                        Task { await saveActivity() }
                    }
                    Button(L10n["action.cancel"], role: .cancel) {
                        viewModel.prepareNewActivity()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(viewModel.editingActivityID == nil ? L10n["activity.add"] : L10n["action.edit"])
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var tripDateRange: ClosedRange<Date> {
        let start = viewModel.trip.startDate
        let fallbackEnd = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        let end = max(viewModel.trip.endDate, fallbackEnd)
        return start...end
    }

    private var dateBinding: Binding<Date> {
        let range = tripDateRange
        return Binding(
            get: { viewModel.date },
            set: { newValue in
                viewModel.date = min(max(newValue, range.lowerBound), range.upperBound)
            }
        )
    }

    private func saveActivity() async {
        let succeeded = await viewModel.save()
        if succeeded {
            await MainActor.run { container.adService.showInterstitialIfReady() }
        }
    }
}

private struct ActivityRow: View {
    let activity: Activity
    let editAction: () -> Void

    var body: some View {
        Button(action: editAction) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "circle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.brandSecondary)
                    .padding(.top, 6)
                VStack(alignment: .leading, spacing: 4) {
                    Text(activity.title)
                        .font(.tmHeadline)
                        .foregroundStyle(Color.textPrimary)
                    HStack(spacing: 8) {
                        Text(activity.time)
                        Text("•")
                        Text(L10n[activity.categoryValue.localizationKey])
                    }
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
                    if !activity.activityDescription.isEmpty {
                        Text(activity.activityDescription)
                            .font(.tmBody)
                            .foregroundStyle(Color.textSecondary)
                            .lineLimit(2)
                    }
                    if !activity.location.isEmpty {
                        Label(activity.location, systemImage: "mappin.circle")
                            .font(.tmCaption)
                            .foregroundStyle(Color.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
            }
            .tmCard(padding: 12, radius: 16)
        }
        .buttonStyle(.plain)
    }
}
