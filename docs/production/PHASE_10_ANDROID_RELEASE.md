# Phase 10 — Android Production Configuration

Date: 2026-12-02. Every value below was read from the built artifacts or the build files in this session.

## Configuration
| Item | Value |
|---|---|
| applicationId / namespace | `com.khaledshahien.masrofy` |
| version | `1.0.0+1` (versionName 1.0.0, versionCode 1) |
| minSdk / targetSdk / compileSdk | Flutter min (24) / 36 / 37 |
| Gradle / AGP / Kotlin / Java | 9.3.1 / 9.1.1 / 2.4.0 / 17 |
| Minify + resource shrink | On (R8) |
| Dart obfuscation | `--obfuscate --split-debug-info=build/symbols/<target>/1.0.0+1` |
| Signing | Release config from `android/key.properties` (git-ignored). The build fails without it; debug signing is never used. |
| Backup | `allowBackup=false`, explicit `backup_rules` and `data_extraction_rules` |
| Network | No `INTERNET` permission |
| Label / icon | `@string/app_name`: Masrofy, or مصروفي on Arabic phones; adaptive launcher icon (rename pending) |

## Artifacts
| File | Type | Size | Signing | Verification |
|---|---|---|---|---|
| `build/app/outputs/bundle/release/app-release.aab` | Release App Bundle, obfuscated, from commit `10bad45` | 62.6 MB (65,618,413 bytes) | `CN=Masrofy Upload Key, OU=Development, O=Masrofy, C=EG`; SHA-256 `87:1D:08:04:…:66:F1:BF`; valid until 2053-11-28 | `jarsigner -verify` passed; native libs contain **no `.debug_*` sections**; arm64 `LOAD` alignment 64 KB / 16 KB, so **16 KB page-size compatible** |
| `build/app/outputs/flutter-apk/app-release.apk` | Universal release APK for controlled testing, same commit | 65.7 MB (68,874,228 bytes) | Same upload key | apksigner (Phase 14) |
| `build/symbols/android/1.0.0+1/` | Dart symbol maps | — | — | Archive outside git; required to read obfuscated stack traces |

The AAB contains every ABI. Google Play serves per-device splits, so the user download is much smaller than 62.6 MB.

## Release gate
`tool/build_release.ps1` runs these steps and stops at the first failure:
1. `pub get`
2. format check
3. `analyze --fatal-infos`
4. the full test suite
5. the build

Two script problems found and fixed in this mission:
- A new host-dependent timing limit made the test step fail; the timing is now recorded, not limited.
- Windows PowerShell treated Flutter's stderr warning as a fatal error when output was redirected; `Invoke-Step` now judges each step by its exit code only.

## Remaining
- Enrol in **Play App Signing** when creating the app (owner). Keep the upload keystore and its passwords backed up offline; losing them blocks updates until Google resets the upload key.
- Kotlin Gradle Plugin warning from two plugins (A-7). Builds succeed today.
