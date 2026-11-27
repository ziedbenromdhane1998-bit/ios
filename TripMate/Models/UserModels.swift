import Foundation

struct FavoriteDestination: Identifiable, Codable, Hashable {
    var id: String { destinationID }
    var destinationID: String
    var destinationName: String
    var countryCode: String
    var savedAt: Date

    enum CodingKeys: String, CodingKey {
        case destinationId, destinationName, countryCode, savedAt
    }

    init(destinationID: String, destinationName: String, countryCode: String, savedAt: Date = Date()) {
        self.destinationID = destinationID
        self.destinationName = destinationName
        self.countryCode = countryCode
        self.savedAt = savedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        destinationID = try container.decodeIfPresent(String.self, forKey: .destinationId) ?? ""
        destinationName = try container.decodeIfPresent(String.self, forKey: .destinationName) ?? ""
        countryCode = try container.decodeIfPresent(String.self, forKey: .countryCode) ?? ""
        savedAt = try container.decodeIfPresent(Date.self, forKey: .savedAt) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(destinationID, forKey: .destinationId)
        try container.encode(destinationName, forKey: .destinationName)
        try container.encode(countryCode, forKey: .countryCode)
        try container.encode(savedAt, forKey: .savedAt)
    }
}

struct UserProfile: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var email: String
    var photoURL: String?
    var preferredLanguage: String
    var preferredTheme: String
    var createdAt: Date

    init(
        id: String,
        name: String,
        email: String,
        photoURL: String? = nil,
        preferredLanguage: String = AppLanguage.en.rawValue,
        preferredTheme: String = ThemeMode.system.rawValue,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.photoURL = photoURL
        self.preferredLanguage = preferredLanguage
        self.preferredTheme = preferredTheme
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        photoURL = try container.decodeIfPresent(String.self, forKey: .photoURL)
        preferredLanguage = try container.decodeIfPresent(String.self, forKey: .preferredLanguage) ?? "en"
        preferredTheme = try container.decodeIfPresent(String.self, forKey: .preferredTheme) ?? "system"
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    var photoURLValue: URL? { photoURL.flatMap(URL.init(string:)) }
}
