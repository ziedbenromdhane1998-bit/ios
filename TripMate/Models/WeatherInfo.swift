import Foundation

struct WeatherInfo: Identifiable, Hashable {
    let id = "current"
    let temperature: Double
    let apparentTemperature: Double
    let humidity: Int
    let windSpeed: Double
    let precipitation: Double
    let isDay: Bool
    let weatherCode: Int
    let daily: [DailyForecast]

    var conditionKey: String { WeatherCode.descriptionKey(weatherCode) }

    var temperatureLabel: String { String(format: "%.0f°", temperature) }
    var apparentLabel: String { String(format: "%.0f°", apparentTemperature) }
    var windLabel: String { String(format: "%.1f km/h", windSpeed) }
    var humidityLabel: String { "\(humidity)%" }
}

struct DailyForecast: Identifiable, Hashable {
    let date: Date
    let maxTemperature: Double
    let minTemperature: Double
    let weatherCode: Int

    var id: Date { date }
    var conditionKey: String { WeatherCode.descriptionKey(weatherCode) }
    var temperatureRange: String {
        String(format: "%.0f° / %.0f°", maxTemperature, minTemperature)
    }
}

enum WeatherCode {
    /// Maps WMO weather interpretation codes to localization keys.
    static func descriptionKey(_ code: Int) -> String {
        switch code {
        case 0: return "weather.clear"
        case 1, 2: return "weather.partlyCloudy"
        case 3: return "weather.overcast"
        case 45, 48: return "weather.fog"
        case 51, 53, 55, 56, 57: return "weather.drizzle"
        case 61, 63, 65, 66, 67: return "weather.rain"
        case 71, 73, 75, 77, 85, 86: return "weather.snow"
        case 80, 81, 82: return "weather.showers"
        case 95: return "weather.thunderstorm"
        case 96, 99: return "weather.thunderstormHail"
        default: return "weather.unknown"
        }
    }
}
