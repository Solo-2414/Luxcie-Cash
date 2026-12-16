## UI skills and precedence

`docs/design.md` is the source of truth for Luxcie's look. If any skill disagrees with it, `docs/design.md` wins. In particular, do not replace our explicit color tokens with `ColorScheme.fromSeed()` or dynamic color, do not switch the bundled Inter font to Roboto, and do not change our radii, spacing, or flat-surface rules because a skill suggests different values.

- `$frontend-ui-standards`: use for every UI change (new screens, widgets, visual fixes, refactors). Search for an existing shared widget before creating a new one; all colors, type, spacing, and radii come from theme tokens; shared widgets live in `lib/core/widgets/`.
- `$material-3`: use only when I ask, or when choosing or implementing a Material 3 component in Flutter. Ignore its Jetpack Compose and web guidance. Read only the reference files you need.
- `$apple-design`: use only when I ask, as a review-only UX and accessibility audit. Do not edit code during a review, and do not apply iOS-specific styling (Liquid Glass, SF fonts, iOS navigation patterns) to this Android-first app. Load only the few reference pages relevant to the screen.
