import Foundation

struct Trip: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var destination: String
    var destinationID: String?
    var startDate: Date
    var endDate: Date
    var budget: Double
    var currency: String
    var notes: String
    var status: String
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        title: String,
        destination: String,
        destinationID: String? = nil,
        startDate: Date,
        endDate: Date,
        budget: Double,
        currency: String,
        notes: String = "",
        status: String = "planned",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.destination = destination
        self.destinationID = destinationID
        self.startDate = startDate
        self.endDate = endDate
        self.budget = budget
        self.currency = currency
        self.notes = notes
        self.status = status
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        destination = try container.decodeIfPresent(String.self, forKey: .destination) ?? ""
        destinationID = try container.decodeIfPresent(String.self, forKey: .destinationID)
        startDate = try container.decode(Date.self, forKey: .startDate)
        endDate = try container.decode(Date.self, forKey: .endDate)
        budget = try container.decodeIfPresent(Double.self, forKey: .budget) ?? 0
        currency = try container.decodeIfPresent(String.self, forKey: .currency) ?? "USD"
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "planned"
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    var durationDays: Int {
        let difference = Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
        return max(1, difference + 1)
    }

    var statusKey: String {
        switch status.lowercased() {
        case "completed": return "trip.status.completed"
        case "active": return "trip.status.active"
        default: return "trip.status.planned"
        }
    }
}
