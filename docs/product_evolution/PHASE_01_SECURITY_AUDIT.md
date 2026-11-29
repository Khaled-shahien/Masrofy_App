# Phase 1 — Security Audit

Builds on `docs/AUDIT.md` (MASVS review, all Critical/High fixed). Findings relevant to the expansion:

| ID | Area | Finding | Plan |
|---|---|---|---|
| S-1 | New data | Accounts may hold bank names and last-4 digits; people names in debts. | All new boxes use the same AES cipher; no new plaintext storage. Never ask for PINs, OTPs, card numbers, CVV or wallet passwords. Account form has no field for full card/IBAN numbers. |
| S-2 | Backups | Backups are unencrypted JSON (D-009) and will now contain debts (names of people). | Keep the warning; extend it to mention people's names. Encrypted backup stays on the roadmap. |
| S-3 | Logging | `AppLogger` is PII-free. | New code logs only error categories, never names, notes or amounts. |
| S-4 | Integrations | No official public API for InstaPay or wallets (see market research). | No scraping, no SMS reading, no accessibility-service tricks. Manual tracking only; clearly labeled. |
| S-5 | CSV import (future) | Untrusted file input. | Size limit, strict parsing, preview before write, single atomic write. |
| S-6 | Notifications (future) | Lock-screen previews could leak amounts. | Generic text by default ("A bill is due today"). |

Threat model summary (device loss, shoulder surfing, app switcher, backup exposure, data corruption, dependency compromise) is unchanged and documented in `docs/AUDIT.md`; the expansion adds no network surface.
