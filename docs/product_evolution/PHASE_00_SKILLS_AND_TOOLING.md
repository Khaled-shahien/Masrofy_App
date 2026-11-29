# Phase 0 — Skills and Tooling

Date: 2026-11-29 · Branch: `production-readiness` (continues the hardening engagement in `docs/FINAL_REPORT.md`).

## 1. Skills already available (inspected, not assumed)

The session exposes a large Flutter-specific skill set, so no third-party skill had to be installed.

| Area | Skills available in this environment | How they are applied |
|---|---|---|
| Architecture | `flutter:flutter-architecture`, `flutter:project-structure-and-packages`, `flutter:scaffold-feature-module`, `dart-flutter:flutter-apply-architecture-best-practices` | Feature modules follow the existing `domain → data → presentation` layering. |
| Money & values | `flutter:value-objects-money-and-units` | Reuse the existing `Money` extension type (integer piasters) for every new feature. |
| Persistence | `flutter:persistence-drift`, `flutter:data-export-and-restore` | Evaluated drift vs. the existing Hive CE store (see PHASE_03_DATABASE_PLAN, decision D-027). Backup format extension. |
| State | `flutter:state-management-riverpod`, `flutter-skills:flutter-provider` | Read for principles only; the project uses Cubits and keeps them (no fashion migration). |
| Async / errors | `flutter:async-safety`, `flutter:error-handling-typed-results` | Typed failures in cubits, mounted guards after awaits. |
| UI / design | `flutter:design-system-structure`, `flutter:widget-composition`, `flutter:ui-states-and-feedback`, `flutter:motion-and-haptics`, `mobile-design-system`, `frontend-design`, `design:design-critique`, `design:ux-copy` | Design tokens, empty/loading/error states, respectful financial copy. |
| Accessibility | `flutter:accessibility-as-code`, `design:accessibility-review`, `flutter:widget-golden-and-a11y-testing` | Existing a11y suite extended to new screens. |
| Localization | `flutter:i18n-rtl-l10n`, `dart-flutter:flutter-setup-localization` | ARB-based Arabic-first strings, RTL checks. |
| Testing | `flutter:testing-strategy`, `dart-flutter:flutter-add-widget-test`, `dart-flutter:flutter-add-integration-test`, `flutter-skills:flutter-test` | Unit tests for every calculation; widget tests for new screens. |
| Security | `owasp-security-audit:security-audit`, `security-review` | Final security review. |
| Notifications | `flutter:local-notifications-scheduler` | Evaluated; see roadmap (deferred, D-031). |
| Release | `flutter:release-and-store-shipping`, `flutter:ci-pipeline-and-gates`, `flutter:dependency-hygiene` | Release readiness review. |
| Review | `code-review`, `simplify`, `review-council:*` agents | Self-review of the diff before the final report. |

## 2. Tools and MCP integrations

| Tool | Status | Use |
|---|---|---|
| Flutter 3.47.9 stable / Dart 3.13.7 | ✅ local | `dart format`, `flutter analyze`, `flutter test`, `build_runner`, `gen-l10n`. |
| Dart MCP server (`analyze_files`, `pub_dev_search`, `pub`) | ✅ connected | Package research and analysis. |
| Web search | ✅ | Egyptian market research (sources in PHASE_02_MARKET_RESEARCH). |
| Built-in browser | ✅ | Not needed for a mobile app; no web target is shipped. |
| Firebase MCP | ❌ failed to connect | Not needed — the app has no backend by design (D-003). |
| Figma / UXKIN / Canva | ❌ need OAuth | Not required; the design system is defined in code. |
| Android emulator / iOS | ⚠️ not driven in this session | iOS cannot be built on Windows; device checks remain owner actions (HUMAN_ACTIONS.md). |

## 3. Skills searched for and not installed

`find-skills` and the plugin catalog were considered. Every capability the brief asks for (Flutter UI, RTL, testing, security, fintech UX) is already covered by the installed `flutter:*`, `dart-flutter:*`, `design:*` and `mobile-*` skills. Installing more would duplicate them, so nothing was installed. This is a deliberate choice, not a limitation.

## 4. Limitations

- No physical device or emulator profiling in this session: performance claims rely on unit-level measurements and the earlier emulator numbers in `docs/CHANGELOG_PRODUCTION.md`.
- No access to bank or wallet APIs (none are publicly offered; see market research).
- iOS build verification happens only in CI (`.github/workflows`).
