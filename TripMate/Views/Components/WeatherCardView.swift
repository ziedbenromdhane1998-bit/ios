import SwiftUI

struct WeatherCardView: View {
    let weather: WeatherInfo
    var showForecast: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n["weather.current"]).font(.tmCaption).foregroundStyle(Color.textSecondary)
                    Text(weather.temperatureLabel).font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.textPrimary)
                    Text(L10n[weather.conditionKey]).font(.tmBody).foregroundStyle(Color.brandSecondary)
                }
                Spacer()
                Image(systemName: weather.isDay ? "sun.max.fill" : "moon.stars.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(weather.isDay ? Color.brandAccent : Color.brandPrimary)
            }

            HStack(spacing: 8) {
                WeatherMetric(title: L10n["weather.feelsLike"], value: weather.apparentLabel, icon: "thermometer")
                WeatherMetric(title: L10n["weather.humidity"], value: weather.humidityLabel, icon: "drop.fill")
                WeatherMetric(title: L10n["weather.wind"], value: weather.windLabel, icon: "wind")
            }

            if showForecast && !weather.daily.isEmpty {
                Divider().background(Color.divider)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(weather.daily) { day in
                            VStack(spacing: 6) {
                                Text(day.date, format: .dateTime.weekday(.abbreviated))
                                    .font(.tmCaption)
                                    .foregroundStyle(Color.textSecondary)
                                Image(systemName: day.weatherCode <= 3 ? "cloud.sun.fill" : "cloud.rain.fill")
                                    .foregroundStyle(Color.brandSecondary)
                                Text(day.temperatureRange).font(.tmCaption).foregroundStyle(Color.textPrimary)
                            }
                            .frame(minWidth: 82)
                        }
                    }
                }
            }
        }
        .tmCard()
    }
}

private struct WeatherMetric: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(Color.brandSecondary)
            Text(value).font(.tmCaption).foregroundStyle(Color.textPrimary).lineLimit(1)
            Text(title).font(.tmCaption).foregroundStyle(Color.textSecondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.brandSecondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
