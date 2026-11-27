// L10N_KEYS: trip.edit field.tripTitle field.destination field.startDate field.endDate field.budget field.currency field.notes action.save action.ok

import SwiftUI

struct CreateTripView: View {
    let container: AppContainer
    let destinationID: String?
    @StateObject private var viewModel: CreateTripViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showError = false

    private let currencies = ["USD", "EUR", "MAD", "GBP", "JPY", "AED", "THB"]

    init(container: AppContainer, destinationID: String?, trip: Trip?) {
        self.container = container
        self.destinationID = destinationID
        _viewModel = StateObject(
            wrappedValue: CreateTripViewModel(container: container, destination: nil, trip: trip)
        )
    }

    var body: some View {
        Form {
            Section {
                TextField(L10n["field.tripTitle"], text: $viewModel.title)
                    .textContentType(.none)
                TextField(L10n["field.destination"], text: $viewModel.destination)
                    .textContentType(.none)
                Picker(L10n["field.currency"], selection: $viewModel.currency) {
                    ForEach(currencies, id: \.self) { code in
                        Text(code).tag(code)
                    }
                }
                .pickerStyle(.menu)
                TextField(L10n["field.budget"], text: $viewModel.budget)
                    .keyboardType(.decimalPad)
            }

            Section {
                DatePicker(L10n["field.startDate"], selection: $viewModel.startDate, displayedComponents: .date)
                    .onChange(of: viewModel.startDate) { _, newStart in
                        if viewModel.endDate <= newStart {
                            viewModel.endDate = Calendar.current.date(byAdding: .day, value: 1, to: newStart) ?? newStart
                        }
                    }
                DatePicker(
                    L10n["field.endDate"],
                    selection: $viewModel.endDate,
                    in: viewModel.startDate...,
                    displayedComponents: .date
                )
            }

            Section {
                TextField(L10n["field.notes"], text: $viewModel.notes, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section {
                PrimaryButton(title: L10n["action.save"], isLoading: viewModel.isSaving) {
                    Task { await saveTrip() }
                }

                BannerAdView()
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .navigationTitle(viewModel.isEditing ? L10n["trip.edit"] : L10n["trip.create"])
        .navigationBarTitleDisplayMode(.inline)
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
        .task {
            guard !viewModel.isEditing, let destinationID else { return }
            viewModel.destinationID = destinationID
            if let destination = try? await container.countriesService.country(withID: destinationID),
               viewModel.destination.isEmpty {
                viewModel.destination = destination.name
                viewModel.destinationID = destination.id
            }
        }
    }

    private func saveTrip() async {
        let wasEditing = viewModel.isEditing
        let saved = await viewModel.save()
        guard saved != nil else { return }
        if !wasEditing {
            await MainActor.run { container.adService.showInterstitialIfReady() }
        }
        dismiss()
    }
}
