import Foundation

struct DestinationSummary {
    let photoURL: String?
    let text: String?
    let sourceURL: String?
}

/// Optional enrichment from Wikipedia REST summary. Used only when a capital has a page;
/// failures degrade gracefully to a designed placeholder and a "description unavailable" state.
@MainActor
final class DestinationPhotoService {
    static let shared = DestinationPhotoService()

    private let http: HTTPClient
    private var cache: [String: DestinationSummary] = [:]

    init(http: HTTPClient = .shared) { self.http = http }

    func summary(for title: String) async throws -> DestinationSummary {
        let key = title.lowercased()
        if let cached = cache[key] { return cached }

        guard let encoded = title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(AppConfig.wikipediaSummaryAPI)/\(encoded)") else {
            throw AppError.invalidURL
        }
        let response: SummaryResponse = try await http.decoded(SummaryResponse.self, from: url)
        let summary = DestinationSummary(
            photoURL: response.thumbnail?.source ?? response.originalimage?.source,
            text: response.extract,
            sourceURL: response.contentUrls?.desktop
        )
        cache[key] = summary
        return summary
    }
}

private struct SummaryResponse: Decodable {
    let thumbnail: Image?
    let originalimage: Image?
    let extract: String?
    let contentUrls: ContentURLs?

    struct Image: Decodable { let source: String }
    struct ContentURLs: Decodable { let desktop: String }
}
