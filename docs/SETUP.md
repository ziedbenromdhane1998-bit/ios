# TripMate setup guide

This guide takes a fresh repository to a runnable app. It assumes macOS with Xcode 16+ and an Apple developer account for device testing.

## 1. Create the Firebase project

1. Go to the [Firebase console](https://console.firebase.google.com/) → **Add project** and note the project ID.
2. Register an iOS app using **exactly** the bundle identifier set in the Xcode target (for example `com.example.tripmate`).
3. Download `GoogleService-Info.plist` at the end of registration.
4. Replace the placeholder `GoogleService-Info.plist` at the repository root with the downloaded file. The bundled template contains only `REPLACE_WITH_...` values and no real credentials.
5. Drag the real plist into the TripMate app target in Xcode (**Copy items if needed**, target membership checked). The app checks `API_KEY`, `PROJECT_ID`, `GOOGLE_APP_ID` and `CLIENT_ID`; while any contains `REPLACE` or `YOUR_` the setup screen is shown.
6. Do not commit real credentials to a public repository.

## 2. Enable authentication

1. In Firebase console → **Authentication** → **Sign-in method**, enable **Email/Password**.
2. Enable the **Google** provider. Set a project support email.
3. Note the Web client ID shown there and the `REVERSED_CLIENT_ID` value from your downloaded plist. Google supplies this value already reversed and already prefixed with `com.googleusercontent.apps.`; do not reverse or prefix it again.

## 3. Configure the Google Sign-In URL scheme

1. Open `TripMate/Info.plist`.
2. Replace `REPLACE_WITH_REVERSED_CLIENT_ID` in `CFBundleURLTypes → CFBundleURLSchemes` with the `REVERSED_CLIENT_ID` value from your plist, verbatim. It already begins with `com.googleusercontent.apps.`.
3. If your project was created with `GENERATE_INFOPLIST_FILE = YES`, either set it to `NO` and use `TripMate/Info.plist` as the target's Info.plist file, or copy all keys from it into the generated plist. Duplicate/conflicting plist settings will otherwise cause unpredictable behavior.
4. `AppDelegate` forwards the callback URL to `GIDSignIn.sharedInstance.handle(url)`; no Swift changes are needed.

## 4. Firestore database, rules and indexes

1. Firebase console → **Firestore Database** → **Create database** (start in production mode; the rules below control access).
2. Install the Firebase CLI if you want to deploy from a terminal: `npm install -g firebase-tools`, then `firebase login`.
3. From the repository root, deploy the provided files:
   - `firebase deploy --only firestore:rules`
   - `firebase deploy --only firestore:indexes`
4. The rules require `request.auth.uid` to match the `users/{uid}` path, validate trip dates and activity titles, and deny all other collections. All app reads/writes go through `FirestoreService`.
5. The index file covers `favorites.savedAt DESC`, `trips.startDate ASC` and `activities.date ASC`. Single-field indexes are created automatically by Firestore; the file documents the exact queries the app performs. No collection-group (cross-user) queries are used.

## 5. AdMob

1. `TripMate/Info.plist` already contains Google's sample app ID `ca-app-pub-3940256099942544~1458002511`, and `AppConfig.swift` contains Google's test unit IDs:
   - banner `ca-app-pub-3940256099942544/2934735716`
   - interstitial `ca-app-pub-3940256099942544/4411468910`
2. Keep these values for development and demo builds. They are official test IDs and do not generate real revenue.
3. For release, create your own AdMob app and ad units, then update all three values and the six `SKAdNetworkItems` entries as required by AdMob.

## 6. SwiftPM dependencies

The generated `TripMate.xcodeproj` already declares these packages and links the products to the app target. Open the project and let Xcode resolve them; you do not need to add them manually. If you regenerate the project with `scripts/generate_project.py`, the declarations are recreated from the same script.

| Package | Version | Product linked |
| --- | --- | --- |
| `https://github.com/firebase/firebase-ios-sdk.git` | 12.0.0 | FirebaseAuth, FirebaseFirestore, FirebaseCore |
| `https://github.com/google/GoogleSignIn-iOS.git` | 10.1.0 | GoogleSignIn |
| `https://github.com/googleads/swift-package-manager-google-mobile-ads.git` | 13.13.0 | GoogleMobileAds |

`AppDelegate.swift` imports `FirebaseCore` and `GoogleSignIn`; `AdService.swift` and `BannerAdView.swift` import `GoogleMobileAds`.

## 7. Add resources to the target

Confirm the following are in **Build Phases → Copy Bundle Resources** (Xcode usually adds them automatically when the group is added to the project):

- `TripMate/Resources/en.lproj/Localizable.strings`
- `TripMate/Resources/fr.lproj/Localizable.strings`
- `TripMate/Resources/ar.lproj/Localizable.strings`
- `TripMate/Resources/Assets.xcassets`
- `TripMate/Info.plist`
- `GoogleService-Info.plist`

`Assets.xcassets/AppIcon.appiconset/AppIcon.png` is already present as a generated 1024×1024 PNG and is referenced by `Contents.json`. Verify its target membership before archiving, or replace it with your own 1024×1024 artwork (`scripts/generate_icon.py` can regenerate the bundled version).

## 8. Build and run

1. Select the TripMate scheme and an iOS 17+ simulator (or a provisioned device).
2. **⌘B** to build, then **⌘R** to run.
3. Expected first launch with a real plist: setup screen is skipped → onboarding → login/register (if not signed in) → main tabs.
4. Expected first launch with the template plist: the "Setup required" screen remains visible; this is intentional and confirms the guard in `AppConfig.isFirebaseConfigured`.
5. If Google Sign-In fails inside a simulator, check the reversed URL scheme in step 3 and that the OAuth client is a *iOS* client linked to the correct bundle ID.

## Troubleshooting

- **`FirebaseApp.configure()` crash at launch:** the plist is not in the bundle or is not the real one; check target membership and `AppConfig.isFirebaseConfigured`.
- **Firestore `permission-denied`:** rules were not deployed, or the signed-in UID does not match the `users/{uid}` path used by `FirestoreService`.
- **Missing translations shown as "Some Key":** the `.lproj` folders were not added to Copy Bundle Resources; `L10n` falls back to a capitalized key when a translation is absent.
- **Ad load failures in the simulator:** test unit IDs need network access; `AdService` degrades silently and never blocks the app.
