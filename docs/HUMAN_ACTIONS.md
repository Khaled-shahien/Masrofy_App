# Actions That Require the Owner

Everything below needs access, accounts or decisions that can't be done from the code. Items are ordered by priority.

> No **URGENT** items. No secrets were found in the repository or its git history
> (checked `key.properties`, `*.jks`, `*.keystore`, `.env`, `google-services*`, `GoogleService-Info.plist`).

## Before the first store release

1. **Confirm the application ID** `com.khaledshahien.masrofy` (DECISIONS D-004). It can't be changed after the first upload to Google Play / App Store Connect. If you want a different ID, change it in `android/app/build.gradle.kts` (`namespace`, `applicationId`), move `android/app/src/main/kotlin/...`, and update `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj`.
2. **Android signing:** keep `android/key.properties` and the keystore outside git (already the case). Back up the keystore and its passwords somewhere safe; losing them means you can't publish updates. Enroll in **Play App Signing**.
3. **iOS signing:** open `ios/Runner.xcworkspace` in Xcode on a Mac, set the Team, and enable automatic signing. Register the bundle ID in the Apple Developer portal. Build with `flutter build ipa --obfuscate --split-debug-info=build/symbols/ios`.
4. **Privacy policy URL:** host `docs/PRIVACY_POLICY.md` (e.g. GitHub Pages) and paste the URL into both store listings.
5. **Google Play Data safety form:** use the answers in `docs/STORE_COMPLIANCE.md`.
6. **App Store privacy "nutrition label":** "Data Not Collected" (see `docs/STORE_COMPLIANCE.md`).
7. **Store listing assets:** screenshots (phone, 7"/10" tablet for Play; 6.7"/6.5"/5.5" for iOS), feature graphic (1024×500), short/long descriptions in Arabic and English.
8. **Keep the debug symbols** from each release build (`build/symbols/`) to symbolicate stack traces from `Export diagnostics`. Don't commit them.

## Product decisions to review

- D-003 remote crash reporting (currently none, by design).
- D-009 password-encrypted backups.
- D-011 Saturday week start for Arabic.
- D-016 force-update mechanism (needs a backend).

## Verification I couldn't perform here

- **iOS build** — this machine is Windows; `flutter build ios` needs macOS + Xcode. CI includes a macOS job that builds without codesigning.
- **Profile-mode performance metrics on a physical device** (cold start, frame times). Run `flutter run --profile` on a low-end Android device and record them in `docs/CHANGELOG_PRODUCTION.md`.
- **Real-device checks:** biometric unlock, `FLAG_SECURE` in recents, the "Save as" dialog on Android 10–15 and iOS 16+, and RTL with an Arabic keyboard.
