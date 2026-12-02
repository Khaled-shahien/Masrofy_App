# Phase 12 — Apple App Store Compliance

Research date: 2026-12-02 (https://developer.apple.com/news/upcoming-requirements/).

| Requirement | Status | Note |
|---|---|---|
| Built with Xcode 26+ and the iOS 26 SDK (from 28 Apr 2026) | ⛔ UNVERIFIED | No Mac here. The CI `macos` job builds iOS. Check that its Xcode is 26+. |
| Minimum deployment target | ✅ changed / UNVERIFIED build | Raised from iOS 13.0 to **15.0** in `project.pbxproj` (D-044). Xcode 26 no longer offers targets below iOS 15, and Apple has announced iOS 15+ for the next SDK cycle. Raising the target cannot break API availability, but the iOS build itself must be confirmed in CI. |
| Privacy manifest (`PrivacyInfo.xcprivacy`) with required-reason APIs | ✅ | Present: `NSPrivacyTracking = false`, file-timestamp reason C617.1; plugins ship their own manifests |
| Permission strings | ✅ | Face ID, camera, photo library (English). Arabic `InfoPlist.strings` recommended. |
| App Privacy ("nutrition label") | ✅ prepared | **Data Not Collected** |
| Encryption export compliance | ✅ prepared | Uses standard encryption only to protect the user's own data (exempt). Answer "Yes, uses encryption" → "Exempt" (no proprietary crypto). Consider `ITSAppUsesNonExemptEncryption = NO` once confirmed. |
| Sign in / account deletion (5.1.1) | — | No accounts |
| In-app purchases | — | None |
| Guideline 5.1.1 / 3.2 finance | ✅ | Personal budgeting tool: no lending, trading or payments; no bank login |
| Support URL, privacy policy URL | ⛔ owner | A public URL is needed for each |
| Screenshots (6.9" and 6.5"/5.5" sets) | ⛔ owner | Plan in `STORE_ASSETS_CHECKLIST.md` |
| Apple Developer Program, signing, provisioning | ⛔ owner | Requires the owner's Apple account |

Result: iOS readiness is **UNVERIFIED / BLOCKED** until it is built and archived on Xcode 26 with the owner's signing.
