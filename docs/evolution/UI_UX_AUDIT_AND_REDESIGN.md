# UI and UX Audit and Redesign

The findings U-1 to U-10 are in `PROJECT_DISCOVERY_AND_BASELINE_REPORT.md`,
section 4. This page says what was decided, what changed and how to keep it that
way.

## 1. Direction

**A calm notebook with one strong page.** Every screen has one answer. It sits on
a deep-teal card with large figures; everything else is quiet.

- **Teal** carries the brand and the main action.
- **Sand** marks progress and the friendly secondary action. It is never a
  warning.
- **Green, red, amber and blue** keep a fixed meaning: income, spending, warning,
  information. They are not used as decoration.
- The eight-pointed star pattern on the main card is drawn in code, costs no
  image, and is almost invisible on purpose.

## 2. Design system

| Part | Where | Rule |
|---|---|---|
| Colours | `core/theme/app_palette.dart` | Hand-tuned light and dark schemes, not generated from one seed. |
| Meaning colours | `core/theme/masrofy_theme_extension.dart` | Read through `context.appColors`. |
| Type | `core/theme/app_typography.dart` | Noto Sans and Noto Sans Arabic from the package, one scale for both languages. |
| Spacing, radii, durations, breakpoints | `core/theme/app_design_tokens.dart` | 4-point grid; radii 10, 14, 20, 28. |
| `HeroCard` | `widgets/layout/hero_card.dart` | One per screen. |
| `GroupedCard`, `GroupedRow` | `widgets/layout/grouped_row.dart` | Rows of one kind share a surface with inset dividers. |
| `SectionHeader`, `IconBadge`, `ProgressBar`, `AppSegmentedControl`, `QuickAction` | `widgets/layout` | Used instead of local copies. |
| Buttons | theme | One filled action per sheet; tonal for the main action of a page; outlined for the rest. |

Cards have no border and no shadow: the page is slightly grey, the card is
white (or one step lighter in dark).

## 3. What changed per screen

| Screen | Before | Now | Finding |
|---|---|---|---|
| Shell | App name on every tab, page title repeated below | The bar says where you are; the Add button shrinks while reading | U-4 |
| Home | Equal outlined cards | Balance, safe to spend, this month, then details | U-1, U-2 |
| Add | Category dropdown, full-width switches | One line of text, category grid, details folded away | U-7 |
| Activity | Badge and delete button in each row, open filters | Clean rows grouped by day, swipe to delete with undo, filters in a sheet with a count | U-5, U-6 |
| Accounts | A card per group | One list, total on top, money over time below | U-8 |
| Plan | Same figures twice | One progress line per item, debts and circles together | U-8 |
| Reports | Filters first | Result first, filters in a sheet | U-6 |
| Settings | One long list | Titled groups with icons | U-9 |
| Onboarding | Icon and text | A picture of the real app on each page | U-10 |
| New | – | Money ahead, month in review, money circles | – |

## 4. States and motion

- Loading: skeletons shaped like the content. Empty: what the page is for and
  one action. Error: what failed and "Try again". Load errors keep old data.
- Movement explains a change (sheet, page, chart) and lasts 160 to 360 ms. With
  "reduce motion" on it is removed.
- Deleting always offers undo. Deleting data that affects balances asks first.

## 5. Accessibility

Checked by automated tests in Arabic and English, light and dark:

- tap targets of at least 48 dp, labels on every control, text contrast;
- no overflow at 200 % text on a 360 × 780 screen;
- the hero card's contrast is calculated against its gradient
  (`test/core/theme/hero_contrast_test.dart`).

Charts have a text summary for screen readers. The turns of a circle are read as
one sentence instead of ten numbers. Colour is never the only signal: overdue,
paid and settled also have an icon and words.

**Not checked:** TalkBack and VoiceOver by a person, and tests with real users.

## 6. Wording rules

- Everyday Egyptian Arabic, no banking terms; buttons say what they do.
- Arabic digits in Arabic, "،" between details; " · " in English.
- A number is explained where it is shown, not in a help page.
