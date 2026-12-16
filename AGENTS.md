# Luxcie — AGENTS.md

Scope and features live in `docs/requirements.md`. If this file and that one disagree, stop and ask.

## Project

Local-first shared money tracker for couples, families, and groups. Flutter, Android first, iOS later. Native mobile only, no web build. Users belong to **Spaces**, keep **Wallets** (Shared or Private), and have roles: Owner, Editor, Viewer. Works fully offline; syncs when online.

## Stack (do not substitute or add dependencies without asking)

Flutter (Dart, null-safe) · Riverpod · go_router · Drift (SQLite) · Supabase (Postgres, Auth, RLS) · PowerSync · GitHub Actions.
Supabase and PowerSync arrive in later milestones; do not set them up early.

## Architecture

```
lib/
  app/          shell, routing, theme
  core/         money helpers, errors, constants
  data/         local/ (Drift), remote/, repositories/
  features/<name>/{presentation,application,domain}
```

- Features: `home`, `auth`, `spaces`, `wallets`, `transactions`, `budgets`, `goals`, `splits`, `reports`.
- UI -> providers -> repositories. UI never touches Drift or Supabase directly.
- UI gets data only through Riverpod providers that watch the repository providers. Never cache a repository stream. Rebuild subscriptions when the current user or active Space changes.
- UI follows docs/design.md. No hard-coded colors; use theme tokens. Reuse shared widgets from lib/core/widgets/.
- Repositories read and write the **local database only**; the sync layer moves data to and from the server.
- Domain models are plain immutable Dart classes, independent of Drift/Supabase types.

## Money rules (critical)

- Money is an **integer in the smallest unit** (centavos). Never `double`.
- Use the `Money` helper in `lib/core/money/`. Format to strings only in the UI layer.
- Splits: integer division, remainder distributed one unit at a time in a fixed member order, so shares always sum to the total.
- Every money calculation needs unit tests, including rounding edge cases.

## Data and sync rules

- Synced tables have `id` (UUID made on device), `created_at`, `updated_at`, `deleted_at`, `created_by`, `updated_by`.
- Never hard-delete synced rows; set `deleted_at` and filter in queries. Always update `updated_at`/`updated_by`.
- Conflicts: last-write-wins per record; deletion beats earlier edits; overwritten changes go to `audit_log`.
- Schema changes need a new Drift migration. Never edit a shipped migration. Supabase SQL lives in `supabase/migrations/`.

## Security

- The server is the authority: Row-Level Security and PowerSync sync rules enforce permissions. Hiding UI is not security.
- Private wallets/transactions must never sync to other members' devices.
- Never commit secrets, keys, or keystores. Only the public Supabase URL and anon key may be referenced, loaded from config.

## UI skills and precedence

`docs/design.md` is the source of truth for Luxcie's look. If any skill disagrees with it, `docs/design.md` wins. In particular, do not replace our explicit color tokens with `ColorScheme.fromSeed()` or dynamic color, do not switch the bundled Inter font to Roboto, and do not change our radii, spacing, or flat-surface rules because a skill suggests different values.

- `$frontend-ui-standards`: use for every UI change (new screens, widgets, visual fixes, refactors). Search for an existing shared widget before creating a new one; all colors, type, spacing, and radii come from theme tokens; shared widgets live in `lib/core/widgets/`.
- `$material-3`: use only when I ask, or when choosing or implementing a Material 3 component in Flutter. Ignore its Jetpack Compose and web guidance. Read only the reference files you need.
- `$apple-design`: use only when I ask, as a review-only UX and accessibility audit. Do not edit code during a review, and do not apply iOS-specific styling (Liquid Glass, SF fonts, iOS navigation patterns) to this Android-first app. Load only the few reference pages relevant to the screen.

## Code style

- `flutter analyze` must be clean; run `dart format` before finishing.
- Prefer `final`/`const` and immutable models. No `print`; use a logger. No empty `catch`.
- Name by domain: `Wallet`, `Transaction`, `SplitShare`, `Settlement`, `Space`.

## Skills (in `.agents/skills/`)

- `$verify` — run before declaring any task done.
- `$add-feature` — when creating a new feature folder or screen.
- `$drift-migration` — any change to local database tables.
- `$rls-review` — any change to RLS policies, sync rules, or permission logic.

## How to work

- One small, scoped task at a time. For anything large, give a short plan and do only the first step.
- State which files you will create or change before editing.
- Do not refactor unrelated code or add features outside the requirements.
- Definition of done: `$verify` passes, and you tell me how to check the change by hand.
- If something is unclear or conflicts with `docs/requirements.md`, ask instead of guessing.

## Local environment (Windows)

Run this setup in each new PowerShell session before Flutter, Dart, or Android commands. Keep Gradle and temporary build files on F:.

```powershell
$env:Path = "F:\MoneyTrackerTools\flutter\bin;$env:Path"
$env:ANDROID_HOME = 'F:\MoneyTrackerTools\android-sdk'
$env:GRADLE_USER_HOME = 'F:\MoneyTrackerTools\gradle'
$env:TEMP = $env:TMP = "$env:GRADLE_USER_HOME\.tmp"
New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null
```

## Commands

```
flutter pub get
dart run build_runner build
dart format .
flutter analyze
flutter test
flutter run
```

## Current phase

**Milestone 2: Local MVP** (update this line as milestones complete).
