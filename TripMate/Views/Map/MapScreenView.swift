// L10N_KEYS: destination.capital destination.coordinates

import SwiftUI
import MapKit

struct MapScreenView: View {
    let container: AppContainer
    let initialSelectionID: String?
    @StateObject private var viewModel: MapViewModel
    @State private var selectedRegion: String?

    init(container: AppContainer, initialSelectionID: String?) {
        self.container = container
        self.initialSelectionID = initialSelectionID
        _viewModel = StateObject(wrappedValue: MapViewModel(container: container))
    }

    var body: some View {
        VStack(spacing: 0) {
            filterBar

            ZStack(alignment: .bottom) {
                MKMapViewRepresentable(
                    destinations: displayedDestinations,
                    region: viewModel.initialRegion,
                    selectedDestinationID: $viewModel.selectedDestinationID
                ) { destinationID in
                    viewModel.selectedDestinationID = destinationID
                }

                VStack(spacing: 10) {
                    stateOverlay
                    if !displayedDestinations.isEmpty {
                        selectionStrip
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 12)
            }
        }
        .background(Color.appBackground)
        .navigationTitle(L10n["map.title"])
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: L10n["explore.searchPrompt"])
        .refreshable { await viewModel.load() }
        .sheet(item: selectedDestinationBinding) { destination in
            DestinationMapSheet(container: container, destination: destination)
        }
        .task {
            viewModel.configure(with: container)
            viewModel.selectedDestinationID = initialSelectionID
            await viewModel.load()
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                MapFilterChip(
                    title: L10n["filter.allRegions"],
                    isSelected: selectedRegion == nil
                ) {
                    selectedRegion = nil
                }
                ForEach(mapRegions, id: \.self) { region in
                    MapFilterChip(title: region, isSelected: selectedRegion == region) {
                        selectedRegion = region
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
        .background(Color.appBackground)
    }

    private var mapRegions: [String] {
        Array(Set(viewModel.destinations.map(\.region))).sorted()
    }

    private var displayedDestinations: [Destination] {
        guard let selectedRegion else { return viewModel.visibleDestinations }
        return viewModel.visibleDestinations.filter { $0.region == selectedRegion }
    }

    private var selectedDestinationBinding: Binding<Destination?> {
        Binding(
            get: { viewModel.selectedDestination },
            set: { newDestination in
                if newDestination == nil { viewModel.selectedDestinationID = nil }
            }
        )
    }

    @ViewBuilder
    private var stateOverlay: some View {
        switch viewModel.state {
        case .idle, .loading:
            LoadingStateView(message: L10n["state.loading.explore"])
                .tmCard()
        case .failed(let message):
            ErrorStateView(message: message) {
                Task { await viewModel.load() }
            }
        case .empty(let message):
            EmptyStateView(
                systemImage: "magnifyingglass",
                title: L10n["explore.noResults"],
                message: message,
                actionTitle: L10n["action.retry"],
                action: { Task { await viewModel.load() } }
            )
        case .loaded:
            if displayedDestinations.isEmpty {
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: L10n["explore.noResults"],
                    message: L10n["explore.noResults.body"],
                    actionTitle: L10n["action.clear"],
                    action: {
                        viewModel.query = ""
                        selectedRegion = nil
                        viewModel.selectedDestinationID = nil
                    }
                )
            } else {
                EmptyView()
            }
        }
    }

    private var selectionStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(displayedDestinations) { destination in
                    Button {
                        viewModel.selectedDestinationID = destination.id
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "mappin.circle.fill")
                                .foregroundStyle(Color.brandSecondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(destination.name)
                                    .font(.tmCaption)
                                    .foregroundStyle(Color.textPrimary)
                                    .lineLimit(1)
                                Text(destination.capital ?? destination.region)
                                    .font(.tmCaption)
                                    .foregroundStyle(Color.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.surface)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule()
                                .stroke(viewModel.selectedDestinationID == destination.id ? Color.brandPrimary : Color.divider, lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct MapFilterChip: View {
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

private struct DestinationMapSheet: View {
    let container: AppContainer
    let destination: Destination

    var body: some View {
        // Sheets do not inherit the presenting stack, so supply one for the detail push.
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    RemoteImageView(url: destination.photoURLValue) {
                        PhotoPlaceholder(title: destination.name, systemImage: "globe.americas")
                    }
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Text(destination.name)
                        .font(.tmTitle)
                        .foregroundStyle(Color.textPrimary)
                    Text(destination.region)
                        .font(.tmBody)
                        .foregroundStyle(Color.textSecondary)

                    if let capital = destination.capital {
                        Text("\(L10n["destination.capital"]): \(capital)")
                            .font(.tmBody)
                            .foregroundStyle(Color.textPrimary)
                    }
                    Text("\(L10n["destination.coordinates"]): \(destination.coordinateLabel)")
                        .font(.tmBody)
                        .foregroundStyle(Color.textPrimary)

                    NavigationLink {
                        DestinationDetailView(container: container, destination: destination)
                    } label: {
                        HStack {
                            Text(L10n["action.seeAll"])
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.tmHeadline)
                        .foregroundStyle(Color.brandPrimary)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)

                    BannerAdView()
                        .frame(height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding()
            }
            .background(Color.appBackground)
        }
    }
}

// MARK: - MapKit bridge

private struct MKMapViewRepresentable: UIViewRepresentable {
    let destinations: [Destination]
    let region: MKCoordinateRegion
    @Binding var selectedDestinationID: String?
    let onSelect: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.setRegion(region, animated: false)
        context.coordinator.lastRegion = region
        context.coordinator.onSelect = onSelect
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        context.coordinator.onSelect = onSelect

        let validDestinations = destinations.filter { $0.latitude != nil && $0.longitude != nil }
        let currentAnnotations = mapView.annotations.compactMap { $0 as? DestinationMapAnnotation }
        let validIDs = Set(validDestinations.map(\.id))

        let stale = currentAnnotations.filter { !validIDs.contains($0.destinationID) }
        if !stale.isEmpty { mapView.removeAnnotations(stale) }

        let existingIDs = Set(mapView.annotations.compactMap { ($0 as? DestinationMapAnnotation)?.destinationID })
        let fresh = validDestinations
            .filter { !existingIDs.contains($0.id) }
            .map { DestinationMapAnnotation(destination: $0) }
        if !fresh.isEmpty { mapView.addAnnotations(fresh) }

        if let lastRegion = context.coordinator.lastRegion, tripmateRegionsDiffer(lastRegion, region) {
            mapView.setRegion(region, animated: true)
            context.coordinator.lastRegion = region
        }

        guard let selectedID = selectedDestinationID,
              let selected = validDestinations.first(where: { $0.id == selectedID }),
              let latitude = selected.latitude,
              let longitude = selected.longitude else { return }

        let annotation = (mapView.annotations.compactMap { $0 as? DestinationMapAnnotation })
            .first { $0.destinationID == selectedID }
        if let annotation,
           !mapView.selectedAnnotations.contains(where: {
               ($0 as? DestinationMapAnnotation)?.destinationID == selectedID
           }) {
            mapView.selectAnnotation(annotation, animated: true)
        }

        let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let currentCenter = mapView.region.center
        if abs(currentCenter.latitude - latitude) > 0.001 || abs(currentCenter.longitude - longitude) > 0.001 {
            mapView.setCenter(center, animated: true)
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var onSelect: ((String) -> Void)?
        var lastRegion: MKCoordinateRegion?

        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            guard let annotation = view.annotation as? DestinationMapAnnotation else { return }
            onSelect?(annotation.destinationID)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let destinationAnnotation = annotation as? DestinationMapAnnotation else { return nil }
            let identifier = "TripMateDestinationPin"
            let annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
                ?? MKMarkerAnnotationView(annotation: destinationAnnotation, reuseIdentifier: identifier)
            annotationView.annotation = destinationAnnotation
            annotationView.markerTintColor = UIColor(named: "Secondary") ?? .systemTeal
            annotationView.canShowCallout = true
            return annotationView
        }
    }
}

private final class DestinationMapAnnotation: MKPointAnnotation {
    let destinationID: String

    init(destination: Destination) {
        self.destinationID = destination.id
        super.init()
        guard let latitude = destination.latitude, let longitude = destination.longitude else { return }
        coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        title = destination.name
        subtitle = destination.capital ?? destination.region
    }
}

private func tripmateRegionsDiffer(_ lhs: MKCoordinateRegion, _ rhs: MKCoordinateRegion) -> Bool {
    abs(lhs.center.latitude - rhs.center.latitude) > 0.0001
        || abs(lhs.center.longitude - rhs.center.longitude) > 0.0001
        || abs(lhs.span.latitudeDelta - rhs.span.latitudeDelta) > 0.0001
        || abs(lhs.span.longitudeDelta - rhs.span.longitudeDelta) > 0.0001
}
