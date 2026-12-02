# Phase 13 — Release Configuration & Environments

## Environments
The app has no backend, API base URL, Firebase project, analytics, crash reporting or feature-flag service. Separate development, staging and production environments are therefore not needed. The only build-time input is:

| Define | Where set | Purpose |
|---|---|---|
| `MASROFY_VERSION` | `tool/build_release.*` from `pubspec.yaml` | Version text in diagnostics and on the licenses page; `dev` in debug |

## Production-only behaviour
- Logging: `AppLogger` prints to the console only in debug (`debugPrintEnabled`). It always scrubs messages and keeps a bounded local log.
- Obfuscation: `--obfuscate --split-debug-info=build/symbols/<target>/<version>`. Symbols are archived outside git.
- R8 minify + resource shrink in `android/app/build.gradle.kts`.
- Signing: release builds fail if no signing config exists (`gradle.taskGraph.whenReady` guard). Debug signing is never used for release. CI can compile unsigned bundles only with `MASROFY_ALLOW_UNSIGNED_RELEASE=true`, and those cannot be uploaded.
- In-memory stores and test hooks are only reachable through `allowInMemoryStores`, which only tests pass.

## Sample data separation
Sample data is never loaded automatically. It is offered only on an empty Home, every record carries the `demo_` ID prefix, a banner stays visible while it exists, and removal deletes exactly those records (Phase 1 inventory, D-041). Production builds therefore cannot ship with sample data.

## Configuration files reviewed
| File | Finding |
|---|---|
| `pubspec.yaml` | Version `1.0.0+1`. `hive_ce_flutter` pinned `<2.6.0` (see Phase 8). No dev-only packages in `dependencies`. |
| `android/app/build.gradle.kts` | applicationId `com.khaledshahien.masrofy`. compileSdk max(Flutter, 37). Java/Kotlin target 17. Release minify, shrink and signing guard. |
| `android/gradle.properties` | `kotlin.incremental=false` (Windows build reliability only) |
| `android/key.properties` | Present locally. Git-ignored (verify on each clone). Only the template is committed. |
| `AndroidManifest.xml` | `allowBackup=false` with explicit rules; no network permission; localized label `@string/app_name` (pending rename) |
| `ios/Runner/Info.plist` | Usage strings present. `CFBundleDisplayName` follows the pending rename. |
| `ios/Runner.xcodeproj` | Deployment target raised to 15.0 (D-044) |
