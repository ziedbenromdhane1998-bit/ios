import Foundation

/// Open-Meteo integration. Responses are cached in memory for 15 minutes per coordinate.
@MainActor
final class WeatherService {
    static let shared = WeatherService()

    private let http: HTTPClient
    private var cache: [String: (weather: WeatherInfo, date: Date)] = [:]
    private let cacheDuration: TimeInterval = 15 * 60

    init(http: HTTPClient = .shared) { self.http = http }

    func weather(latitude: Double, longitude: Double) async throws -> WeatherInfo {
        let key = String(format: "%.4f,%.4f", latitude, longitude)
        if let hit = cache[key], Date().timeIntervalSince(hit.date) < cacheDuration {
            return hit.weather
        }

        guard var components = URLComponents(string: AppConfig.weatherAPI) else {
            throw AppError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "5")
        ]
        guard let url = components.url else { throw AppError.invalidURL }

        let response: OpenMeteoResponse = try await http.decoded(OpenMeteoResponse.self, from: url)
        let forecast: [DailyForecast] = response.daily.map { daily in
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            let count = min(daily.time.count, daily.weatherCode.count,
                            daily.temperature2mMax.count, daily.temperature2mMin.count)
            return (0..<count).compactMap { index in
                guard let date = formatter.date(from: daily.time[index]) else { return nil }
                return DailyForecast(
                    date: date,
                    maxTemperature: daily.temperature2mMax[index],
                    minTemperature: daily.temperature2mMin[index],
                    weatherCode: daily.weatherCode[index]
                )
            }
        } ?? []
        let info = WeatherInfo(
            temperature: response.current.temperature2m,
            apparentTemperature: response.current.apparentTemperature2m,
            humidity: response.current.relativeHumidity2m,
            windSpeed: response.current.windSpeed10m,
            precipitation: response.current.precipitation,
            isDay: response.current.isDay == 1,
            weatherCode: response.current.weatherCode,
            daily: forecast
        )
        cache[key] = (info, Date())
        return info
    }
}

private struct OpenMeteoResponse: Decodable {
    let current: Current
    let daily: Daily?

    struct Current: Decodable {
        let temperature2m: Double
        let relativeHumidity2m: Int
        let apparentTemperature2m: Double
        let isDay: Int
        let precipitation: Double
        let weatherCode: Int
        let windSpeed10m: Double
    }

    struct Daily: Decodable {
        let time: [String]
        let weatherCode: [Int]
        let temperature2mMax: [Double]
        let temperature2mMin: [Double]
    }
}
