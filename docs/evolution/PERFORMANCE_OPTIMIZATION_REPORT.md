# Performance Report

Date: 2026-12-25. Host: Windows 11, 8 logical CPUs, 16 GB RAM, shared with other
heavy work, so single host runs vary by a factor of two. Differences smaller than
that mean nothing.

## 1. Calculations with 10,000 transactions, on the host

`test/performance/large_history_test.dart`, debug mode, in ms.

| Calculation | Before (`8396211`) | After, busy host | After, quieter host |
|---|---|---|---|
| Storage decode, first time | 6,202 | 7,228 | 4,319 |
| Storage decode, next time | 5 | 14 | 6 |
| Dashboard summary | 16 | 13 | 8 |
| Account balances | 11 | 18 | 5 |
| Monthly report | 53 | 55 | 29 |
| Budget progress, 20 budgets | 23 | 19 | 13 |
| Insights | 63 | 78 | 40 |
| Calendar month | 45 | 50 | 27 |
| History day groups | 50 | 115 | 29 |
| **New:** safe to spend and 30 days ahead | – | – | 3 |
| **New:** month in review | – | – | 20 |
| **New:** money over time, 12 months | – | – | 8 |
| **New:** split rows | – | – | 6 |
| **New:** learned categories | – | – | 5 |

**Reading.** The existing calculations did not get slower. This is **not** a claim
that they became faster: nothing in them was changed. The day-group value of the
busy run (115) did not come back in the quieter one.

The test fails when one of the calculations takes longer than 1.5 s, so a mistake
that makes the cost grow with the square of the history is caught.

## 2. The same calculations on Android

`integration_test/large_history_benchmark_test.dart`, profile build, Android 16
emulator (x86_64, 3 cores, 2 GB), one run, in ms. 0 means less than 1.

| First decode | Next decode | Dashboard | Monthly report | Insights | Calendar | Balances | Safe to spend | Month in review | Money over time |
|---|---|---|---|---|---|---|---|---|---|
| 196 | 4 | 1 | 1 | 0 | 1 | 0 | 0 | 0 | 2 |

Compiled code is far faster than debug mode on the host. The calculations are not
what a user waits for; the first decode is, once per start, and only with a
history of this size.

## 3. Start and memory

Signed release build on the same emulator with sample data
(`am start -W`, `dumpsys meminfo`):

| Measure | Value |
|---|---|
| Cold start to the first frame, four runs | 3.3, 2.4, 2.3, 2.3 s |
| Memory after start (PSS) | 99 MB |
| Release bundle | see `TESTING_AND_QUALITY_REPORT.md` |

An earlier measurement on another, slower emulator image gave about 7.5 s and
93 MB. The two are **not comparable**, so no improvement is claimed.

## 4. What was done for speed

- Home recalculates when its data or the day changes, not while scrolling.
  Learned categories are worked out once per opened Add sheet.
- The light and dark themes are built once and kept.
- Lists of transactions build only the visible rows.
- The star pattern on the main card is painted once per size, without an image.
- The widget and the shortcuts do nothing until they are tapped. The daily
  reminder is planned for seven days at a time; there is no background service.
- No package was added.

**Accepted cost:** Home and Plan each work out budget progress (13 to 23 ms for 20
budgets in debug mode on the host). See `ARCHITECTURE_DECISIONS.md`.

## 5. Not measured

- Any real phone, above all a slow one.
- Dropped frames while scrolling. The emulator draws in software, so its numbers
  would say nothing about a phone.
- Battery use over days.
