# Phase 12 — Google Play Compliance

Research date: 2026-12-02. Sources are Google's official pages (listed at the end).

| Requirement | Status | Evidence / action |
|---|---|---|
| Target API: new apps and updates must target API 36 (Android 16) from 31 Aug 2026 | ✅ | `targetSdk` 36 (Flutter default, merged manifest) |
| Android App Bundle | ✅ | `tool/build_release.ps1` builds `app-release.aab` (Phase 10) |
| Play App Signing + upload key | 🟡 | Upload key present (`CN=Masrofy Upload Key`). Enrol in Play App Signing when creating the app (owner). |
| 16 KB page sizes (apps with native code; current deadline 1 Feb 2027) | ✅ | AGP 9.1.1 aligns uncompressed `.so` files; `zipalign -c -P 16` result in Phase 10 |
| Data safety form | ✅ prepared | "No data collected or shared": nothing leaves the device (Play's definition of *collect* is off-device transmission). File exports are user-initiated. Answers in `PHASE_12_PRIVACY_AND_DATA_DISCLOSURE.md`. |
| Privacy policy URL | ⛔ owner | Text ready (`docs/PRIVACY_POLICY.md`). It must be hosted at a public URL (e.g. GitHub Pages) and pasted in Play Console. |
| Financial features declaration (required for every app) | ✅ prepared | Declare **no** lending, payments, crypto, insurance or banking. The app is personal budgeting/expense tracking only. Exact answer: see the privacy disclosure doc. |
| Permissions declarations | ✅ | No sensitive permissions (no SMS, call log, location, all-files, exact alarm), so no special declaration forms |
| Content rating | ✅ prepared | IARC questionnaire: no violence, gambling, user-generated content sharing or ads. Expected "Everyone / 3+". |
| Target audience | ✅ prepared | 18+ recommended (finance), not designed for children |
| Ads | ✅ | No ads |
| Account deletion | — | No user accounts exist |
| App access | ✅ | No login, so reviewers need no credentials. The app lock is optional and off by default. |
| New personal developer account: closed test with ≥ 12 testers for 14 continuous days before production | ⛔ owner | Applies only if the Play account is a personal account created after 13 Nov 2023 |
| Store listing (title ≤ 30, short ≤ 80, full ≤ 4000, icon 512², feature graphic 1024×500, ≥ 2 screenshots) | ✅ prepared | `STORE_LISTING_*.md`, `STORE_ASSETS_CHECKLIST.md`. Screenshots are an owner task. |
| No impersonation of wallets/banks | ✅ | Plain text labels only; no third-party logos; listing text says manual tracking with no official affiliation |

Sources:
- https://support.google.com/googleplay/android-developer/answer/11926878 (target API)
- https://developer.android.com/guide/practices/page-sizes (16 KB)
- https://support.google.com/googleplay/android-developer/answer/10787469 (Data safety)
- https://support.google.com/googleplay/android-developer/answer/13849271 (Financial features declaration)
- https://support.google.com/googleplay/android-developer/answer/14151465 (testing requirements for new personal accounts)
