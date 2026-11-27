import SwiftUI
import GoogleMobileAds

/// Anchored banner using Google's official iOS test unit ID. It is placed at natural screen
/// bottoms and never covers a form action.
struct BannerAdView: UIViewRepresentable {
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AppConfig.bannerAdUnitID
        banner.rootViewController = UIApplication.shared.topViewController
        banner.delegate = context.coordinator
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, BannerViewDelegate {
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            bannerView.alpha = 0
            UIView.animate(withDuration: 0.35) { bannerView.alpha = 1 }
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            bannerView.isHidden = true
        }
    }
}
