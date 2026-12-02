# Phase 7 — Permissions & Notifications

## Android (merged release manifest, verified with the built APK)
| Permission | Why | When asked | Denial handling |
|---|---|---|---|
| `POST_NOTIFICATIONS` | Bill reminders, budget alerts | Only when the user turns either on (runtime prompt on Android 13+) | Switch stays off, snackbar explains; can be re-enabled later. Permanent denial: system settings |
| `RECEIVE_BOOT_COMPLETED` | Re-arm scheduled reminders after reboot/app update | Install-time (normal permission) | — |
| `VIBRATE` | Added by the notifications plugin | Install-time | — |
| `USE_BIOMETRIC`, `USE_FINGERPRINT` | Optional biometric unlock | Install-time; biometric prompt only when the user enables it | Falls back to PIN |
| `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | App-private, added by AndroidX | — | — |

Not requested: `INTERNET`, `CAMERA`, storage/media, location, contacts, SMS, exact alarms. Receipt photos use the system camera/photo picker intents through `image_picker`, which need no app permission.

## iOS (`Info.plist`)
`NSFaceIDUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`. All three are in English. Arabic `InfoPlist.strings` are recommended (P3). Notification permission is asked when the user enables reminders or alerts.

## Notifications
| Aspect | Behaviour | Proof |
|---|---|---|
| Single reconcile entrypoint for bills | `BillReminderSync`: cancels stale IDs, schedules missing ones, ≤ 50 pending, 3 occurrences per bill | `bill_reminders_test` |
| Wall-clock times in local zone, DST-safe | `tz.local` with Cairo fallback | `bill_reminders_test` |
| Duplicates | Deterministic IDs; concurrent syncs coalesce | `bill_reminders_test` |
| Reboot / app update | Boot receiver re-arms; sync also runs on every start and resume | Device: UNVERIFIED on a physical phone |
| Budget alerts | Immediate, once per level per window, baseline on enable, serialised checks | `budget_alerts_test` |
| Channels | `bill_reminders`, `budget_alerts`, localised names, private lock-screen visibility | code review |
| Content | No amounts; names hidden with app lock or hide-amounts | tests in both suites |
| Creates money records? | Never. "Mark paid" is an explicit user action. | `plan_services_test` |
| Exact alarms | Not used (inexact, Doze-tolerant) | merged manifest |

Open: delivery on OEM-modified Android (Xiaomi, Samsung battery savers) and on iOS needs physical devices (owner action, N1.5).
