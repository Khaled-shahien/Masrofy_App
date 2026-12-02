# Phase 0 — Environment, Skills & Tools

Date: 2026-12-02. Machine: Windows 11 Pro (no macOS, no Xcode).

## Toolchain (verified by running it)
| Tool | Version | How verified |
|---|---|---|
| Flutter | 3.47.9 stable (framework c197ca5199, 2026-10-29) | `flutter --version` |
| Dart | 3.13.x (bundled) | via Flutter |
| JDK | 17.0.12 (Oracle) | `flutter doctor -v` |
| Gradle / AGP / Kotlin | 9.3.1 / 9.1.1 / 2.4.0 | `android/gradle/wrapper/gradle-wrapper.properties`, `android/settings.gradle.kts`; release builds succeed |
| Android SDK | platforms 30–37.0, build-tools 37.0.0-rc2 (apksigner, zipalign) | SDK folder listing |
| Emulators | `Pixel_7_Pro`, `Sakina_Store_1080x1920` | `emulator -list-avds` |
| iOS toolchain | **Not available** (Windows) | — iOS builds run only in GitHub Actions (`macos` job) |

## Skills and agent tools used
Installed skills already cover this mission, so **no new skills were installed** (nothing extra was downloaded; no project data left the machine):

- Flutter skill set (architecture, async-safety, accessibility-as-code, adaptive-layout, i18n/RTL, local-notifications-scheduler, persistence, release-and-store-shipping, testing-strategy, widget-golden-and-a11y-testing, value-objects-money, dependency-hygiene, ci-pipeline-and-gates, flutter-performance, data-export-and-restore).
- `owasp-security-audit:security-audit`, `security-review`, `code-review` for the security/correctness passes.
- `dart-flutter` MCP tools (analyzer, pub) and the in-app browser / web search for store-policy research.
- Android SDK command-line tools (`adb`, `apksigner`, `zipalign`, emulator) for release verification.

## Limitations
- **iOS:** no archive, signing or device run can be done here. iOS status is reported as UNVERIFIED unless CI evidence exists.
- **Real devices:** only emulators. OEM battery killers, real Keystore/StrongBox behaviour and camera hardware need a physical phone.
- **Store accounts:** no access (and none requested). Nothing is uploaded or published.
- **Profiling:** Windows `DateTime` local-time conversions are much slower than on Android, so desktop timings overstate costs; device numbers come from the emulator.

## Research sources (official, read 2026-12-02)
- Google Play target API policy — https://support.google.com/googleplay/android-developer/answer/11926878 and https://developer.android.com/google/play/requirements/target-sdk
- 16 KB page sizes — https://developer.android.com/guide/practices/page-sizes
- Apple SDK minimums — https://developer.apple.com/news/upcoming-requirements/
