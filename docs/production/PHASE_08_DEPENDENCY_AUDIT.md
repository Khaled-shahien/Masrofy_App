# Phase 8 — Dependencies & Supply Chain

Date: 2026-12-02. Tool: `flutter pub outdated`, `flutter pub upgrade`, and changelogs read from the pub cache.

## Upgraded in this mission (within existing constraints, no API changes)
| Package | From → To | Reason / changelog |
|---|---|---|
| hive_ce | 2.23.3 → 2.24.0 | CRC32 acceleration. Same on-disk format. 2.23.x also sped up encrypted boxes by about 2×. |
| hive_ce_flutter | **kept on 2.5.0 (pinned `<2.6.0`)** | 2.6.0 adds a native C build hook (zlib). It broke `flutter test` on this Windows host (no C compiler) and would add a new native library to the app, so the upgrade was reverted and pinned. 2.5.0 already flushes open boxes when the app is paused. |
| flutter_bloc / bloc | 9.1.1 / 9.2.1 → 9.1.2 / 9.2.2 | Patch fixes |
| go_router | 18.1.4 → 18.1.5 | Patch |
| fl_chart | 1.3.1 → 1.3.2 | Patch |
| local_auth_android, jni, jni_flutter, objective_c, cupertino_ui, material_ui, isolate_channel, built_value, bloc_test | minor/patch | Transitive updates |

Validation: format, `flutter analyze --fatal-infos`, the full test suite and the release AAB build all run through `tool/build_release.ps1` after the upgrade (results in Phase 10 and the QA report).

## Deliberately not upgraded (majors; need their own change)
| Package | Current → Latest | Why not now |
|---|---|---|
| flutter_secure_storage | 10.3.4 → 11.2.0 | It holds the database and receipt keys. A major change to storage options could make existing keys unreadable, which means data loss. It needs a migration plan and device tests. |
| file_picker | 10.3.10 → 13.4.1 | Three majors, and the API changed. It would also remove one Kotlin-Gradle-Plugin warning (A-7). |
| equatable | 2.1.0 → 3.0.0 | Major; touches every entity |
| cupertino_icons | 1.0.9 → 2.0.0 | Major; icon codepoints may change |
| pdf / printing, archive (via excel) | pinned by `excel 4.0.6` (archive ^3) | `excel` has no newer version; archive 4 is blocked by it |

## Supply-chain notes
- No analytics, ads, crash or remote-config SDKs. Release builds have no `INTERNET` permission, so even a compromised plugin cannot send data off the device.
- Native-code plugins: `flutter_secure_storage`, `local_auth`, `flutter_local_notifications`, `cryptography_flutter`, `image_picker`, `file_picker`, `printing`, `path_provider`. All are widely used pub.dev packages from verified or long-standing publishers.
- `cryptography_flutter` and `file_picker` still apply the Kotlin Gradle Plugin, so Flutter warns about future builds (A-7). This is tracked; it needs upstream updates.
- Licenses: all dependencies are BSD/MIT/Apache-2.0 style, which is compatible with closed-source distribution. The app shows open-source licenses through Flutter's license page.
- No known-vulnerability database scan was run (Dart has no built-in `audit` command), so this item is UNVERIFIED.
