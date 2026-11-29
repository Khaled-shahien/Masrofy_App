# Phase 3 — Design System

The existing system (`lib/core/theme/app_design_tokens.dart`, `app_theme.dart`, `masrofy_theme_extension.dart`) is kept and extended, not replaced: it already passes WCAG AA contrast, 48 dp targets and 200 % text-scale tests in both themes.

## Tokens
- **Spacing:** 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40 · 48.
- **Radii:** 8 (chips) · 12 (cards) · 16 (sheets) · pill.
- **Motion:** 160 ms fast · 240 ms standard · 360 ms emphasized; `easeOutCubic`; disabled when the platform requests reduced motion.
- **Color:** teal brand seed `#006D77`; semantic `income`, `expense`, `warning` in the theme extension. Account colors come from a fixed, contrast-checked palette.
- **Type:** Noto Sans Arabic / Noto Sans; money uses tabular figures.

## Components added
| Component | Rules |
|---|---|
| `AccountAvatar` | Icon on tinted circle; preset brand colors are approximations, not logos (no trademark assets). |
| `BalanceText` | Uses the shared money formatter and privacy masking; negative balances show a minus sign and the label "owed" for cards — never color alone. |
| `ProgressLine` | Goals and budgets; percentage text always shown next to the bar. |
| `StatusChip` | Overdue / Due soon / Paid / Settled — icon + text + color. |
| Section header | Title + optional trailing action, consistent across Plan screens. |

## States
Every list screen uses the existing `EmptyState`, `LoadingSkeleton` and `LoadErrorView` widgets. Destructive actions use confirmation dialogs; reversible actions use undo snackbars.

## Copy
Respectful and calm: "You have EGP 1,200 left", "Over by EGP 300", "Fully repaid", "Goals are virtual — no money is moved".
