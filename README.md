<div align="center">

<img src="assets/images/branding/masrofy_splash_logo.png" width="140" alt="Masrofy logo">

# Masrofy

### Privacy-first personal finance tracking with Flutter

Masrofy helps users record daily income and expenses, organize wallets and
budgets, review financial reports, and keep recoverable local backups—without
requiring an account or sending financial data to a remote backend.

[![Quality checks](https://github.com/Khaled-shahien/Masrofy_App/actions/workflows/flutter-quality.yml/badge.svg?branch=main)](https://github.com/Khaled-shahien/Masrofy_App/actions/workflows/flutter-quality.yml)
![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![BLoC](https://img.shields.io/badge/State-BLoC%20%2F%20Cubit-42A5F5?style=flat-square)
![Local-first](https://img.shields.io/badge/Data-Local--first-006D77?style=flat-square)

</div>

Masrofy is a local-first expense tracker designed around practical daily money
management. It combines a responsive Arabic and English interface with
structured financial workflows, privacy-aware storage, reporting, export, and
recovery features.

The project demonstrates how a feature-rich Flutter application can keep its
presentation, business rules, and persistence concerns clearly separated while
remaining testable and maintainable.

## Screenshots

Captured from the app running on an Android emulator (release build) with the app's built-in **sample data**; the banner on the dashboard says so. No real financial data is shown. Arabic is the default language.

| Onboarding | Dashboard | History | Accounts |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-onboarding-ar.png" width="200" alt="Onboarding screen: welcome to Masrofy"> | <img src="docs/screenshots/02-dashboard-ar.png" width="200" alt="Dashboard with total balance, account chips and spending summary"> | <img src="docs/screenshots/03-history-ar.png" width="200" alt="Transaction history grouped by day with search and filters"> | <img src="docs/screenshots/04-accounts-ar.png" width="200" alt="Accounts grouped by cash, bank and mobile wallet"> |

| Add transaction | Reports | Dark theme | English dashboard |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/05-add-transaction-en.png" width="200" alt="Add transaction sheet filled in from the line coffee 45 cash"> | <img src="docs/screenshots/06-reports-ar.png" width="200" alt="Reports screen with spending distribution donut chart"> | <img src="docs/screenshots/07-dashboard-dark-ar.png" width="200" alt="Dashboard in dark theme"> | <img src="docs/screenshots/08-dashboard-en.png" width="200" alt="Dashboard in English"> |

| Budgets (English) | Safe to spend | Money circle | Month in review |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/09-budgets-en.png" width="200" alt="Monthly budgets screen in English"> | <img src="docs/screenshots/10-safe-to-spend-ar.png" width="200" alt="What is safe to spend today and how it was worked out"> | <img src="docs/screenshots/11-money-circle-en.png" width="200" alt="A money circle with its turns, the next payment and the date of the pot"> | <img src="docs/screenshots/12-month-review-ar.png" width="200" alt="Month in review: spent, saved and where the money went"> |

## Features

- Know what is safe to spend today, after the bills that are still due, with the
  next 30 days laid out
- Write an expense in one line ("coffee 45 cash yesterday"); it is read on the
  phone, and the amount, category, account and day it understood appear right
  under the line before saving
- Forms ask before closing once something was typed, so a stray tap never loses
  an entry
- Record, edit, search, filter, and delete income and expense transactions
- Organize transactions with built-in and custom categories
- Manage accounts — cash, Vodafone Cash, e& Cash, Orange Cash, WE Pay,
  InstaPay/bank, Meeza and credit cards — with exact, manually tracked balances
- Transfer between your own accounts and reconcile balances with recorded
  adjustments (neither counts as income or spending)
- Track money lent and borrowed, with partial repayments
- Follow a money circle (جمعية) from the first turn to collecting the pot
- Plan bills, subscriptions, installments and salary; mark each payment once
- Save toward virtual goals with progress and a monthly target
- Create monthly category budgets and monitor their progress
- Review daily, weekly, monthly, and custom-period reports, a month in review,
  and your money over time
- Visualize spending with charts, trends, and category breakdowns
- Export financial data to Excel and reports to PDF
- Create, validate, merge, replace, and restore local backups, with a reminder
  when the last one is old
- Add from an Android launcher shortcut or home-screen widget, and get an
  optional daily reminder
- See a month calendar of spending, income and bill due dates in Activity
- Mark refunds, duplicate transactions, set weekly or date-range budgets, and attach an encrypted receipt photo
- Split one purchase across categories, get budget alerts and spending insights, and explore with sample data and a guided tour
- Import transactions from a bank or wallet CSV export with column mapping and duplicate detection
- Protect access with a PIN and supported biometric authentication
- Hide sensitive financial values using privacy controls
- Add transactions faster with the categories you use most
- Compare spending with the same days of the previous period, and tap a
  category to see its transactions
- Copy last month's budgets, and undo deletions
- Optional interface sounds and haptics; motion follows the system's
  reduced-motion setting
- Use Arabic and English interfaces with RTL support
- Adapt layouts across compact and wider screens

### Privacy by design

Masrofy does not require a backend account. Its core financial records remain
on the user's device.

- No Firebase or cloud database
- No remote authentication
- No advertising or subscription SDKs
- No third-party analytics
- No embedded API keys or environment secrets
- Protected storage for encryption and app-lock key material
- Salted PIN verification and lockout behavior
- Versioned backup validation with rollback on failed restores

The project still depends on platform security and correct release signing.
Never commit real keystores, signing passwords, or local signing configuration.

## Tech stack

| Area | Technologies |
| --- | --- |
| Application | Flutter, Dart, Material 3 |
| State management | BLoC, Cubit, Equatable |
| Architecture | Layered architecture, repository pattern, dependency injection |
| Navigation | `go_router` |
| Dependency injection | `get_it` |
| Local data | `hive_ce` (AES-encrypted boxes), `path_provider` |
| Money | Integer minor units (`Money` value type, piasters) |
| Security | `flutter_secure_storage`, `local_auth`, `crypto` |
| Reports and export | `fl_chart`, `excel`, `pdf`, `printing` |
| Models and generation | Freezed, JSON serialization, Build Runner |
| Localization | Flutter localization generation, `intl`, Arabic RTL |
| Testing | Flutter Test, BLoC Test, golden and accessibility tests, Integration Test |

## Architecture

Masrofy follows a layered dependency flow. Presentation code depends on
application-facing abstractions rather than storage implementations.

```mermaid
flowchart LR
    UI["Presentation<br/>Screens and widgets"] --> State["BLoC / Cubit<br/>State and events"]
    State --> UseCases["Domain<br/>Use cases and entities"]
    UseCases --> Contracts["Repository<br/>Contracts"]
    Contracts --> Implementations["Data<br/>Repository implementations"]
    Implementations --> Sources["Local data sources<br/>Backup and export services"]
    Sources --> Hive["Hive<br/>Encrypted local records"]
    Sources --> Secure["Secure storage<br/>Keys and app-lock data"]
```

### Project structure

```text
lib/
├── app/            # Application startup, theme, and root composition
├── core/           # Shared security, storage, migration, and utility code
├── data/           # Models, local data sources, repositories, backup, export
├── di/             # Dependency registration
├── domain/         # Entities, repository contracts, and use cases
├── l10n/           # Localization resources and generated delegates
├── presentation/   # Cubits, screens, reusable widgets, and UI models
└── routing/        # Application routes and navigation configuration
```

## Getting started

### Requirements

- Flutter **3.47.9 stable** (Dart `^3.12.0`; CI uses the same version)
- Android Studio or Xcode for mobile development
- An emulator, simulator, or physical device

Verify the active toolchain:

```sh
flutter --version
flutter doctor
```

### Installation

```sh
git clone https://github.com/Khaled-shahien/masrofy_app.git
cd masrofy_app
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run
```

The repository includes generated model and localization files. Regenerate them
after changing Freezed models, JSON mappings, or localization resources.

## Testing

The suite has **533 unit, widget, accessibility and golden tests** (all passing
on Flutter 3.47.9, verified 2026-12-26) plus **3 device integration tests**
(onboarding flow, transaction journey, large-history benchmark):

- Exact money arithmetic, Arabic-digit amount parsing and DST-safe date ranges
- Transaction, budget, category, account, transfer, debt, goal, recurring
  schedule and report use cases
- Storage migrations (including schema v4 and v5), encryption-key recovery and
  compatibility with databases written by the original Hive 2.2.3
- Backup v1/v2/v3 restore, rollback, merge and newer-schema rejection
- PIN normalization, escalating lockout, biometrics and the app-switcher
  privacy cover
- Cubit state transitions and typed failures
- WCAG contrast, tap targets and 200 % text scale on every tab, in Arabic and
  English, light and dark
- Golden images of core widgets (RTL/LTR, light/dark)
- Add → history → delete → undo on an Android emulator

The [Flutter Quality Checks](https://github.com/Khaled-shahien/masrofy_app/actions/workflows/flutter-quality.yml)
workflow enforces formatting, `flutter analyze --fatal-infos`, generated-code
freshness, all tests with a coverage gate (domain and cubits ≥ 80 %), goldens
on Windows, an obfuscated Android App Bundle, an iOS build without code
signing, and emulator integration tests.

### Validation commands

```sh
dart format --output=none --set-exit-if-changed lib test integration_test tool
flutter analyze --fatal-infos
flutter test --coverage
dart run tool/coverage_gate.dart coverage/lcov.info 80
flutter test integration_test   # needs a device or emulator
```

Golden images are generated on Windows: review changes with
`flutter test --tags golden` and regenerate deliberately with
`--update-goldens`.

Performance benchmark (5,000 encrypted records):

```sh
flutter test tool/benchmarks/decode_benchmark_test.dart
```

## Releasing

Release builds are always obfuscated and keep their Dart symbols outside the
app:

```sh
tool/build_release.sh android     # Play Store .aab
tool/build_release.sh ios         # App Store .ipa (macOS)
pwsh tool/build_release.ps1       # Windows, Android .aab
```

Each script runs format/analyze/test first, then builds with
`--obfuscate --split-debug-info=build/symbols/<target>/<version>` and stamps
`MASROFY_VERSION`. **Archive the `build/symbols` folder for every shipped
version** (never commit it): it is required to read stack traces.

Versioning: bump `version:` in `pubspec.yaml` for every store upload
(`major.minor.patch+build`; the build number must always increase).

### Android signing

Create `android/key.properties` from `android/key.properties.example` (or set
the `MASROFY_ANDROID_*` environment variables). Release builds refuse to run
without signing; only CI may build unsigned bundles
(`MASROFY_ALLOW_UNSIGNED_RELEASE=true`). The real properties file and
keystores are git-ignored.

### iOS signing

Open `ios/Runner.xcworkspace` in Xcode, select the team for the `Runner`
target and keep automatic signing. The app ships a `PrivacyInfo.xcprivacy`
manifest and declares Arabic and English localizations.

### Diagnostics

Masrofy has no remote crash reporting by design. Errors are recorded locally
(error type and stack trace only, digits scrubbed, no financial data) and a
user can share them from **Settings → Export diagnostics**. Release logs
contain obfuscated names; symbolize them with the archived symbols:

```sh
flutter symbolize -i <stack trace file> -d build/symbols/android/<version>/app.android-arm64.symbols
```

## Engineering challenges

- Preserving valid financial records during versioned storage migrations
- Rolling back safely when a restore operation fails midway
- Keeping category, wallet, budget, and transaction rules in the domain layer
- Protecting encryption and app-lock material without storing a PIN in plain text
- Supporting both Arabic RTL and English layouts across screen sizes
- Generating Excel and PDF output without exposing sensitive filenames
- Coordinating multiple reactive data streams in reports and balance summaries

## Project status

A production-readiness pass is documented in [`docs/`](docs/):
[`AUDIT.md`](docs/AUDIT.md), [`DECISIONS.md`](docs/DECISIONS.md),
[`CHANGELOG_PRODUCTION.md`](docs/CHANGELOG_PRODUCTION.md),
[`FINAL_REPORT.md`](docs/FINAL_REPORT.md) and the owner's to-do list in
[`HUMAN_ACTIONS.md`](docs/HUMAN_ACTIONS.md). The December 2026 redesign and repair
pass is in
[`COMPLETE_APP_TRANSFORMATION_REPORT.md`](docs/COMPLETE_APP_TRANSFORMATION_REPORT.md).

Next steps:

- Store listing assets (screenshots in this README come from the built-in sample data)
- Password-protected backups (DECISIONS D-009)
- Dedicated releases for `flutter_secure_storage` 11 and `file_picker` 13
  (DECISIONS D-018, D-019)
- Profile on a low-end physical Android device

No public store release, APK, or hosted demo is claimed at this time.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
For Flutter roles, project collaboration, or code-review enquiries:

- [GitHub](https://github.com/Khaled-shahien)
- [LinkedIn](https://www.linkedin.com/in/khaled-shahien/)
