# Final Release Readiness — Product Evolution

Date: 2026-11-29 · Branch `production-readiness` (local, not pushed).

## 1. Final verification run (this machine)

| Check | Result |
|---|---|
| `flutter analyze` (strict lint set) | ✅ No issues found |
| `flutter test --coverage` | ✅ 223/223 passed (baseline 187). Line coverage 67.0 % overall (was 72.4 %): the new screens are covered by widget tests only in part; domain logic is covered by unit tests. |
| `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | ✅ Built `app-release.apk` (62.3 MB universal APK, all ABIs; per-ABI AAB for stores is smaller). Only a pre-existing Kotlin compiler warning from the `file_picker` plugin was printed. |
| iOS build | Not run (Windows); covered by the CI macOS job once pushed |
| Device / emulator run | Not run in this session |

## 2. Readiness checklist

✅ done · ⚠️ partial · ❌ owner action / not done

| Item | Status |
|---|---|
| Existing user data preserved on upgrade (schema v5, tested v3/v4 → v5) | ✅ |
| Old backups (v1/v2) still restore | ✅ |
| Money exact (integer piasters) in every new feature | ✅ |
| Transfers / adjustments / debts never counted as income or spending | ✅ (tested) |
| No duplicate bill payments | ✅ (deterministic IDs, tested) |
| Arabic + English strings for every new screen; RTL | ✅ (a11y suite runs both languages) |
| Light / dark, 200 % text, 48 dp targets on every tab | ✅ (automated) |
| No new permissions, network calls or SDKs | ✅ |
| Encrypted backups | ✅ implemented (N2, D-032); ❌ timing on real phones pending |
| Notifications for bills | ✅ implemented (N1); ❌ real-device reboot/Doze/OEM checks pending |
| Real-device testing of new flows | ❌ owner action |
| Store listing screenshots updated for the new tabs | ❌ owner action |
| Privacy policy mentions debts/people names stored locally | ⚠️ policy says all data stays on device; add one line about people names in debts |

## 3. Owner actions (in order)
1. Run the app on a real Android phone: upgrade from the current store/dev build and confirm balances look identical, then try Accounts → Update balance, a transfer, a debt with a repayment, and marking a bill paid.
2. Push the branch and let CI (including iOS) run.
3. Update store screenshots (Home, Accounts, Plan) in Arabic and English.
4. Add one sentence to `docs/PRIVACY_POLICY.md` about names entered in Debts.
5. Bill reminders on real devices: enable in Settings → Reminders, add a bill due tomorrow, set the hour a few minutes ahead in testing, then check: fires while the app is closed, after a reboot, on a Xiaomi/Samsung phone with battery optimization on, and on an iPhone. Update the Play Data safety / App Privacy answers: the app now posts local notifications (no data leaves the device).
6. Encrypted backups on real phones: export with a password and restore on another device; note how long "Please wait" takes on a low-end Android and on an iPhone (key derivation). Try a wrong password once.
7. CSV import: export a statement from your bank or wallet as CSV (UTF-8), import it in Settings → Import transactions (CSV), check the suggested columns and the counts, import, then import the same file again and confirm nothing is added.
8. Calendar: open Activity → Calendar, check today's totals match the list, step to last month, and tap a day with a bill.
9. Next milestone: choose N5 (see the master roadmap).
