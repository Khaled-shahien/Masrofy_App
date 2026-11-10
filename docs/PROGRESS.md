# Progress

Branch: `production-readiness`. Resume by reading this file, then `docs/AUDIT.md` (issue IDs) and `docs/DECISIONS.md`.
Helper conventions: every commit has run `dart format`, `flutter analyze` (0 issues) and the full `flutter test` suite.

## Phases

| Phase | Status |
|---|---|
| 1 — Discovery & audit | ✅ Done (`docs/AUDIT.md`) |
| 2 — Critical fixes & hardening | ✅ Done (see `CHANGELOG_PRODUCTION.md`) |
| 3 — Architecture alignment | ✅ Done |
| 4 — Performance | ⏳ In progress |
| 5 — UI/UX | ⬜ |
| 6 — Testing & CI | ⬜ |
| 7 — Production readiness | ⬜ |

## Phase 4 tasks

- [ ] Decode cache in Hive data sources (M-9) + measured benchmark
- [ ] Group history by day key, format once per group (M-8 rest)
- [ ] Record size numbers from the release APK
