# Masrofy — Production Master Plan (source of truth)

Status legend: `[ ]` not started · `[-]` in progress · `[x]` completed · `[!]` blocked.
Resume rule: read this file first; do not redo `[x]` items.

| # | Task | Pri | Status | Files / changes | Validation | Remaining risk / next |
|---|---|---|---|---|---|---|
| P0 | Environment, skills, baseline | — | [x] | `PHASE_00` | analyze 0; 334/334; coverage 71.7 % | — |
| P1 | Re-audit, feature inventory, risks | — | [x] | `PHASE_01_*` | code review + tests per feature | — |
| P2 | Financial correctness | P0 | [x] | backup round-trip test | 339/339 | — |
| P3 | Security, threat model | P0 | [x] | picker clean-up (`receipt_files_io`, `*_file_picker`, bootstrap); privacy policy | `picker_cleanup_test` | No pentest / rooted-device test |
| P4 | Database & recovery | P1 | [x] | `PHASE_04` | migration, backup and rollback tests | Real process-kill mid-restore unverified |
| P5 | UI/UX review | P1 | [x] | split validation, PIN hint, licenses page, name consistency, localized launcher label | a11y suite, release smoke | Physical-phone pass (owner) |
| P6 | Performance | P1 | [x] | dashboard / range checks / insights / calendar | host guard + device benchmark | Physical-phone profiling unverified |
| P7 | Permissions & notifications | P1 | [x] | `PHASE_07` | merged manifest, notification tests | OEM delivery (owner) |
| P8 | Dependencies | P2 | [x] | pubspec/lock; hive_ce_flutter pinned < 2.6 | full suite after update | Majors deferred (D-1); KGP warning |
| P9 | QA | P0 | [x] | +5 tests | **339/339** | — |
| P10 | Android release | P0 | [x] | release script fix; AAB/APK | jarsigner/apksigner; no debug sections; 16 KB aligned | Play App Signing + keystore backup (owner) |
| P11 | iOS release | P1 | [!] | deployment target 15.0 | — | Needs Mac + Xcode 26 + Apple account |
| P12 | Store compliance & privacy | P0 | [x] prepared / [!] submission | `PHASE_12_*`, privacy policy | official sources (2026-12-02) | Privacy URL, contact, name (owner) |
| P13 | Release configuration | P1 | [x] | `PHASE_13` | config review | — |
| P14 | Release build + smoke test | P0 | [x] | R-1 dialog-locale fix, R-2 naming | release APK on emulator; regression test | Physical phone (owner) |
| P15 | Store listing & assets | P1 | [x] text / [!] assets | `STORE_LISTING_*`, `STORE_ASSETS_CHECKLIST` | — | Screenshots, feature graphic (owner) |
| P16 | Final independent audit | P0 | [x] | `FINAL_*` | gates A–F | — |

## Commits pushed to `main` in this mission
`7cab238` perf · `0703086` privacy · `6375df6` i18n · `e8961db` ux · `10bad45` build · then the docs commit.

## Final status
**BLOCKED — USER ACTION REQUIRED.** Android code and build are ready and verified. Submission needs the owner's inputs (`FINAL_USER_ACTIONS_REQUIRED.md`); iOS is unverified.
