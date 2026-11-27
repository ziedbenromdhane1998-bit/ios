import Foundation
import UIKit

/// Small in-memory image cache used by remote destination photography and avatars.
actor ImageCache {
    static let shared = ImageCache()

    private let cache = NSCache<NSString, UIImage>()
    private var inFlight: [String: Task<UIImage, Error>] = [:]

    func image(for url: URL) async throws -> UIImage {
        let key = url.absoluteString
        if let cached = cache.object(forKey: key as NSString) { return cached }
        if let task = inFlight[key] { return try await task.value }

        let task = Task<UIImage, Error> {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                throw AppError.invalidResponse
            }
            guard let image = UIImage(data: data) else { throw AppError.decoding }
            cache.setObject(image, forKey: key as NSString)
            return image
        }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        return try await task.value
    }
}
