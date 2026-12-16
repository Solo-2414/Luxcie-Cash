# Luxcie Design Brief

Minimal, modern, calm. Blue and light blue on lots of white space. Money apps should feel trustworthy and quiet, not busy. Follow this file for every screen; if something is missing, ask before inventing a new style.

## Principles

1. **One thing per screen.** Show the most important number or action first; push the rest down or behind a tap.
2. **Space over decoration.** Use whitespace and type size for hierarchy, not borders, shadows, or extra colors.
3. **Blue is the brand, not the signal.** Blue marks actions and focus. Income and expense get their own meaning colors (below).
4. **Numbers are the hero.** Amounts are large, aligned, and easy to scan.
5. **Works offline, says so calmly.** Sync and error states are small, clear, and never alarming unless data is at risk.

## Color tokens

Define all colors once as tokens in `lib/app/theme/` (a `ColorScheme` plus a `ThemeExtension` for extras). **No hard-coded colors in widgets.**

### Light

| Token | Hex | Use |
|-------|-----|-----|
| `primary` | `#2563EB` | Buttons, active nav, key accents |
| `primaryDeep` | `#1D4ED8` | Pressed states, gradient start |
| `accent` | `#38BDF8` | Fills, highlights and chart marks only |
| `accentSoft` | `#E0F2FE` | Chips, selected backgrounds, soft fills |
| `background` | `#F8FAFC` | Screen background |
| `surface` | `#FFFFFF` | Cards, sheets |
| `surfaceTint` | `#EFF6FF` | Subtle section backgrounds |
| `outline` | `#E2E8F0` | Dividers, 1px borders |
| `textPrimary` | `#0F172A` | Main text |
| `textSecondary` | `#475569` | Labels, hints |
| `income` | `#0F766E` | Income text |
| `incomeIndicator` | `#0D9488` | Non-text indicators such as icons and chart marks |
| `expense` | `#E11D48` | Expense accents (amounts stay `textPrimary` with a minus sign; use this for indicators only) |
| `warning` | `#D97706` | Budget nearly used, sync pending |
| `error` | `#DC2626` | Errors |

### Dark

| Token | Hex |
|-------|-----|
| `primary` | `#60A5FA` |
| `primaryDeep` | `#3B82F6` |
| `accent` | `#7DD3FC` |
| `accentSoft` | `#12304F` |
| `background` | `#0B1220` |
| `surface` | `#111A2E` |
| `surfaceTint` | `#16233D` |
| `outline` | `#23324D` |
| `textPrimary` | `#E2E8F0` |
| `textSecondary` | `#94A3B8` |
| `income` | `#2DD4BF` |
| `incomeIndicator` | `#2DD4BF` |
| `expense` | `#FB7185` |
| `warning` | `#FBBF24` |
| `error` | `#F87171` |

Support light and dark from the start, following the system setting (`ThemeMode.system`). Verify text contrast meets WCAG AA (4.5:1 for body text) in both modes.

Light-mode income text uses `#0F766E` for 5.47:1 on white card surfaces and 5.23:1 on the screen background. The original teal `#0D9488` reaches only 3.74:1 on white, so reserve it for non-text indicators. Never use `accent` as text on light backgrounds. Use it only for fills, highlights and chart marks.

### Gradient
Use the signature gradient from top left to bottom right on the main balance card, optionally on the empty-state icon or splash, and nowhere else. Keep all card text solid white (`#FFFFFF`). These deeper blue stops preserve contrast without an overlay or scrim.

| Theme | `balanceStart` | `balanceEnd` | White text contrast, start to end |
|---|---|---|---|
| Light | `#1D4ED8` | `#0378AF` | 6.70:1 to 4.87:1 |
| Dark | `#1E40AF` | `#036992` | 8.72:1 to 6.11:1 |

Require at least 4.5:1 for small labels and 3:1 for large amounts across the full gradient.

## Typography

- Bundle Inter as a variable font asset with its SIL Open Font License. All weights load offline.
- Amounts use **tabular figures** (`FontFeature.tabularFigures()`) so digits line up.
- Scale (sp): Display 36 / Headline 24 / Title 18 / Body 16 / Label 13. Weights: 400 body, 500 labels, 600 titles, 700 big amounts.
- Respect the system text scale; layouts must not break at large sizes.

## Shape, spacing, elevation

- Material 3 (`useMaterial3: true`).
- Spacing on a 4-point grid: 4, 8, 12, 16, 24, 32. Screen padding 20.
- Corner radius: cards 20, inputs and buttons 14, chips and pills fully rounded, bottom sheets 28 on top corners.
- Flat by default: no shadows. Separate with whitespace, `surfaceTint`, or a 1px `outline`. A very soft shadow is allowed only on the floating action button.

## Components and patterns

- **Navigation:** bottom navigation with 3 to 4 items (Home, Transactions, Wallets, Reports), outlined icons, filled when selected, `accentSoft` indicator pill. Spaces switch from the Home header later.
- **Home:** greeting-free header, a large balance card with the signature gradient and white text, then recent transactions in plain list rows.
- **Add transaction:** floating action button opens a full-screen entry with a large amount display at the top, income/expense toggle as a segmented control, category chips below, then wallet, date, and note. Big numeric entry; avoid tiny text fields.
- **Lists:** rows with a soft circular icon (`accentSoft` background), title, secondary line, and right-aligned amount. No heavy dividers; use spacing.
- **Amounts:** format as `₱1,234.50`. Expenses show a minus sign and stay in `textPrimary`; income uses the `income` color with a plus sign. Never rely on color alone.
- **Shared vs private:** a small, quiet icon (people for shared, lock for private) near the wallet or transaction name. Same icons everywhere.
- **Empty states:** one soft icon (gradient allowed), one short sentence, one primary button. No long explanations.
- **Charts:** use a blue ramp (`primaryDeep`, `primary`, `accent`, then `accentSoft`), plus neutral for "other." Label values directly; avoid legends that force matching colors.
- **Sync status:** a small text or icon indicator (synced, pending, offline). Offline is neutral, not an error.
- **Buttons:** one primary filled button per screen; secondary actions as text or tonal buttons. Minimum touch target 48 dp.
- **Motion:** subtle, 150 to 250 ms, ease-out. Animate number changes and sheet transitions; avoid decorative animation.

## Accessibility

- Contrast: AA minimum in light and dark.
- Touch targets at least 48 x 48 dp.
- Every icon-only control has a semantic label.
- Amounts and states are communicated with text or symbols, not color alone.
- Test with large system font and with dark mode before calling a screen done.

## Implementation rules (for the coding agent)

- Theme code lives in `lib/app/theme/` (`app_colors.dart`, `app_theme.dart`, `app_text_styles.dart`, spacing/radius constants).
- Widgets read colors from `Theme.of(context)` or the theme extension, never from literals.
- Shared widgets (amount text, section header, empty state, wallet/transaction row, primary card) go in `lib/core/widgets/` and are reused rather than rebuilt per screen.
- Currency formatting goes through the `Money` helper; widgets do not format amounts themselves.
- Add a screen-level golden or widget test only for key screens; do not over-test layout.
- When a design decision is not covered here, choose the simplest option consistent with these principles and mention it in your summary.
