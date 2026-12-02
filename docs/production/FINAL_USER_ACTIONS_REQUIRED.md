# Actions Only the Owner Can Do

Nothing has been uploaded, submitted or published. These steps need your accounts, decisions or devices.

## Decisions / information
1. **Final app name.** The current name is crowded. Shortlist: مظبوط | Mazboot, حِسبة | Hesba, غَلّة | Ghalla. When you choose, display names change in one pass; `applicationId` stays the same.
2. **Developer / publisher name** as it should appear in the stores.
3. **Support email** (Play requires a developer email; Apple requires a support URL).
4. **Public privacy-policy URL.** Host `docs/PRIVACY_POLICY.md`, for example on GitHub Pages, and add your contact line.

## Google Play
5. Create the app in Play Console and enrol in **Play App Signing**. Upload `build/app/outputs/bundle/release/app-release.aab`.
6. **Back up the upload keystore and its passwords offline** (`android/key.properties` points to it). Without them you cannot ship updates.
7. Fill **Data safety** ("No data collected"), the **Financial features** declaration (no financial services), content rating, target audience 18+, and "no ads". Answers are in `PHASE_12_*`.
8. If your developer account is personal and was created after 13 Nov 2023: run a **closed test with ≥ 12 testers for 14 days** before production.
9. Screenshots and a feature graphic, following `STORE_ASSETS_CHECKLIST.md` (use sample data).

## iOS
10. On a Mac with **Xcode 26+**: `flutter build ipa`, set signing (Apple Developer Program), archive, test on an iPhone, then fill App Privacy ("Data Not Collected") and the export-compliance answers.

## Physical-phone checks (cannot be done on an emulator)
11. Bill reminders and budget alerts: delivery while the app is closed, after a reboot, and on Xiaomi or Samsung phones with battery saving on.
12. Biometric unlock; receipt camera and gallery; backup save and share to Drive or WhatsApp and restore on a second phone (time the password step on a low-end phone).
13. CSV import with a real statement from your bank or wallet.
