# Final Android Release Report

- Artifact: `build/app/outputs/bundle/release/app-release.aab` (release, obfuscated, version 1.0.0+1), signed with `CN=Masrofy Upload Key` (not debug). Verified with jarsigner; no debug sections; 16 KB-aligned native libraries.
- Testing APK: `build/app/outputs/flutter-apk/app-release.apk`, installed and smoke-tested on an emulator.
- targetSdk 36 / minSdk 24 / compileSdk 37; AGP 9.1.1, Gradle 9.3.1, Kotlin 2.4.0.
- Owner: enrol in Play App Signing; back up the keystore.

Details: `PHASE_10_ANDROID_RELEASE.md`.
