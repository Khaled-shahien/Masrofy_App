# Final Security Report

- No P0 findings. Fixed P1: plaintext receipt, backup and CSV copies left in the app cache by the pickers (now deleted; test added).
- Data at rest: Hive AES (Keystore/Keychain key); receipts AES-GCM; optional password backups (PBKDF2 310k + AES-GCM).
- No network permission, no SDKs that transmit data, no secrets in the code, debug-only console logging.
- Residual: optional app lock; 4-digit PINs allowed (hint recommends 6+); plain backup export allowed behind a warning.
- Not done: penetration test, rooted-device test, vulnerability database scan.

Details: `PHASE_03_SECURITY_AUDIT.md`, `PHASE_03_THREAT_MODEL.md`.
