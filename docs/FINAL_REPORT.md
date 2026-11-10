# Masrofy — Production-Readiness Final Report

- **Branch:** `production-readiness` (base `origin/main` @ `93fb9ba`)
- **Period:** 2026-11-10 → 2026-11-11
- **Size:** 37+ commits, 182 files changed (+6.3k / −1.2k lines)
- **Toolchain:** Flutter 3.47.9 stable, Dart 3.13.7

Details live in [`AUDIT.md`](AUDIT.md) (issue IDs), [`DECISIONS.md`](DECISIONS.md), [`CHANGELOG_PRODUCTION.md`](CHANGELOG_PRODUCTION.md) (per-phase evidence) and [`HUMAN_ACTIONS.md`](HUMAN_ACTIONS.md).

## 1. What was fixed and improved

### Data safety & correctness
- **Auto Backup could brick the app** after a device restore (encrypted files without their key). Backup and device transfer are disabled, and a confirmed "Reset local data" recovery path was added (C-1).
- **Money is exact.** A `Money` value type in integer piasters replaces `double` everywhere. Storage schema v4 and backup format v2 are in place, and old data and v1 backups still load (H-1).
- **Amount input bugs:** "1,500" was saved as 1.5; Arabic digits were rejected; editing silently rounded 12.50 to 13; NaN/∞ were accepted (H-2, H-3).
- **Daylight-saving bugs:** months containing Egypt's clock change counted 29 days, and trend points after the change showed zero. Calendar arithmetic is now used everywhere (B12).
- Newer-schema backups are rejected; same-day transactions keep a stable order; the date picker accepts entries before 2020.
- `hive` → `hive_ce`, verified against real files written by hive 2.2.3.

### Security & privacy (MASVS)
- App content is hidden in the app switcher and `FLAG_SECURE` is set while app lock is on (H-5).
- PIN: Arabic-Indic digits accepted (they were silently impossible to use), digit-only fields, escalating 1/5/30/60-minute lockouts, constant-time comparison, and the lock fails closed with a retry screen when secure storage errors (H-4, M-3, M-4).
- Release hardening: obfuscation plus split debug info scripts, R8 and resource shrinking, verified in the actual APK.
- A local, PII-free diagnostics log (no third-party SDKs, keeping the README's privacy promise).

- **Found in the independent self-review:** the "lock after 30 s in background" never actually triggered on devices (lifecycle replay overwrote the timestamp). Fixed, with a regression test (AUDIT R1).

### Release
- `com.example` IDs replaced (C-2); iOS privacy manifest and localizations; stable SDK; privacy policy; store compliance answers; release and signing guide.

### UX & accessibility
- Exports and backups are saved through the system "Save as" dialog, so users can find them and they survive uninstall (H-6). Users are warned before exporting an unencrypted backup. A progress dialog covers long operations.
- Typed, localized error messages (no more Arabic strings in English mode), load-error states with retry, and Undo after deleting a transaction.
- WCAG AA contrast, 48dp tap targets and 200% text scale verified by automated tests on every tab in both languages and themes.
- Saturday week start for Arabic; localized Excel/PDF exports.

### Architecture & quality
- A strict lint set with 0 issues; one typed-failure error model across cubits; backup and export orchestration moved out of widgets (`DataManagementController`); the shell adapts to layout constraints.

## 2. Before / after metrics

| Metric | Before | After |
|---|---|---|
| Tests | 119 | 187 + 2 device integration tests |
| Line coverage (all / domain / cubits) | 69.2 % / 78.4 % / 79.5 % | 72.4 % / 81.2 % / 82.4 % |
| `flutter analyze` | 0 issues (lenient rules) | 0 issues (strict async-safety rules) |
| Snapshot read, 5,000 records, after a write | 1.7–2.5 s × 3 cubits | 2.5–6 ms, shared |
| Accessibility guideline checks | none | 6 automated suites passing |
| CI | analyze + test on beta | format, analyze `--fatal-infos`, codegen freshness, tests + coverage gate, goldens, Android AAB, iOS build, emulator tests |
| Release APK | not verified | obfuscated, R8, no DWARF in `libapp.so`, `allowBackup=false` |
| Startup (emulator, profile, cold) | — | first frame 2.84 s |

## 3. Production Readiness Checklist

✅ done · ⚠️ partial · ❌ needs owner action

| Item | Status |
|---|---|
| Critical/High audit issues in engineering scope | ✅ All fixed |
| `flutter analyze` with strict rules: 0 issues | ✅ |
| All tests pass; domain & cubits ≥ 80 % coverage | ✅ |
| Backend authorization rules | ✅ N/A (no backend; documented) |
| Local data encrypted; keys in Keystore/Keychain | ✅ |
| Release build obfuscated + R8 + signing configuration | ✅ (verified locally with the owner's key) |
| Complete loading / empty / error states | ✅ |
| Arabic RTL + English, light + dark, 200 % text | ✅ (automated) |
| CI pipeline | ⚠️ Written and validated locally; first GitHub run pending a push |
| iOS build | ⚠️ Covered by the CI macOS job; can't be built on Windows |
| Observability | ✅ Local diagnostics export (remote crash reporting intentionally omitted, D-003) |
| Privacy policy + store compliance answers | ✅ Written; ❌ hosting the URL and filling the consoles |
| Application ID confirmed | ❌ Owner (D-004) |
| Store listing assets, signing in the stores | ❌ Owner |
| Real-device performance and behavior checks | ⚠️ Emulator done; ❌ physical device |
| Force update | ✅ N/A by decision (D-016) |

### Known residual risks (accepted, documented)
- Lockout can be shortened by moving the device clock forward (R2).
- Malformed legacy records are quarantined without their raw content (R4).

## 4. Decisions made on your behalf

All of them are in [`DECISIONS.md`](DECISIONS.md) (D-001 to D-025). The ones worth reviewing:

- **D-004** application ID `com.khaledshahien.masrofy` (permanent after the first upload).
- **D-003** no remote crash reporting (privacy promise).
- **D-009** backups stay unencrypted, with a warning.
- **D-011** Saturday week start in Arabic (a user-visible change).
- **D-012** escalating PIN lockout.
- **D-018/D-019/D-020/D-022** dependency majors deliberately postponed (secure-storage data-loss risk, file_picker API rewrite, SDK-blocked freezed 4, `excel` pins equatable 2).

## 5. Your to-do list (summary of HUMAN_ACTIONS.md)

1. Confirm or replace the application ID before the first upload.
2. Push the branch and open a PR; check that all five CI jobs go green (iOS in particular).
3. Host `PRIVACY_POLICY.md` and fill in Play Data safety / App Privacy from `STORE_COMPLIANCE.md`.
4. Prepare store assets (Arabic and English screenshots, descriptions, feature graphic).
5. Test the release build on a real low-end Android phone and an iPhone (checklist in HUMAN_ACTIONS).
6. Back up the keystore; archive `build/symbols` for every release.
7. Review decisions D-003, D-009, D-011 and D-016.
