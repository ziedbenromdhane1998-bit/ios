import Foundation

/// Non-secret, app-wide configuration.
/// Firebase credentials are intentionally NOT stored here: they live in GoogleService-Info.plist.
enum AppConfig {
    /// Official Google test banner unit ID supplied for this project.
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2934735716"
    /// Official Google test interstitial unit ID supplied for this project.
    static let interstitialAdUnitID = "ca-app-pub-3940256099942544/4411468910"
    /// Sample AdMob app ID from Google's quick-start guide. Replace with your own app ID for release.
    static let sampleAdMobAppID = "ca-app-pub-3940256099942544~1458002511"

    static let countriesAPI = "https://restcountries.com/v3.1/all"
    static let weatherAPI = "https://api.open-meteo.com/v1/forecast"
    static let wikipediaSummaryAPI = "https://en.wikipedia.org/api/rest_v1/page/summary"

    private static let configuredKeys = ["API_KEY", "PROJECT_ID", "GOOGLE_APP_ID", "CLIENT_ID"]

    /// Returns true only when a real Firebase plist has been added to the bundle.
    /// Placeholder values from the bundled template make this false, so the app shows setup
    /// instructions instead of crashing with a Firebase configuration exception.
    static var isFirebaseConfigured: Bool {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path) as? [String: Any] else { return false }
        for key in configuredKeys {
            guard let value = plist[key] as? String, !value.isEmpty else { return false }
            if value.contains("REPLACE") || value.contains("YOUR_") { return false }
        }
        return true
    }

    /// The reversed client ID used as a URL scheme by Google Sign-In.
    static var googleReversedClientID: String? {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path) as? [String: Any],
              let clientID = plist["CLIENT_ID"] as? String,
              !clientID.contains("REPLACE") else { return nil }
        return clientID.split(separator: ".").reversed().joined(separator: ".")
    }
}
