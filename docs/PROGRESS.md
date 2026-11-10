# Progress

Branch: `production-readiness`. Resume by reading this file, then `docs/AUDIT.md` (issue IDs) and `docs/DECISIONS.md`.
Helper conventions: every commit has run `dart format`, `flutter analyze` (0 issues) and the full `flutter test` suite.

## Phases

| Phase | Status |
|---|---|
| 1 — Discovery & audit | ✅ Done (`docs/AUDIT.md`) |
| 2 — Critical fixes & hardening | ✅ Done (see `CHANGELOG_PRODUCTION.md`) |
| 3 — Architecture alignment | ⏳ In progress |
| 4 — Performance | ⬜ |
| 5 — UI/UX | ⬜ |
| 6 — Testing & CI | ⬜ |
| 7 — Production readiness | ⬜ |

## Phase 3 tasks

- [x] `AppLogger` (local, PII-free) + file sink + tests — file added, not wired yet
- [ ] Wire logger into global error handlers, bootstrap and every `catch (Object)`
- [ ] Typed failures for `TransactionsCubit` / `WalletBalancesCubit` (M-2)
- [ ] "Export diagnostics" action in Settings
- [ ] Strict lint set + fixes (M-12)
- [ ] `hive` → `hive_ce` (M-11)
- [ ] Controlled dependency upgrades (M-10)
- [ ] Move backup/export orchestration out of widgets (M-18)
