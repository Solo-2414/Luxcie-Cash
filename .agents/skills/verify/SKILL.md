---
name: verify
description: Run the project's full check (codegen, format, analyze, tests) and report results. Use before saying any task is done, and after any code change.
---

# Verify

Run these in order from the repo root. Stop at the first failure, fix it, and rerun from that step.

1. `flutter pub get`
2. `dart run build_runner build --delete-conflicting-outputs` (only if Drift tables, annotations, or generated files changed)
3. `dart format .`
4. `flutter analyze` — must report no issues
5. `flutter test` — must pass

Then report:
- Which commands ran and their results (pass or fail, with the failing output if any)
- Anything you could not run, and why
- A short manual check for the user (which screen to open or command to run)

Do not claim a task is complete if any step failed or was skipped. Do not disable lints or delete tests to make checks pass.
