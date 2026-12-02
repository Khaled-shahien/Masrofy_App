# Phase 14 — Release Build Smoke Test

Date: 2026-12-02. Device: Android emulator `Pixel_7_Pro` (Android 16, API 36, x86_64, 1440×3120). Build: signed, obfuscated **release** APK installed with `adb install` (package flags show no `DEBUGGABLE`; `versionName=1.0.0`, `versionCode=1`, `targetSdk=36`).

## Cold start (`am start -W`, process killed first)
| Run | TotalTime (ms) |
|---|---|
| 1 (first launch, creates the Keystore key) | 3,457 |
| 2 | 2,834 |
| 3 | 2,923 |
| After clearing app data | 3,644 |

These are emulator timings. Physical-phone startup is UNVERIFIED and is expected to be lower. `runApp` is called right away; the first frame is the startup screen, and storage opens behind it.

## Journey checked on the release build
| Step | Result |
|---|---|
| Fresh install, cleared data, Arabic | Onboarding shown in Arabic, RTL ✅ |
| Skip onboarding | Main screen and guided tour start ✅ |
| Guided tour | **Bug found: buttons rendered in English and LTR** (see R-1). Fixed and re-tested: Arabic, RTL, 9 steps, "تمام" closes it ✅ |
| Try sample data | Banner, total balance (27,825 EGP), account chips, today/week/month cards, insights ("أكتر صرف الأسبوع ده: أكل وشرب") ✅ |
| Plan → Budgets | Monthly food budget 760 / 3,500; weekly café budget labelled "أسبوعية · ٢٨ نوفمبر – ٤ ديسمبر" (Saturday-first Arabic week) ✅ |
| Arabic digits, `ج.م` currency | ✅ |

## Bugs found only on the real release build
| ID | Severity | Bug | Fix | Test |
|---|---|---|---|---|
| R-1 | **P1** | The running app was a page inside the startup `MaterialApp`. Anything pushed on the root navigator (the tour, and every `showDialog` by default) took the startup app's locale and direction, which is the phone's language. With the phone in English and the app in Arabic, dialogs were English and LTR. Tests missed it because they pump the app without the startup wrapper. | After bootstrap, the app is the root widget itself; the startup `MaterialApp` exists only while loading or on failure. | `bootstrap_and_di_test`: "dialogs follow the app, not the startup screen locale" |
| R-2 | P2 | The app name was inconsistent: "Masrofy" in the Arabic app bar next to "مصروفي" in text, "Masroofy" in some English strings, and the launcher label always English. | Arabic `appName` = مصروفي, English = Masrofy everywhere, launcher label localised through `values/` and `values-ar/strings.xml`. The final name is still the owner's decision. | tour and golden tests |

Not covered on the emulator (owner, physical phone): biometrics, the receipt camera, notification delivery after reboot, backup save and share through real apps, and an iPhone.
