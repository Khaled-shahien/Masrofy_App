# Phase 5 — UI/UX Production Review

Method:
- Automated checks run in this session: the a11y suite (Android tap-target, labeled-tap-target and text-contrast guidelines on every tab, in Arabic and English, light and dark, plus the calendar view); 200 % text on a 360×780 screen in both languages; golden tests; per-feature 200 % Arabic tests (calendar, insights, guided tour).
- Rendered previews of the tour and the split editor were inspected.
- Release smoke test on an emulator (Phase 14).

## Verified
| Area | Result |
|---|---|
| RTL | Layouts mirror. Amounts are forced LTR inside RTL text. Calendar and tour highlight the correct tab in RTL (preview checked). |
| Mixed AR/EN text | Category and account names are localised. The CSV mapping shows file headers as-is. |
| Numbers / dates | Arabic and Western digits accepted. Dates formatted per locale (`intl`). |
| Themes | Contrast guideline passes in light and dark on all tabs. |
| Large text | No overflow at 200 % on tabs, the calendar, insights, the tour and empty states. Empty states were fixed earlier in this release cycle to scroll. |
| Touch targets | ≥ 48 dp per guideline on all tabs, calendar cells and the tour |
| Empty / loading / error | Every list screen has an empty state with guidance. Loading skeletons and retry views are present. |
| Destructive actions | Delete has confirmation plus undo. Replace-restore and delete-all need typed confirmation. |
| Keyboard | Sheets pad for the keyboard (`viewInsets`). The amount field uses a decimal keyboard. |

## Issues
| ID | Severity | Issue | Status |
|---|---|---|---|
| U-1 | P3 | New empty split row shows "required" errors early (form-level validation) | Open |
| U-2 | P3 | iOS permission texts are English only | Open (needs `ar.lproj/InfoPlist.strings`) |
| U-3 | P2 | Name and branding inconsistency (A-5): launcher `Masrofy`, in-app `مصروفي`, docs `Masroofy` | Blocked on the owner's rename decision |
| U-4 | P3 | The app-lock PIN setup accepts 4-digit PINs without suggesting 6+ digits | Open |

No P0/P1 UI issue was found. A full manual pass of every screen on a physical phone is still the owner's task (UNVERIFIED here).
