# Final Release Checklist

## Done and verified in this session
- [x] `dart format --set-exit-if-changed` clean
- [x] `flutter analyze --fatal-infos`: 0 issues
- [x] `flutter test`: 339 / 339
- [x] Release AAB built, obfuscated, signed with the upload key (not debug), `jarsigner -verify` passed
- [x] Native libraries: no debug sections; 16 KB page alignment
- [x] targetSdk 36, minSdk 24, versionName 1.0.0, versionCode 1
- [x] Merged release manifest: no `INTERNET`, no camera/storage/location/SMS/exact-alarm permissions
- [x] `allowBackup=false` with explicit rules
- [x] Release APK installed and smoke-tested on an emulator; non-debuggable build confirmed
- [x] No sample data loaded automatically (explicit, `demo_`-prefixed, removable)
- [x] Privacy policy text matches the app
- [x] Store listing drafts (AR/EN), data safety and financial-features answers prepared
- [x] Code pushed to `main`

## Owner (blocking submission)
- [ ] Final app name
- [ ] Support email, publisher name, hosted privacy policy URL
- [ ] Upload keystore and passwords backed up offline; Play App Signing enrolled
- [ ] Screenshots and feature graphic
- [ ] Closed test (12 testers / 14 days) if the account requires it
- [ ] iOS build, signing and archive on Xcode 26
- [ ] Physical-phone checks (notifications, biometrics, camera, backup share/restore, real CSV)
