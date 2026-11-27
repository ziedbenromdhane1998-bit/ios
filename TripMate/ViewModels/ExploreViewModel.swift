import Foundation

@MainActor
final class ExploreViewModel: ObservableObject {
    @Published private(set) var countries: [Destination] = []
    @Published private(set) var regions: [String] = []
    @Published var query = ""
    @Published var selectedRegion: String? {
        didSet { Task { await enrichVisible() } }
    }
    @Published var state: LoadState = .idle

    var filtered: [Destination] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return countries.filter { destination in
            let matchesRegion = selectedRegion == nil || destination.region == selectedRegion
            guard matchesRegion else { return false }
            guard !needle.isEmpty else { return true }
            return [destination.name, destination.officialName, destination.capital ?? "", destination.id]
                .joined(separator: " ")
                .lowercased()
                .contains(needle)
        }
    }

    private var container: AppContainer!

    init() {}
    init(container: AppContainer) { self.container = container }
    func configure(with container: AppContainer) { self.container = container }

    func load(forceRefresh: Bool = false) async {
        state = .loading
        guard let container else {
            state = .failed(L10n["state.error.title"])
            return
        }
        do {
            let loaded = try await container.countriesService.allCountries(forceRefresh: forceRefresh)
            countries = loaded
            regions = Array(Set(loaded.map(\.region))).sorted()
            state = loaded.isEmpty ? .empty(L10n["state.empty.explore"]) : .loaded
            await enrichVisible()
        } catch {
            state = .failed(AppError.from(error).errorDescription ?? L10n["state.error.title"])
        }
    }

    /// Loads real Wikipedia photography only for the countries currently visible.
    private func enrichVisible() async {
        guard let container else { return }
        let candidates = Array(filtered.prefix(18))
        guard !candidates.isEmpty else { return }
        for candidate in candidates where candidate.photoURL == nil {
            guard let capital = candidate.capital,
                  let summary = try? await container.photoService.summary(for: capital),
                  let index = countries.firstIndex(where: { $0.id == candidate.id }) else { continue }
            countries[index].photoURL = summary.photoURL
            countries[index].summary = summary.text
        }
    }
}
