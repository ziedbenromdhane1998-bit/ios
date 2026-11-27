# TripMate testing guide

An XCTest target (`TripMateTests`) is bundled with offline-safe validation, model, advertising-ID and localization fallback tests, but the project was **not compiled in the environment where it was generated** (no Xcode/macOS toolchain available). Run `⌘U` in Xcode after adding credentials, then use this manual matrix on a simulator or device before presenting or shipping.

## Environment checklist

- Xcode 16+, iOS 17+ simulator or a provisioned device with network access.
- Real `GoogleService-Info.plist` in the app target for all Firebase/Google checks.
- Firestore rules and indexes deployed to the same project as the plist.
- AdMob test IDs in `AppConfig.swift` and `Info.plist` (no production IDs during testing).
- Run **⌘U** and confirm the offline-safe XCTest cases pass with placeholder configuration.

## Manual test matrix by screen

| Screen | Actions to verify | Expected result |
| --- | --- | --- |
| Splash | Launch the app and watch the first second | Branded splash appears briefly (about 0.85 s), then routes to setup, onboarding, auth or tabs. No flicker or hang. |
| Configuration required | Launch with the placeholder plist, then with the real plist | Placeholders show the setup instructions; real plist proceeds to onboarding. No crash. |
| Onboarding | Swipe through 3 pages; tap Next; Skip; Get started | Page text/images render; finish sets `tripmate.onboarding.completed` and shows auth flow. Re-launching skips onboarding. |
| Login | Empty fields, bad email, wrong password, valid credentials, Google button | Inline validation messages appear; error alert for bad credentials; successful login opens MainTabView; Google opens the consent sheet. |
| Register | Mismatched passwords, short password, valid registration | `validation.password.match` / `validation.password`; valid registration signs in and opens Home; display name is saved. |
| Password reset | Enter email from Login/Settings | "Password reset email sent." info message; Firebase email arrives. |
| Home | Load with/without network, pull-to-refresh, tap popular destination, weather section, quick actions | Loading → loaded/empty/error states; weather card or "Weather unavailable"; navigation to detail, create trip and map works. |
| Explore | Search by country/capital, select region, clear filters, no results, retry | Results come from REST Countries; region chip filters; empty state offers Clear; failing network shows retry. |
| Destination detail | Facts, summary, favorite toggle, Plan a trip here, View on map | Capital/region/population/currencies/languages shown or "Not available"; favorite persists after restart; create-trip prefills destination; map opens with the destination selected. |
| Map | Search, no results, select a destination, Open directions | Search prompt works; empty state shown; coordinates visible; directions opens Maps. |
| Create/Edit trip | Blank title/destination, end date before start, negative budget, valid save, cancel | Each validation rule fires; valid save writes to Firestore and may show the test interstitial; cancel discards. |
| Trips list | Empty account, add trip, delete trip, select trip | Empty state; trips sorted by `startDate` ascending; delete confirmation names the trip; selecting opens trip detail. |
| Trip detail | Status badge, dates, budget, notes, activities, edit, delete, itinerary link | Status, duration and details match saved data; edit prefills; delete removes activities and the trip; itinerary link navigates. |
| Itinerary | Add/edit/delete activity, out-of-range date, past date, empty list | Validation messages fire; activities sorted by `date` ascending; delete confirmation appears; empty state after last deletion. |
| Favorites | Add from detail, list, remove, restart app | Favorites sorted by `savedAt` descending; removal works; state persists across restarts. |
| Profile | Display name, trips/favorites/settings shortcuts, logout | Name falls back to "Traveler"; shortcuts navigate; logout returns to auth flow. |
| Settings | Theme system/light/dark, language en/fr/ar, notification toggles, password reset, about, logout | Theme changes immediately; Arabic flips to RTL; toggles survive restart; reset sends email; logout returns to auth flow. |

## Validation cases

- Name shorter than 2 characters → `validation.name`.
- Invalid email → `validation.email`.
- Password shorter than 6 characters → `validation.password`.
- Mismatched confirmation → `validation.password.match`.
- Empty password on password-reset/login continuation → `validation.password.required`.
- Trip with empty title or destination → `validation.trip.title` / `validation.trip.destination`.
- `endDate <= startDate` → `validation.trip.dates`.
- Non-positive budget → `validation.trip.budget`.
- Activity with empty title or time → `validation.activity.title` / `validation.activity.time`.
- Activity date before today → `validation.activity.date`.
- Activity outside trip range → `validation.activity.range`.
- Unauthenticated action → `error.unauthorized` and no Firestore write.

## Offline and error states

- Turn on Airplane Mode and open each list: loading resolves to a localized error/empty state, never an infinite spinner.
- Re-enable network and tap Retry: content loads.
- Delete the app's Caches directory contents to force a REST Countries cache miss; verify catalog reloads and then serves from cache.
- Revoke Firestore rules temporarily (or sign in as a different user) to observe `permission-denied` handled as a generic localized error.
- Reject location/notification permission where applicable: app remains usable with reduced features.
- Intercept API responses with invalid JSON / HTTP 500 / empty array: `error.decoding`, `error.http` with `%d`, `error.noData` appear correctly.

## Firebase / Google / Firestore / APIs / Ads checklist

- [ ] Firebase plist has real values; `AppConfig.isFirebaseConfigured` returns true; `FirebaseApp.configure()` runs without exception.
- [ ] Email/password registration creates a user with a display name.
- [ ] Google Sign-In opens the consent screen, returns to the app through the custom URL scheme, and creates a Firebase session.
- [ ] Signing out of Google also clears the Firebase session.
- [ ] Password reset email is delivered.
- [ ] Firestore profile, favorites, trips and activities create/update/delete succeed for the signed-in UID.
- [ ] Firestore rules reject: unauthenticated reads, reading `users/anotherUid`, writing a trip with `endDate <= startDate`, writing a favorite whose ID differs from `destinationId`, writing an activity with an empty title.
- [ ] Deleting a trip removes its activities subcollection.
- [ ] Favorites/trips/activities queries use the deployed indexes (no missing-index errors in Xcode console).
- [ ] REST Countries returns destinations; country search and region filters work.
- [ ] Open-Meteo returns current conditions and a 5-day forecast; WMO codes map to the correct `weather.*` strings.
- [ ] Wikipedia summary enriches destinations when available and degrades gracefully when it returns 404.
- [ ] AdMob SDK initializes with the test app ID; test banner renders on lists/detail; test interstitial appears only after a save and can be dismissed; no ad blocks login, forms or navigation.
- [ ] Ad load failure (offline) does not crash or freeze the app.

## Known limitations

- **No local Xcode build:** the generated code and resources were not compiled in the creation environment. Compile errors, SwiftPM resolution issues, or asset/target membership mistakes must be checked in Xcode.
- **External credentials required:** Firebase and Google Sign-In cannot be exercised with the placeholder plist; real credentials must be supplied outside this repository.
- **Simulator network required:** REST Countries, Open-Meteo, Wikipedia, Firebase and AdMob need an internet connection; a simulator behind a proxy may show misleading error states.
- **Automated tests were not executed here:** `TripMateTests` covers validation, trip duration, placeholder configuration detection and localization fallback; protocol abstractions (`AuthServing`, `FirestoreServing`) remain the seam for future mock-based service tests.
- **No collection-group queries:** rules and indexes intentionally support only single-user paths.
- **Ad IDs are test IDs:** replace before release; no revenue validation is possible with them.

## Student presentation outline (5–7 minutes)

1. **Problem & idea (45 s):** fragmented trip planning; one app for discovery, planning, map and weather.
2. **Screens walkthrough (90 s):** setup guard → onboarding → auth → Home/Explore/Detail → trips and itinerary → map → profile/settings; show Arabic RTL and dark mode live.
3. **Architecture (60 s):** MVVM diagram; `AppContainer` injection; model → service → view model → view flow; `LoadState` states.
4. **Integrations (60 s):** Firebase Auth/Firestore, Google Sign-In, REST Countries, Open-Meteo, Wikipedia, AdMob test units; show caching numbers.
5. **Security & localization (45 s):** owner-only rules with shape validation; 3 languages, 233 shared keys, RTL support.
6. **Demo (90 s):** register → favorite a country → create a trip → add an activity → view map → toggle Arabic/dark → log out.
7. **Testing & limitations (45 s):** manual matrix, offline handling, honest note that Xcode validation must be performed by the presenter and that live credentials are required.
