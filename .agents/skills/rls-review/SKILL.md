---
name: rls-review
description: Write or review Row-Level Security policies, sync rules, and permission logic against the project's permission matrix. Use for any change touching roles, visibility, or who can read or write data.
---

# RLS and permission review

Source of truth: the permission matrix and visibility rules in `docs/requirements.md` (sections 5 and 7).

## Checklist

For every table touched, confirm:

1. RLS is **enabled** on the table.
2. **Private data never reaches other members**: private wallets and private-override transactions are readable only by their creator, regardless of role (including Owner).
3. **Viewer** cannot insert, update, or delete shared data. Viewers may manage their own private wallets and transactions.
4. **Editor** can add/edit shared data; delete only their own records.
5. **Owner** alone manages members, roles, and Space settings.
6. Policies check **membership in the Space** and use the authenticated user id, never a value supplied by the client.
7. Soft-deleted rows follow the same visibility rules.
8. PowerSync sync rules match the RLS policies (data not allowed by RLS is not synced).

## Output

- The SQL for policies in `supabase/migrations/`.
- A test matrix: for each role (Owner, Editor, Viewer, non-member) and each action (select, insert, update, delete) on shared and private rows, the expected result. Provide runnable SQL or test steps, not just prose.
- A list of anything you could not verify, so the user can test it manually.

Never weaken a policy to make a test or feature work. If a requirement seems to need that, stop and ask.
