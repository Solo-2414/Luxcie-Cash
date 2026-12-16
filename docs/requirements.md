# Luxcie Requirements

> Working title is Luxcie.
> Status: draft v0.1. Update this file as decisions change; it is the source of truth for scope.

## 1. Overview

A local-first mobile money tracker (Android first, iOS-ready) for people who manage money together: couples, families, roommates, or any group. Each person can keep private wallets, share others, and control who can view or edit. The app works fully offline and syncs when a connection is available.

### 1.1 Goals
- Let multiple people track money together with clear control over what is shared and what is private.
- Work fully offline; sync automatically when online.
- Handle both **pooled** money (shared visibility, no debts) and **split** expenses (who owes whom).
- Be store-ready from the start (Google Play first, App Store later).
- Serve as a high-quality portfolio project: clean architecture, tests, CI, and documented decisions.

### 1.2 Non-goals (for now)
- No bank account linking or open banking (manual entry only).
- No web app. Native mobile only.
- No investment tracking, tax features, or multi-currency conversion in the MVP.
- No in-app payments or money transfers between people.

## 2. Users and roles

A **Space** is a group of people sharing a tracker. A person can belong to several Spaces (for example "Us", "Family", "Trip").

| Role   | Description |
|--------|-------------|
| Owner  | Manages the Space: members, roles, settings, deletion. Full edit rights. |
| Editor | Can add and edit shared data in the Space. |
| Viewer | Read-only access to shared data. Can send an **edit request** to the Owner. |

Rules:
- Every Space has at least one Owner.
- Roles can be changed by an Owner at any time. Changes apply on the member's next sync.
- Private wallets are visible only to their creator, regardless of role.

## 3. Glossary

| Term | Meaning |
|------|---------|
| Space | A group sharing a tracker (couple, family, etc.). |
| Wallet | A place money lives or is tracked: cash, e-wallet, bank, envelope. Belongs to a Space. Either Shared or Private. |
| Transaction | An income, expense, or transfer in a wallet. |
| Visibility | Shared (visible to all members) or Private (visible only to its creator). |
| Split | An expense divided among members, creating balances between them. |
| Settlement | A recorded payment that reduces what one member owes another. |
| Pooled mode | Space setting: money is shared; no debts are tracked. |
| Split mode | Space setting: expenses can be split and balances tracked. |

## 4. Functional requirements

Priority: **MVP** (first usable release), **V1** (before store release), **Later**.

### 4.1 Accounts and Spaces
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-AUTH-1 | Sign up and log in with email and password. | MVP |
| FR-AUTH-2 | Sign in with Google. | V1 |
| FR-AUTH-3 | Password reset by email. | V1 |
| FR-AUTH-4 | Delete account and associated data from inside the app. | V1 |
| FR-SPACE-1 | Create a Space with a name and currency (default PHP). | MVP |
| FR-SPACE-2 | Invite members by link or code. | MVP |
| FR-SPACE-3 | Owner can change member roles and remove members. | MVP |
| FR-SPACE-4 | A user can belong to multiple Spaces and switch between them. | MVP |
| FR-SPACE-5 | Owner chooses Space mode: Pooled or Split. | V1 |
| FR-SPACE-6 | Leave a Space; the last Owner must transfer ownership or delete the Space. | V1 |

### 4.2 Wallets
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-WAL-1 | Create, rename, archive wallets in a Space. | MVP |
| FR-WAL-2 | Mark a wallet as Shared or Private at creation. | MVP |
| FR-WAL-3 | Show the opening balance plus visible income minus visible expenses. | MVP |
| FR-WAL-4 | Transfer between wallets (recorded as paired transactions). | V1 |

### 4.3 Transactions
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-TXN-1 | Add a transaction: amount, type (income/expense), category, wallet, date, note, paid by. | MVP |
| FR-TXN-2 | Edit and delete transactions (soft delete). | MVP |
| FR-TXN-3 | Transactions inherit wallet visibility; a transaction may be overridden to Private. | MVP |
| FR-TXN-4 | Search and filter by date range, category, wallet, member, and text. | V1 |
| FR-TXN-5 | Recurring transactions and bill reminders. | V1 |
| FR-TXN-6 | Attach a receipt photo. | Later |
| FR-TXN-7 | Android notification/SMS auto-capture for e-wallets and banks (on-device parsing). | Later |

### 4.4 Categories, budgets, goals
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-CAT-1 | Default categories plus custom categories per Space. | MVP |
| FR-BUD-1 | Monthly budget per category with progress display. | V1 |
| FR-BUD-2 | "Safe to spend" number for the day or month based on budgets and bills. | V1 |
| FR-GOAL-1 | Shared savings goals with contributions and progress. | V1 |

### 4.5 Permissions and requests
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-PERM-1 | Enforce the permission matrix (section 5) on the server, not only in the UI. | MVP |
| FR-PERM-2 | A Viewer can send an edit request; an Owner approves or denies. | V1 |
| FR-PERM-3 | Per-wallet role overrides (for example edit one wallet, view the rest). | Later |
| FR-PERM-4 | Audit log shows who created, changed, or deleted a record and when. | V1 |

### 4.6 Splitting and settling up
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-SPLIT-1 | In Split mode, mark an expense as split among selected members. | V1 |
| FR-SPLIT-2 | Split rules: equal, percentage, exact amounts. Rounding handled deterministically (see 6.2). | V1 |
| FR-SPLIT-3 | Show running balances between members (who owes whom). | V1 |
| FR-SPLIT-4 | Record a settlement; balances update. | V1 |
| FR-SPLIT-5 | Split by income ratio. | Later |

### 4.7 Reports and data
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-REP-1 | Monthly summary: income, expenses, net, by category. | MVP |
| FR-REP-2 | Charts: spending by category, trend over time. | V1 |
| FR-REP-3 | Export transactions to CSV. | V1 |

### 4.8 Offline and sync
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-SYNC-1 | All features that do not require a server (viewing, adding, editing) work offline. | MVP |
| FR-SYNC-2 | Changes sync automatically when a connection is available. | V1 |
| FR-SYNC-3 | Visible sync status (synced, pending, offline, error). | V1 |
| FR-SYNC-4 | Conflicts resolved deterministically (see 7.3) and recorded in the audit log. | V1 |

### 4.9 Nice-to-have hooks (portfolio differentiators, pick later)
- Life-hours pricing (expense shown as hours of work).
- Mood tag on transactions with spending insights.
- What-if simulator for savings goals.
- App lock with biometrics; home-screen widget; dark mode.

## 5. Permission matrix

| Action | Owner | Editor | Viewer |
|--------|:-----:|:------:|:------:|
| View shared wallets and transactions | yes | yes | yes |
| Add or edit shared transactions | yes | yes | no |
| Delete shared transactions | yes | own only | no |
| Create shared wallets | yes | yes | no |
| Manage members and roles | yes | no | no |
| Change Space settings and mode | yes | no | no |
| Send edit request | n/a | n/a | yes |
| View another member's private wallet | no | no | no |
| Manage own private wallets and transactions | yes | yes | yes |

Note: a Viewer can still keep private wallets of their own in the Space. "Viewer" restricts shared data only.

## 6. Data rules

### 6.1 Entities
`users`, `spaces`, `space_members` (role), `edit_requests`, `wallets` (space, visibility, owner), `transactions` (wallet, amount, type, category, date, paid_by, visibility_override, is_split), `split_shares` (transaction, member, amount), `settlements`, `categories`, `budgets`, `goals`, `goal_contributions`, `audit_log`.

Every synced table has: `id` (UUID created on the device), `created_at`, `updated_at`, `deleted_at` (soft delete), `created_by`, `updated_by`.

### 6.2 Money handling
- Amounts are stored as **integers in the smallest currency unit** (centavos). Never use floating point for money.
- Currency code is stored per Space.
- Split rounding: divide in integer units; distribute the remainder one unit at a time in a fixed, deterministic member order so shares always sum exactly to the total.

### 6.3 Wallet visibility and balances
- Wallet visibility is fixed at creation. A private wallet is visible only to its creator.
- A transaction's `visibility_override` is either `null` (inherit wallet visibility) or `private` (visible only to its creator). An override cannot make a private wallet's contents shared.
- Compute each member's balance from the opening balance and only the non-deleted transactions that member can see. Members may see different balances for the same shared wallet. Never include private amounts in another member's total.

### 6.4 Removal and transaction history
- Archiving is the only way users remove wallets. It is reversible and behaves identically whether or not the wallet has private transactions.
- Internal cleanup may soft-delete a wallet only if no stored transaction references it. Count all references, including private and soft-deleted rows. Never report a reason for skipping cleanup. V1 does not track previous wallet IDs after a transaction moves.
- Authorized users can soft-delete a category regardless of usage. It disappears from category lists and cannot be assigned to new or other transactions. Existing transactions retain their category ID and name, remain editable, and continue to count toward visible balances.

## 7. Sync design

### 7.1 Approach
Local-first. The app reads and writes a local SQLite database (Drift). A sync layer (PowerSync) replicates changes with Supabase Postgres when online.

### 7.2 Security
- Row-Level Security (RLS) in Postgres enforces visibility and roles.
- Private data must never be sent to other members' devices (enforced by sync rules and RLS, not by hiding it in the UI).
- The UI also hides disallowed actions, but the server is the authority.

### 7.3 Conflicts
- Default: last-write-wins per record using `updated_at`, with ties broken by a deterministic rule.
- Deletions are soft deletes and win over edits made earlier than the deletion.
- Any overwritten change is recorded in the audit log.
- If the server rejects a write (for example a Viewer edit), the app rolls it back locally and tells the user.

## 8. Non-functional requirements

| ID | Requirement |
|----|-------------|
| NFR-1 | Core screens open in under 1 second on a mid-range Android phone with a few thousand transactions. |
| NFR-2 | App is fully usable offline for all non-account-management actions. |
| NFR-3 | Data in transit is encrypted (TLS). Local database encryption is evaluated for V1. |
| NFR-4 | Secrets and keys are never committed to the repository. |
| NFR-5 | Money math, split logic, and permission rules have automated tests. |
| NFR-6 | App follows accessibility basics: readable contrast, scalable text, labeled controls. |
| NFR-7 | Free-tier backend usage is sufficient for personal use. |
| NFR-8 | Privacy policy and in-app account deletion exist before any store release. |

## 9. Architecture summary

| Layer | Choice |
|-------|--------|
| App | Flutter (Dart), Android first |
| State management | Riverpod |
| Navigation | go_router |
| Local database | Drift (SQLite) |
| Backend | Supabase (Postgres, Auth, RLS) |
| Sync | PowerSync |
| CI | GitHub Actions: format, analyze, test on every push |

Code structure is feature-first with a repository layer between UI and data sources (details in `.github/copilot-instructions.md`).

## 10. Milestones

1. **Foundation:** Flutter project, folder structure, lints, CI, Drift setup.
2. **Local MVP:** wallets, categories, transactions, monthly summary, all offline with a single local user.
3. **Accounts and Spaces:** Supabase auth, create Space, invite members, roles.
4. **Sync:** PowerSync integration, sync status, conflict handling.
5. **Permissions:** RLS policies, shared vs private, Viewer restrictions, tests proving them.
6. **Collaboration extras:** edit requests, audit log, budgets, goals.
7. **Split and settle:** split rules, balances, settlements.
8. **Store readiness:** release signing, account deletion, privacy policy, app icon and listing, device testing.

## 11. Open questions

- App name and branding.
- Which "differentiator" from 4.9 to build first (if any).
- Whether local database encryption is worth the added complexity before release.
- PowerSync hosting: hosted service or self-hosted (check current docs and limits).
- Final category list and default currency handling for non-PHP users.
