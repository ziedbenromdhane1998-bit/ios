import Foundation

struct OnboardingPage: Identifiable {
    let id = UUID()
    let imageURL: String
    let titleKey: String
    let bodyKey: String
    let symbol: String
}

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var page = 0

    /// Remote travel photography from Unsplash. These are illustrative photos, not API data.
    let pages: [OnboardingPage] = [
        OnboardingPage(
            imageURL: "https://images.unsplash.com/photo-1502602898657-3e91760cbb34?w=1200&q=80",
            titleKey: "onboarding.1.title",
            bodyKey: "onboarding.1.body",
            symbol: "globe.americas.fill"
        ),
        OnboardingPage(
            imageURL: "https://images.unsplash.com/photo-1493976040374-85c8e12f0c0e?w=1200&q=80",
            titleKey: "onboarding.2.title",
            bodyKey: "onboarding.2.body",
            symbol: "sparkles"
        ),
        OnboardingPage(
            imageURL: "https://images.unsplash.com/photo-1527631746610-bca00a040d60?w=1200&q=80",
            titleKey: "onboarding.3.title",
            bodyKey: "onboarding.3.body",
            symbol: "map.fill"
        )
    ]
}
