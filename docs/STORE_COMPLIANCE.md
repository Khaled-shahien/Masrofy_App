# Store Compliance Notes

Prepared answers for the store consoles, based on the code as of 2026-11-10. Re-check them whenever a dependency or feature changes.

## App identity

| Item | Value |
|---|---|
| Android `applicationId` / iOS bundle ID | `com.khaledshahien.masrofy` (confirm before the first upload; see DECISIONS D-004) |
| Version | `pubspec.yaml` → `version: x.y.z+build`; the build number must increase on every upload |
| Android SDK levels | min 24, target 36, compile 36 (Flutter 3.47.9 defaults); meets Google Play's target-API requirement |
| iOS deployment target | 13.0 |
| Privacy policy | Host `docs/PRIVACY_POLICY.md` publicly and paste the URL into both consoles |

## Google Play — Data safety form

| Question | Answer | Why |
|---|---|---|
| Does your app collect or share any of the required user data types? | **No** | No network access in release builds; data never leaves the device except through files the user exports and shares themselves (user-initiated, not "sharing" by the app). |
| Is all user data encrypted in transit? | Not applicable (nothing is transmitted). If asked, answer that no data is collected. | — |
| Do you provide a way for users to request that their data be deleted? | **Yes** — Settings → Delete all local data, or uninstall | — |
| Ads | No ads | — |
| Target audience | 18+ (finance app); not designed for children | — |
| Financial features declaration | Personal finance tracking only: no payments, loans, trading or banking | — |

Permissions in the release manifest: `USE_BIOMETRIC`, `USE_FINGERPRINT` (added by `local_auth`), `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` and `VIBRATE` (optional bill reminders; `VIBRATE` added by the plugin, inexact alarms — no exact-alarm permission), and an app-private `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (added by AndroidX). No `INTERNET` permission in release builds. Receipt photos (N5.4) use the system camera and photo picker through `image_picker`, so no `CAMERA` or storage permission is declared (checked in the merged release manifest); photos stay on the device and are not "collected".

## Apple App Store — App Privacy

- **Data Not Collected** for every category.
- No tracking; `NSPrivacyTracking = false` in `ios/Runner/PrivacyInfo.xcprivacy`.
- Required-reason API declared by the app: File timestamp `C617.1` (local database files in the app container). Plugins ship their own privacy manifests.
- Usage strings: `NSFaceIDUsageDescription`, `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` (English; receipt photos stay on the device, so they are still "Data Not Collected"). Optional: add an Arabic `InfoPlist.strings` so the Face ID prompt explanation is also localized.

## Account deletion

Not applicable: the app has no accounts. "Delete all local data" covers in-app data deletion.

## Export compliance (App Store Connect)

The app uses encryption only through the operating system (Keychain/Keystore) and standard AES storage encryption to protect the user's own data, which qualifies for the exemption. Answer **"Yes, uses encryption"** → **"Exempt"** (data protection only, no proprietary algorithms). Confirm with your own legal judgement.

## Pre-submission checklist

- [ ] Confirm the application ID (D-004)
- [ ] Bump `version:` in `pubspec.yaml`
- [ ] `tool/build_release.sh android` / `ios`; archive `build/symbols/<target>/<version>`
- [ ] Test the release build on a real device: app lock + biometrics, recents screenshot hidden, backup export via Save-as, restore on a second device
- [ ] Screenshots (ar + en), short and full descriptions (ar + en), feature graphic 1024×500
- [ ] Privacy policy URL set in both consoles
- [ ] Data safety form / App Privacy filled as above
