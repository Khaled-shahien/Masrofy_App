# Risk Register (final state)

| ID | Risk | Priority | Status |
|---|---|---|---|
| A-1 | Slow money computations on large histories | P1 | Fixed (Phase 6) |
| A-2 / S-1 | Plaintext picker copies in cache | P1 | Fixed + test |
| R-1 | Dialogs and tour in the phone's language instead of the app's | P1 | Fixed + test (found on the release build) |
| R-2 / A-5 | App name inconsistent in the UI | P2 | Fixed within the current name; final rename is an owner decision |
| A-3 | Newer fields not proven through backup | P2 | Fixed + test |
| A-5 | App name crowded in both stores | P1 (business) | **BLOCKED** (owner deferred the rename) |
| A-9 | iOS not built or verified | P1 for iOS | **BLOCKED / UNVERIFIED** (needs Mac + Xcode 26) |
| A-7 | Plugins applying the Kotlin Gradle Plugin (future Flutter may refuse) | P2 | Open (upstream) |
| D-1 | flutter_secure_storage 11 / file_picker 13 majors not adopted | P2 | Deferred on purpose (key-storage risk) |
| S-2 | 4-digit PINs allowed | P3 | Mitigated by hint (6+ recommended) |
| U-1 | Split row flagged early | P3 | Fixed |
| U-2 | iOS permission texts English only | P3 | Open |
| N-1 | Notification delivery on OEM Android / iOS unverified | P2 | Owner device check |
| P-1 | Cold decode 0.66 s per 10k records (debug, emulator) | P3 | Accepted |
| L-1 | Lost upload keystore blocks updates | P1 (operational) | Owner: back up keystore + passwords offline; enrol in Play App Signing |
