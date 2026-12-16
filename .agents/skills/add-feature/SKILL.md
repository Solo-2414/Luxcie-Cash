---
name: add-feature
description: Scaffold or extend a feature using the project's feature-first structure (presentation, application, domain, repository). Use when creating a new feature folder, screen, provider, or repository.
---

# Add a feature

Before writing code, read the matching requirement IDs in `docs/requirements.md` and list them in your plan.

## Structure

For feature `<name>`, create only what the task needs:

```
lib/features/<name>/
  domain/        immutable models + repository interface (no Drift/Supabase types)
  application/   Riverpod providers and controllers
  presentation/  screens and small widgets
lib/data/repositories/<name>_repository.dart   implementation, local DB only
```

## Rules

- UI calls providers; providers call repository interfaces; repositories use Drift DAOs.
- Models are immutable. Money fields are integer centavos using the `Money` helper.
- Add a route in `lib/app/` only if the task includes a screen.
- Keep widgets small; extract instead of long `build` methods.
- Add tests: repository tests against an in-memory Drift database, plus unit tests for any logic.

## Finish

Run `$verify`. Summarize files created or changed and how to try the feature by hand.
