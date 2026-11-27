import Foundation

/// A destination is derived from the real REST Countries API. Optional photo/description fields
/// are filled by the Wikipedia summary service and are never presented as REST Countries data.
struct Destination: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let officialName: String
    let capital: String?
    let region: String
    let population: Int
    let flagURL: String
    let flagAlt: String?
    let latitude: Double?
    let longitude: Double?
    let currencies: [Currency]
    let languages: [String]
    var photoURL: String?
    var summary: String?

    struct Currency: Identifiable, Hashable, Codable {
        let code: String
        let name: String
        let symbol: String?
        var id: String { code }
    }

    var hasCoordinates: Bool { latitude != nil && longitude != nil }

    var coordinateLabel: String {
        guard let latitude, let longitude else { return L10n["destination.coordinates.unavailable"] }
        return String(format: "%.4f, %.4f", latitude, longitude)
    }

    var populationLabel: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: population)) ?? "\(population)"
    }

    var flagURLValue: URL? { URL(string: flagURL) }
    var photoURLValue: URL? { photoURL.flatMap(URL.init(string:)) }
}
