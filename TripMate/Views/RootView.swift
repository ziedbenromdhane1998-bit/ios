import SwiftUI

struct RootView: View {
    @EnvironmentObject private var container: AppContainer
    @AppStorage(PreferenceKey.onboarding) private var onboardingCompleted = false
    @State private var showSplash = true

    var body: some View {
        Group {
            if showSplash {
                SplashView()
            } else {
                routedContent
            }
        }
        .environment(\.layoutDirection, container.languageManager.language.layoutDirection)
        .preferredColorScheme(container.themePreferences.mode.colorScheme)
        .animation(.easeInOut(duration: 0.3), value: container.auth.isAuthenticated)
        .task {
            guard showSplash else { return }
            try? await Task.sleep(nanoseconds: 850_000_000)
            withAnimation(.easeOut(duration: 0.35)) { showSplash = false }
        }
    }

    @ViewBuilder
    private var routedContent: some View {
        if !AppConfig.isFirebaseConfigured {
            ConfigurationRequiredView()
        } else if !onboardingCompleted {
            OnboardingView(onComplete: { onboardingCompleted = true })
        } else if container.auth.isAuthenticated {
            MainTabView()
        } else {
            AuthFlowView()
        }
    }
}
