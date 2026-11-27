# TripMate architecture

TripMate follows MVVM with a small, explicit dependency container. The code is organized so SwiftUI views contain no networking, validation or persistence logic.

## Layers

```
TripMate/App        TripMateApp, AppDelegate, AppContainer
TripMate/Models     Destination, Trip, Activity, UserModels, WeatherInfo, AppRoute
TripMate/Services   Auth, Firestore, network, preferences, ads, notifications, caches
TripMate/ViewModels @MainActor ObservableObject classes, one per screen/flow
TripMate/Views      SwiftUI screens and reusable components
TripMate/Resources  Localizable.strings (en/fr/ar), Assets.xcassets
```

### Models

Codable structs map directly to Firestore documents and API payloads:

- `Destination` — country data from REST Countries; computes a coordinates label and falls back to a localized string.
- `Trip` / `Activity` — trip metadata and dated itinerary items stored under `users/{uid}/trips`.
- `UserProfile`, `FavoriteDestination` — profile and favorites documents.
- `WeatherInfo` / `DailyForecast` — Open-Meteo response mapping; `WeatherCode.descriptionKey(_:)` maps WMO codes to `weather.*` localization keys.
- `AppRoute` — typed navigation destinations shared by all tab navigation stacks.
- `LoadState` — `idle / loading / loaded / empty(message) / failed(message)` used uniformly by view models.

### Services

- `AuthServing` / `AuthService` — Firebase Auth email/password, Google Sign-In, password reset, logout, auth-state listener. All calls are gated by `AppConfig.isFirebaseConfigured`.
- `FirestoreServing` / `FirestoreService` — profile, favorites, trips and activities CRUD under the signed-in user's document tree. Deleting a trip explicitly deletes its activities because Firestore does not cascade.
- `CountriesService` — REST Countries catalog with in-memory and 7-day disk cache; powers search, region filters and popular destinations. No hardcoded destination data.
- `WeatherService` — Open-Meteo forecast with a 15-minute per-coordinate memory cache.
- `DestinationPhotoService` — optional Wikipedia summary/thumbnail enrichment; failures degrade to placeholders.
- `HTTPClient` / `APIError` — single URLSession layer that decodes JSON and converts failures into localized errors.
- `ImageCache`, `NotificationService`, `AdService` — image memory cache, local trip notifications, interstitial ad lifecycle.
- `Preferences.swift`, `ThemeMode.swift`, `AppLanguage.swift` — UserDefaults-backed theme, language and notification settings; `LanguagePreferences` is static so non-UI code can localize too.

## Dependency injection

`AppContainer` is created once in `TripMateApp` with `@StateObject` and injected into the view hierarchy with `@EnvironmentObject`. It owns the concrete services, the preference observables and `AuthViewModel`, and forwards nested `objectWillChange` emissions so SwiftUI observes auth, theme, language and notification changes. The onboarding flow uses `OnboardingViewModel` locally inside `OnboardingView`. Screen view models (`HomeViewModel`, `ExploreViewModel`, `TripsViewModel`, `TripDetailViewModel`, `ItineraryViewModel`, `CreateTripViewModel`, `MapViewModel`, `FavoritesViewModel`, `ProfileViewModel`, `SettingsViewModel`, `DestinationDetailViewModel`) receive only the container or the specific services they need. Protocol types for auth and Firestore allow alternate implementations in tests without touching views.

## Model → service → view model → view flow

1. A view calls a view-model action (e.g. `search()`, `saveTrip()`).
2. The view model sets `LoadState.loading`, then awaits the relevant service on the main actor.
3. The service performs networking/Firestore work and returns models or throws `AppError`.
4. The view model converts errors with localized `L10n` strings into `.failed(message)` and the view renders loading, empty, error or loaded content with shared components (`LoadingStateView`, `EmptyStateView`, `ErrorStateView` in `DesignSystem.swift`).
5. Validation errors come from `Validation.swift` and are shown inline or in alerts.

## Routing and auth routing

`RootView` is the single routing authority:

1. Show `SplashView` for about 0.85 seconds while the app settles.
2. If Firebase is not configured → `ConfigurationRequiredView`.
3. Else if onboarding not completed (`@AppStorage`) → `OnboardingView`.
4. Else if `container.auth.isAuthenticated` → `MainTabView`.
5. Else → `AuthFlowView` (login → register).

`AuthViewModel` listens to `Auth.auth().addStateDidChangeListener`, so login/logout flips the root screen automatically. Inside the authenticated area, each of the five tabs has its own `NavigationStack`; `RouteNavigation` supplies `navigationDestination(for: AppRoute.self)` and `RouteDestination` maps a route to a detail screen (destination detail, create trip, trip detail, itinerary, map).

## Caching

| Data | Strategy | Invalidation |
| --- | --- | --- |
| Countries catalog | memory + JSON in Caches directory | 7 days, or `clearCache()` (used by retry/refresh) |
| Weather | memory keyed by `lat,lon` | 15 minutes |
| Wikipedia summaries | memory keyed by title | process lifetime |
| Remote images | `ImageCache` memory cache | process lifetime |
| Firestore snapshots | fetched on appear/refresh; no offline mirror implementation | pull/manual refresh |

The app is usable with partially failed external APIs: a failed weather request shows "Weather unavailable" while the rest of the home screen still loads.

## Localization and RTL

`L10n` is a custom subscript rather than generated Swift constants. It reads `LanguagePreferences.currentLanguage` (`en`, `fr`, `ar`), loads the matching `.lproj` bundle from `Bundle.main`, and looks up `Localizable.strings`. If a key is missing it returns a capitalized, de-dotted key so the UI stays readable during development; all 233 shared keys are present in the three files. `String(format:)` placeholders (`%@`, `%d`) are preserved in every translation.

`LanguageManager` is an `ObservableObject` published in `AppContainer`; changing it updates `LanguagePreferences`, and `RootView` applies `environment(\.layoutDirection, ...)` so Arabic swaps the whole interface to RTL immediately. SwiftUI's leading/trailing alignment and `Label` usage keep this working without mirrored storyboards.

## Themes

`ThemeMode` maps `.system`, `.light`, `.dark` to an optional `ColorScheme` applied by `RootView.preferredColorScheme`. Named color assets in `Assets.xcassets` are prefixed with `TM` (`TMAppBackground`, `TMSurface`, `TMTextPrimary`, `TMTextSecondary`, `TMDivider`) so Xcode's generated asset symbols cannot collide with the `Color` aliases in `DesignSystem.swift`. The background/text/divider assets provide any and dark values; brand colors (`TMPrimary`, `TMSecondary`, `TMAccent`) and status colors (`TMSuccess`, `TMDanger`) use a single sRGB value. `DesignSystem.swift` exposes stable `Color.surface`, `Color.brandPrimary`, etc. aliases plus reusable card/button/state components.

## Advertising placement

`AdService.start()` is called once from the SwiftUI root view; it starts Mobile Ads and preloads one interstitial. `showInterstitialIfReady()` is invoked only after meaningful user actions (for example after saving a trip or itinerary item), never on login, form entry or navigation. A banner unit ID is available for `BannerAdView` on list/detail screens. Ad failures are swallowed: the user journey continues unchanged, and a failed or dismissed ad triggers a background preload for next time. All IDs currently in the project are Google's official test IDs.

## Security rules

Every private document is under `users/{uid}`. `firebase/firestore.rules` requires `request.auth.uid == uid` for reads and writes of the profile, favorites, trips and nested activities. Favorites must be keyed by `destinationId`; trips require a non-empty title/destination and `endDate > startDate`; activities require a non-empty title. A final catch-all match denies every other path. Clients cannot query another user's data even if they know the UID, and no public collections exist.
