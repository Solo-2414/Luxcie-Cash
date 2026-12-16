# Copilot Instructions

This file gives Copilot the context it needs. Read it before making changes. Scope and features are defined in `docs/requirements.md`; if this file and that one disagree, ask before proceeding.

## Project summary

A local-first, shared money tracker for couples, families, and groups. Android first, iOS later, native mobile only (no web build). Users belong to **Spaces**, keep **Wallets** that are Shared or Private, and have roles: Owner, Editor, Viewer. The app works fully offline and syncs when online.

## Stack

- Flutter (Dart), null-safe, latest stable
- State management: Riverpod
- Navigation: go_router
- Local database: Drift (SQLite)
- Backend: Supabase (Postgres, Auth, Row-Level Security)
- Sync: PowerSync (between local SQLite and Supabase)
- Tests: `flutter_test`, plus `mocktail` for mocks
- CI: GitHub Actions (format, analyze, test)

Do not add a new dependency without asking first. Prefer what is already in `pubspec.yaml`.

## Architecture

Feature-first folders with a repository layer:

```
lib/
  app/                 # app shell, routing, theme
  core/                # shared utilities: money, errors, result types, constants
  data/
    local/             # Drift database, tables, DAOs
    remote/            # Supabase and PowerSync setup
    repositories/      # repository implementations
  features/
    auth/
    spaces/
    wallets/
    transactions/
    budgets/
    goals/
    splits/
    reports/
      presentation/    # screens, widgets
      application/     # Riverpod providers, controllers
      domain/          # models, repository interfaces
```

Rules:
- UI never talks to Drift or Supabase directly. UI calls providers, providers call repositories.
- Repositories read and write the **local database only**. The sync layer moves data to and from the server. Do not call Supabase from feature code to read or write app data.
- Domain models are plain immutable Dart classes, independent of Drift or Supabase types.
- Keep widgets small. Extract widgets instead of building long `build` methods.

## Money rules (critical)

- Store and calculate money as **integers in the smallest unit** (centavos). Never use `double` for money.
- Use the `Money` helper in `lib/core/money/` for formatting, parsing, and arithmetic. Format to a display string only in the UI layer.
- Currency is a property of the Space.
- Splitting: divide in integer units and distribute the remainder one unit at a time in a deterministic member order so shares always sum exactly to the total.
- Every money calculation (splits, balances, budgets, summaries) must have unit tests, including rounding edge cases.

## Data and sync rules

- Every synced table has: `id` (UUID generated on the device), `created_at`, `updated_at`, `deleted_at`, `created_by`, `updated_by`.
- Never hard-delete synced records. Set `deleted_at` and filter deleted rows in queries.
- Always update `updated_at` and `updated_by` on writes.
- Conflicts: last-write-wins per record, deletion wins over earlier edits, overwritten changes are logged to `audit_log`.
- Schema changes require a Drift migration. Never edit an existing migration after it has shipped; add a new one.
- Keep the Drift schema and the Supabase schema in sync. Supabase SQL lives in `supabase/migrations/`.

## Security and permissions

- The server is the authority. Permissions are enforced with Row-Level Security in Postgres and PowerSync sync rules. Hiding buttons in the UI is not security.
- Private wallets and transactions must never be synced to other members' devices.
- Roles: Owner (full), Editor (edit shared data), Viewer (read-only, can request edit access). See the permission matrix in `docs/requirements.md`.
- Never commit secrets, API keys, or keystores. Use environment configuration and `.gitignore`. Only the public Supabase URL and anon key may be referenced from the app, loaded from config.
- Every RLS policy needs a test or a documented manual test case.

## Code style

- Follow `flutter analyze` with zero warnings. Run `dart format` before finishing.
- Use `final` and `const` wherever possible. Prefer immutable models.
- Name things by domain: `Wallet`, `Transaction`, `SplitShare`, `Settlement`, `Space`.
- Handle errors explicitly. No empty `catch` blocks. Surface user-facing errors with clear messages.
- No `print` statements; use a logger.
- Add short doc comments to public classes and any non-obvious logic.

## Testing

- Unit tests for: money math, split logic, balance calculation, sync conflict rules.
- Repository tests against an in-memory Drift database.
- Widget tests for key screens (add transaction, wallet list).
- When fixing a bug, add a test that fails first.

## How to work on tasks

- Do one small, well-scoped task at a time. If a request is large, propose a short plan and do the first step.
- Before writing code, briefly state which files you will create or change.
- Do not refactor unrelated code or rename things outside the task.
- After a change, say how to verify it (command to run, screen to open).
- If requirements are unclear or conflict with `docs/requirements.md`, ask instead of guessing.
- Prefer the simplest approach that satisfies the requirement; do not add features that are not in the requirements.

## Common commands

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # Drift / codegen
dart format .
flutter analyze
flutter test
flutter run
```

## Current phase

Update this line as the project progresses: **Milestone 1: Foundation** (project setup, folders, lints, CI, Drift).
