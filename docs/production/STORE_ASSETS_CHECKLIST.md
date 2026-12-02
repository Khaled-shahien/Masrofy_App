# Store Assets Checklist

| Asset | Spec | Status |
|---|---|---|
| App icon (Play) | 512×512 PNG, 32-bit, ≤ 1 MB | Source exists (`assets/images/branding/masrofy_launcher_icon.png`); export at 512² (owner) |
| App icon (Apple) | 1024×1024, no alpha | Generated in `ios/Runner/Assets.xcassets` by flutter_launcher_icons; verify in Xcode |
| Feature graphic (Play) | 1024×500 | ⛔ to design (owner) |
| Phone screenshots (Play) | ≥ 2 (up to 8), 16:9 or 9:16, 320–3840 px | ⛔ owner (plan below) |
| iPhone screenshots | 6.9" (1320×2868) required; 6.5" optional | ⛔ owner |
| Privacy policy URL | Public HTTPS page | ⛔ owner (text ready) |
| Support email / URL | Required by both stores | ⛔ owner |

## Screenshot plan (Arabic first, then English)
Capture these with **sample data loaded**, so no real data appears, and with the tour finished:
1. Home: total balance, month summary, insights.
2. Add expense sheet with a split across categories.
3. Accounts with Egyptian wallets.
4. Plan: budgets (monthly + weekly) with progress.
5. Activity: calendar month.
6. Reports: category chart.
7. Settings: backup with password, app lock.

Caption ideas: "فلوسك كلها في مكان واحد" / "قسّم الفاتورة على فئات" / "ميزانية أسبوعية وتنبيه قبل ما تعدّي" / "خصوصيتك: من غير إنترنت ولا حساب".

Do not show third-party logos (Vodafone, e&, InstaPay…) in store graphics.
