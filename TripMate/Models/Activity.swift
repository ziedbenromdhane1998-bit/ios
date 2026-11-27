import Foundation

enum ActivityCategory: String, CaseIterable, Identifiable {
    case sightseeing
    case food
    case transport
    case lodging
    case adventure
    case shopping
    case other

    var id: String { rawValue }

    var localizationKey: String { "activity.category.\(rawValue)" }
}

struct Activity: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var activityDescription: String
    var date: Date
    var time: String
    var location: String
    var category: String

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case activityDescription = "description"
        case date
        case time
        case location
        case category
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        activityDescription: String = "",
        date: Date,
        time: String,
        location: String = "",
        category: ActivityCategory = .sightseeing
    ) {
        self.id = id
        self.title = title
        self.activityDescription = activityDescription
        self.date = date
        self.time = time
        self.location = location
        self.category = category.rawValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        activityDescription = try container.decodeIfPresent(String.self, forKey: .activityDescription) ?? ""
        date = try container.decode(Date.self, forKey: .date)
        time = try container.decodeIfPresent(String.self, forKey: .time) ?? ""
        location = try container.decodeIfPresent(String.self, forKey: .location) ?? ""
        category = try container.decodeIfPresent(String.self, forKey: .category) ?? ActivityCategory.other.rawValue
    }

    var categoryValue: ActivityCategory {
        ActivityCategory(rawValue: category) ?? .other
    }
}
