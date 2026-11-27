import Foundation

/// REST Countries integration with in-memory + disk caching.
/// No destination data is invented: every value comes from https://restcountries.com/v3.1/all.
@MainActor
final class CountriesService {
    static let shared = CountriesService()

    private let http: HTTPClient
    private let fileURL: URL
    private var memoryCache: [Destination]?
    private var cachedAt: Date?
    private let cacheDuration: TimeInterval = 7 * 24 * 60 * 60

    private static let popularCodes = ["FR", "IT", "JP", "MA", "AE", "TH", "ES", "US"]

    init(http: HTTPClient = .shared) {
        self.http = http
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.fileURL = caches.appendingPathComponent("tripmate-countries-v1.json")
    }

    func allCountries(forceRefresh: Bool = false) async throws -> [Destination] {
        if !forceRefresh, let memoryCache, let cachedAt,
           Date().timeIntervalSince(cachedAt) < cacheDuration {
            return memoryCache
        }

        if !forceRefresh, let disk = loadDiskCache(), Date().timeIntervalSince(disk.date) < cacheDuration {
            memoryCache = disk.countries
            cachedAt = disk.date
            return disk.countries
        }

        guard var components = URLComponents(string: AppConfig.countriesAPI) else {
            throw AppError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "fields", value: "name,capital,region,population,flags,cca2,latlng,currencies,languages")
        ]
        guard let url = components.url else { throw AppError.invalidURL }

        let dto = try await http.decoded([RESTCountry].self, from: url)
        let countries = dto.compactMap { $0.toDestination() }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        guard !countries.isEmpty else { throw AppError.noData }

        memoryCache = countries
        cachedAt = Date()
        saveDiskCache(countries)
        return countries
    }

    func popularDestinations() async throws -> [Destination] {
        let all = try await allCountries()
        let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        return Self.popularCodes.compactMap { byID[$0] }
    }

    func country(withID id: String) async throws -> Destination? {
        try await allCountries().first { $0.id == id }
    }

    func regions() async throws -> [String] {
        Array(Set(try await allCountries().map(\.region))).sorted()
    }

    func search(query: String, region: String?) async throws -> [Destination] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return try await allCountries().filter { country in
            let matchesRegion = region == nil || region == L10n["filter.allRegions"] || country.region == region
            guard matchesRegion else { return false }
            guard !needle.isEmpty else { return true }
            let haystack = [country.name, country.officialName, country.capital ?? "", country.id, country.region]
                .joined(separator: " ").lowercased()
            return haystack.contains(needle)
        }
    }

    func clearCache() {
        memoryCache = nil
        cachedAt = nil
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func loadDiskCache() -> (countries: [Destination], date: Date)? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        do {
            let wrapper = try JSONDecoder().decode(CacheWrapper.self, from: data)
            return (wrapper.countries, wrapper.date)
        } catch { return nil }
    }

    private func saveDiskCache(_ countries: [Destination]) {
        let wrapper = CacheWrapper(countries: countries, date: Date())
        guard let data = try? JSONEncoder().encode(wrapper) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

private struct CacheWrapper: Codable {
    let countries: [Destination]
    let date: Date
}

private struct RESTCountry: Decodable {
    let name: Name
    let capital: [String]?
    let region: String
    let population: Int
    let flags: Flags
    let cca2: String
    let latlng: [Double]?
    let currencies: [String: CurrencyDTO]?
    let languages: [String: String]?

    struct Name: Decodable { let common: String; let official: String }
    struct Flags: Decodable { let png: String; let alt: String? }
    struct CurrencyDTO: Decodable { let name: String; let symbol: String? }

    func toDestination() -> Destination? {
        guard !cca2.isEmpty, !name.common.isEmpty else { return nil }
        let coordinates = latlng ?? []
        let latitude = coordinates.count >= 2 ? coordinates[0] : nil
        let longitude = coordinates.count >= 2 ? coordinates[1] : nil
        let convertedCurrencies = (currencies ?? [:])
            .map { Destination.Currency(code: $0.key, name: $0.value.name, symbol: $0.value.symbol) }
            .sorted { $0.code < $1.code }
        return Destination(
            id: cca2,
            name: name.common,
            officialName: name.official,
            capital: capital?.first,
            region: region,
            population: population,
            flagURL: flags.png,
            flagAlt: flags.alt,
            latitude: latitude,
            longitude: longitude,
            currencies: convertedCurrencies,
            languages: languages?.values.sorted() ?? []
        )
    }
}
