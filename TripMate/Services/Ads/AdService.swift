import Foundation
import GoogleMobileAds
import UIKit

/// Preloads one interstitial and shows it only after meaningful actions (trip saved, itinerary
/// item saved). It never blocks login, forms or navigation.
@MainActor
final class AdService: NSObject, FullScreenContentDelegate, ObservableObject {
    @Published private(set) var isInterstitialReady = false
    private var interstitial: InterstitialAd?

    func start() {
        MobileAds.shared.start()
        preload()
    }

    func preload() {
        Task { @MainActor in
            do {
                let ad = try await InterstitialAd.load(
                    with: AppConfig.interstitialAdUnitID,
                    request: Request()
                )
                ad.fullScreenContentDelegate = self
                interstitial = ad
                isInterstitialReady = true
            } catch {
                isInterstitialReady = false
            }
        }
    }

    /// Returns true when an ad was actually presented.
    func showInterstitialIfReady() -> Bool {
        guard let interstitial else {
            preload()
            return false
        }
        guard let controller = UIApplication.shared.topViewController else {
            return false
        }
        do {
            try interstitial.canPresent(from: controller)
        } catch {
            preload()
            return false
        }
        interstitial.present(from: controller)
        return true
    }

    func adDidRecordImpression(_ ad: FullScreenPresentingAd) {}

    func adDidRecordClick(_ ad: FullScreenPresentingAd) {}

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in
            self.interstitial = nil
            self.isInterstitialReady = false
            self.preload()
        }
    }

    func adWillDismissFullScreenContent(_ ad: FullScreenPresentingAd) {}

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in
            self.interstitial = nil
            self.isInterstitialReady = false
            self.preload()
        }
    }
}
