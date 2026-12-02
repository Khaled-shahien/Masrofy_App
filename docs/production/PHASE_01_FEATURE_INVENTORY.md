# Phase 1 — Feature Inventory

Date: 2026-12-02, at commit `4839548` plus this mission's working changes. Each status was checked against the code and the tests named. "Device" means it was not verified on a physical phone.

Legend: ✅ fully implemented · 🟡 implemented, needs improvement · 🟠 partial · ❌ broken · ⛔ missing · — not applicable

| Area | Feature | Status | Evidence / note |
|---|---|---|---|
| First run | Onboarding (language, theme, intro) | ✅ | `integration_test/onboarding_flow_test.dart`, widget tests |
| First run | Guided tour (9 steps, replay from Settings) | ✅ | `guided_tour_test` (order, skip, replay, a11y, 200 % Arabic, wide layouts) |
| First run | Sample data (load / remove exactly) | ✅ | `demo_data_test`, `demo_data_flow_test` |
| Transactions | Expense / income add, edit, delete + undo | ✅ | `transaction_journey_test`, `history_screen_test`, `widget_test` |
| Transactions | Arabic digits and separators in amounts | ✅ | `widget_test` (Arabic digits, no comma-as-decimal) |
| Transactions | Refunds (expense category, never income) | ✅ | `refund_test`, `history_screen_test` |
| Transactions | Duplicate transaction | ✅ | `history_screen_test` |
| Transactions | Split purchase across categories | 🟡 | Works (`split_transaction_test`, `history_screen_test`). A new empty row shows "required" as soon as another field changes (P3). |
| Transactions | Receipt photo (encrypted, device-only) | ✅ | `receipt_store_test`, `history_screen_test`. Device: camera on a real phone. |
| Transactions | Search, filters (type, category, account, dates) | ✅ | `history_screen_test`, filter tests |
| Activity | Calendar view | ✅ | `month_calendar_test`, `activity_calendar_test` |
| Activity | Transfers & adjustments list | ✅ | movements tests |
| Accounts | Accounts with Egyptian presets (cash, wallets, InstaPay, bank, Meeza, credit card, savings) | ✅ | `account_balances_test`, accounts cubit tests |
| Accounts | Transfers, balance update (reconcile), archive, delete-if-unused | ✅ | `account_service_test` |
| Plan | Budgets monthly / weekly / custom dates | ✅ | `budget_usecases_test`, `budget_periods_test`, `budgets_screen_test` |
| Plan | Budget alerts (80 % / exceeded) | ✅ | `budget_alerts_test`. Device: notification delivery. |
| Plan | Bills & recurring, installments, mark paid / skip / pause | ✅ | `recurrence_schedule_test`, `plan_services_test` |
| Plan | Bill reminders (local notifications) | ✅ | `bill_reminders_test`. Device: reboot, Doze, OEM killers. |
| Plan | Savings goals (virtual) | ✅ | `plan_services_test` |
| Plan | Debts owed to me / by me, repayments | ✅ | `plan_services_test` |
| Home | Balance, month totals, insights, upcoming bills, debts | ✅ | dashboard tests, `dashboard_insights_card_test` |
| Reports | Category / time charts, period filters | ✅ | `build_report_test`, reports widget tests |
| Data | Backup export (password-encrypted or plain + warning) | ✅ | `backup_encryption_test`, backup service tests |
| Data | Restore (replace / merge, validation, rollback) | ✅ | `backup_restore_service_test` (now with new-field round trip) |
| Data | CSV import with mapping and duplicate detection | ✅ | `csv_import_test`, `csv_import_screen_test`. Real bank files are still needed. |
| Data | Excel / PDF export | ✅ | `exporters_test` |
| Data | Delete all local data (including receipts and key) | ✅ | data management tests |
| Privacy | App lock (PIN + biometrics), app-switcher privacy, hide amounts | ✅ | security tests. Device: biometrics. |
| Settings | Language AR/EN, theme light/dark/system | ✅ | a11y suite runs both languages and themes |
| Platform | iOS build | 🟠 | Configured. Not buildable here, so UNVERIFIED. |
| Network | Any server / sync / bank integration | — | By design: no network access in release (`INTERNET` permission is absent). |
| Accounts | User sign-in | — | No accounts exist, so no sign-in or account-deletion flow is required. |

The code review found no decorative or fake controls: each button handler reaches a real use case. Not every button has its own widget test. The main journeys are covered by widget and integration tests, and the release smoke test (Phase 14) exercises the core path on an emulator.
