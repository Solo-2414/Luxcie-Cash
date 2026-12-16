---
name: drift-migration
description: Safely change the local Drift (SQLite) schema with a proper migration. Use for any new table, column, index, or change to an existing table.
---

# Drift schema change

1. Identify the change and which requirement it serves in `docs/requirements.md`.
2. Edit the table definitions in `lib/data/local/`.
   - Synced tables must keep: `id` (UUID), `created_at`, `updated_at`, `deleted_at`, `created_by`, `updated_by`.
   - Money columns are integers (centavos), never real/double.
3. Bump `schemaVersion` and add a new migration step. **Never edit a migration that has already shipped.**
4. Regenerate code: `dart run build_runner build --delete-conflicting-outputs`.
5. If the table is synced, note the matching Supabase change needed in `supabase/migrations/` (create the SQL file, or flag it for the user). Local and server schemas must stay in sync.
6. Add or update tests: a migration test from the previous version, and repository tests on an in-memory database.
7. Run `$verify`.

Report: the schema version change, what the migration does, and any server-side follow-up still required.
