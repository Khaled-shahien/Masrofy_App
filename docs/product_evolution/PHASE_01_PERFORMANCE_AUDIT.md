# Phase 1 — Performance Audit

Evidence from the previous engagement (`docs/CHANGELOG_PRODUCTION.md`, Phase 4): snapshot read of 5,000 records after a write: 2.5–6 ms; cold first frame on emulator (profile): 2.84 s; history day headings formatted once per group.

## Risks introduced by the expansion

| ID | Risk | Mitigation |
|---|---|---|
| P-1 | Account balances recomputed from every transaction on each change. | O(n) single pass grouping by account (≈ 1 ms per 5,000 rows); computed in a cubit, not in `build`. |
| P-2 | More boxes opened at startup. | Each extra box is small; opened in the same `Future.wait`-style bootstrap. |
| P-3 | Search over long histories. | Lower-cased, digit-normalized match in one pass; debounced input (250 ms). |
| P-4 | Recurring generation at startup. | Bounded (max 366 occurrences per rule per run), idempotent IDs, runs after the first frame. |
| P-5 | New dependencies (notifications, CSV). | Notifications deferred; CSV parsing written in-house (small, no package). |

No dependency was added for the core features in this phase.
