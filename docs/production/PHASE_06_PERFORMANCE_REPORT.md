# Phase 6 — Performance & Stability

Date: 2026-12-02. All numbers come from runs in this session. Harnesses:
- `test/performance/large_history_test.dart` (host VM, Windows; doubles as an anti-regression guard)
- `integration_test/large_history_benchmark_test.dart` (on device)

Data set: 10,000 transactions over about 4.5 years, 3 accounts, all default categories, which represents a heavy user.

## Finding A-1 and fix
Hot paths built a new local `DateTime` for every transaction. Local `DateTime` construction is slow on some platforms (very slow on the Windows host), and the work scaled with history size even when only this week or month mattered.

Fixes, with no behaviour change (all 334 existing tests still pass):
- **Dashboard:** week bounds are computed once, not per transaction.
- **Report, budget and window range checks:** compare the raw timestamp with midnight bounds, which is equivalent to comparing the day.
- **Insights and calendar:** a cheap bounds check runs first, so a local date is built only for transactions inside the window.

| Computation (10,000 tx) | Host before (ms) | Host after (ms) | Emulator after (ms, debug JIT) |
|---|---|---|---|
| Dashboard summary | 8,880 | 9 | 19 |
| Monthly report | 2,102 | 28 | 36 |
| Insights | 1,037 | 45 | 13 |
| Calendar month | 941 | 35 | 26 |
| Account balances | 6 | 5 | — |
| Budget progress (20 budgets) | — | 14 | — |
| History day groups | — | 34 | — |
| Storage decode, cold | 5,990 | 5,530 | **656** |
| Storage decode, warm (cache) | — | — | 20 |

The "before" host numbers were taken while a full test run was also active. The dashboard and report rows repeat after an idle rerun of the old code (8,880 → 12 ms right after the first fix). The emulator (Pixel 7 Pro image, Android 16 / API 36) runs Dart in debug/JIT mode, so release (AOT) is expected to be faster. Release startup was measured separately in Phase 14.

Cold decode remains the largest cost. It runs once at start for heavy users and costs about 0.66 s per 10,000 records on the emulator, which is acceptable. A paginated store would be a larger change and is not justified at this scale (P3).

## Other checks
- **Lists:** history, transfers and the CSV preview use lazy slivers/lists. The CSV preview shows at most 100 rows.
- **Rebuilds:** `context.select` is used for derived flags (sample-data banner, accounts). Storage watch streams coalesce burst writes into one reload.
- **Background work:** reminder and budget-alert checks are debounced (800 ms) and serialised. No periodic timers or background isolates run while idle.
- **Startup:** encryption key read, box opening, migrations; reminders, budget alerts and receipt clean-up start after the first frame (unawaited).
- **App size:** release APK 70.1 MB universal (all ABIs). Play delivers per-ABI splits from the AAB, so the download is much smaller. Phase 10 has the measured AAB size.
- **Memory / CPU / battery:** not profiled with DevTools in this session (UNVERIFIED). No continuous background work exists.
