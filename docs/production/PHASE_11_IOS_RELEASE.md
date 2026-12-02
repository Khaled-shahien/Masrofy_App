# Phase 11 — iOS Production Configuration

**Status: UNVERIFIED / BLOCKED.** This machine runs Windows, so no iOS build, archive, signing or simulator run was performed. Nothing below claims an iOS artifact exists.

## Configuration reviewed (files only)
| Item | Value | Note |
|---|---|---|
| Bundle identifier | `com.khaledshahien.masrofy` (project.pbxproj) | Must match the App Store Connect record |
| Deployment target | **15.0** (raised from 13.0, D-044) | Xcode 26 minimum |
| Display name | `Masrofy` | Pending the rename decision |
| Permissions | Face ID, camera, photo library usage strings (English) | Add an `ar.lproj/InfoPlist.strings` translation (P3) |
| Privacy manifest | `ios/Runner/PrivacyInfo.xcprivacy`: no tracking, C617.1 reason | Plugins add their own manifests |
| Background modes / push | None | Local notifications need no push entitlement |
| Notification delegate | Set in `AppDelegate` | — |
| Keychain | `flutter_secure_storage` (database key, receipt key, PIN hash) | — |

## What the owner (or CI on a Mac) must do
1. Use a Mac with **Xcode 26+**. Confirm that the CI `macos-latest` image has it.
2. `flutter build ipa --release --obfuscate --split-debug-info=build/symbols/ios/1.0.0+1`.
3. Set the team, signing certificate and provisioning profile (Apple Developer Program account).
4. Run on an iPhone: Face ID unlock, receipt camera and photo prompts, bill reminders (permission prompt, delivery), backup export through the share sheet.
5. Upload with Transporter or Xcode Organizer only after explicit approval.
