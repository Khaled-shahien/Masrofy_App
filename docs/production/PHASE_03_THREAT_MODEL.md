# Phase 3 — Threat Model

Assets: the user's financial records, people's names in debts, receipt photos, and backup files. There is no server, no account and no network, so the attack surface is the device and the files the user exports.

| Threat | Likelihood | Impact | Mitigation in the app | Residual risk |
|---|---|---|---|---|
| Lost or stolen phone, screen unlocked | Medium | High | App lock (PIN/biometrics), lock on background, "hide amounts" | User may not enable the lock (it is optional) |
| Someone browsing over the user's shoulder or in recent apps | High | Medium | Hide amounts, obscured app switcher, `FLAG_SECURE` | — |
| Data read from storage (rooted device or forensic image) | Low | High | Hive AES with Keystore/Keychain key; receipts AES-GCM; no plaintext caches (S-1 fixed) | Root plus Keystore extraction could still expose data; PIN hash is brute-forceable offline (S-2) |
| Backup file leaked (cloud drive, chat) | Medium | High | Password encryption offered first (PBKDF2 310k + AES-GCM); warning on plain export | Weak passwords; users choosing plain export |
| Malicious or tampered backup/CSV file | Low | Medium | Size limits, strict parsing, schema/version checks, GCM authentication, validate-before-write, rollback | — |
| Sensitive notification preview | Medium | Low | No amounts; names hidden with lock or hide-amounts; private lock-screen visibility | Bill titles show when neither protection is on (user choice) |
| Malicious dependency | Low | High | Small dependency set, verified publishers, no network permission (data can't be sent out) | A plugin could still read local files; mitigated by vetting (Phase 8) |
| Data corruption (crash mid-write, bad migration) | Low | High | Batch writes; ordered idempotent migrations with quarantine; restore rollback; atomic receipt writes | Hive box corruption from storage failure is surfaced by the startup recovery screen, with a confirmed reset |
| Phishing look-alike of a wallet or bank | Low | Medium | No official logos, no credential fields, manual-tracking notice | — |
| Account compromise / network attacks | n/a | — | No accounts, no network | — |
