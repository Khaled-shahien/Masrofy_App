#!/usr/bin/env bash
# Builds hardened release artifacts for Masrofy.
#
#   tool/build_release.sh android   # Play Store app bundle (.aab)
#   tool/build_release.sh apk       # Universal APK for side-loading/testing
#   tool/build_release.sh ios       # App Store archive (.ipa, macOS only)
#
# Every build is obfuscated and its Dart debug symbols are written to
# build/symbols/<platform>/<version>. Keep those folders (outside git) for
# every release you ship: they are required to read stack traces from
# "Export diagnostics". Android signing comes from android/key.properties or
# the MASROFY_ANDROID_* environment variables (see README).
set -euo pipefail

cd "$(dirname "$0")/.."

target="${1:-android}"
version="$(grep -E '^version:' pubspec.yaml | awk '{print $2}')"
symbols="build/symbols/${target}/${version}"

flutter --version
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test

common=(--release --obfuscate "--split-debug-info=${symbols}" "--dart-define=MASROFY_VERSION=${version}")

case "$target" in
  android)
    flutter build appbundle "${common[@]}"
    echo "AAB: build/app/outputs/bundle/release/app-release.aab"
    ;;
  apk)
    flutter build apk "${common[@]}"
    echo "APK: build/app/outputs/flutter-apk/app-release.apk"
    ;;
  ios)
    flutter build ipa "${common[@]}"
    echo "IPA: build/ios/ipa/"
    ;;
  *)
    echo "Unknown target '$target' (expected android, apk or ios)" >&2
    exit 64
    ;;
esac

echo "Debug symbols: ${symbols} (archive them, do not commit)"
