# Final Performance Report

- Fixed: per-transaction local-date work in hot paths. On 10,000 transactions the dashboard went from 8.9 s to 9 ms and the monthly report from 2.1 s to 28 ms (host).
- Emulator (debug JIT, 10k transactions): dashboard 19 ms, report 36 ms, insights 13 ms, calendar 26 ms, cold decode 656 ms.
- Release cold start on the emulator: 2.8–3.6 s. Physical phones are UNVERIFIED.

Details: `PHASE_06_PERFORMANCE_REPORT.md`.
