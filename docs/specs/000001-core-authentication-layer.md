# Core Authentication Layer

> Tracked in GitHub Issue: [#15](https://github.com/NordGus/nami/issues/15)

## Problem Statement

Nami currently has no authentication or identity layer. Without a core identity and credential system, there is no way for the instance administrator (**Dungeon Master**), everyday human users (**Adventurers**), or automated bots and AI agents (**Familiars**) to identify themselves, sign in securely without passwords, confirm high-risk actions, or be cleanly separated across Web UI, administrative, and API/MCP/CLI boundaries. Because Nami is a self-hosted personal finance platform (≤10 users, single SQLite database) that uses the **Dungeon Master**'s own Gmail for email delivery, the administrator also needs a safe way to bootstrap the instance and regain access even before SMTP is configured.

## Solution

Introduce Nami's core authentication layer built on three pillars:

1. **Character Identity Hierarchy**: A single `Character` identity model with three permanent, flat-sibling mega-roles—**Dungeon Master**, **Adventurer**, and **Familiar**—allowing endpoints and application boundaries to distinguish between human administration, human finance usage, and automated agent access, while giving every **Familiar** an accountable human **Master** and clear audit attribution.
2. **Padlock Credentials & Passwordless Sign-In**: A decoupled `Padlock` credential namespace supporting passwordless magic-link sign-in for humans, standalone time-limited invitations for onboarding, a sudo-only password (with 5-password reuse history) used exclusively for per-action confirmation dialogs and server rake tasks, and 1-to-1 hashed API tokens for **Familiars**.
3. **Clear Boundary Separation**: Top-level DB-backed `Session`s for interactive human Web UI access (with declarative mega-role enforcement) and a separate token-authenticated API boundary exclusively for **Familiars** (synchronously checking that the **Master** is still active).

## User Stories

1. As a **Dungeon Master** setting up a fresh Nami instance, I want to run a one-time bootstrap rake task that prompts for my name, email, and initial sudo password and outputs a one-time magic link, so that I can create the sole **Dungeon Master** account and sign in before email delivery is configured.
2. As a **Dungeon Master**, I want the bootstrap rake task to refuse to run if a **Dungeon Master** already exists, so that nobody can accidentally create a second administrator or overwrite my identity.
3. As a **Dungeon Master** whose SMTP/Gmail configuration is missing or broken, I want to run a server rake task authenticated by my sudo password to generate a one-time magic link, so that I can always reach the web UI to configure or repair email settings.
4. As a **Dungeon Master** locked out of my sudo password without SMTP, I want a server rake task to reset my sudo password, so that I am never permanently locked out of administrative actions.
5. As a **Dungeon Master**, I want to invite a new **Adventurer** by email after confirming my sudo password in a dialog, so that onboarding stays strictly invite-only and protected against unauthorized invites.
6. As an invited person, I want to open my invitation link within 48 hours, provide my display name and initial sudo password, and immediately be signed in as a new **Adventurer**, so that I have a working identity and sudo password from day one.
7. As an invited person whose invitation link is older than 48 hours or already accepted, I want the invitation to be rejected cleanly, so that stale or reused links cannot create accounts.
8. As a human **Character** (**Dungeon Master** or **Adventurer**), I want to request a sign-in magic link by entering my email address and receive a generic confirmation message regardless of whether the email exists, so that sign-in is passwordless and attackers cannot enumerate registered emails.
9. As a human **Character**, I want magic-link sign-in requests to be rate-limited, so that the sign-in endpoint cannot be abused for email flooding or brute force.
10. As a human **Character**, I want each magic link to expire after 15 minutes, be single-use, and invalidate any earlier unused magic links when I request a new one, so that leaked or stale links cannot hijack my session.
11. As a human **Character**, I want my browser session to be stored in the database via a signed `HttpOnly`, `SameSite: :lax`, `Secure` (in production) cookie with both an idle timeout and an absolute maximum lifetime, so that sessions are revocable server-side and expire predictably.
12. As a human **Character**, I want to sign out and immediately destroy my current database session and clear my cookie, so that shared or unattended devices cannot continue using my session.
13. As a human **Character**, I want my email address stored in a deterministically encrypted, normalized `Padlock::Username`, so that login lookup works reliably regardless of casing or whitespace while protecting PII at rest.
14. As a human **Character**, I want to change my `Padlock::Username` only after confirming my sudo password in a dialog and clicking a confirmation link sent to the new email address, so that typos or stolen sessions cannot lock me out or hijack my account.
15. As a human **Character**, I want changing my `Padlock::Username` or `Padlock::Password` to automatically revoke all of my other active sessions, so that any other logged-in device is immediately signed out after a credential change.
16. As a human **Character**, I want to rotate my sudo password after confirming my current sudo password, and be blocked from reusing any of my last 5 passwords, so that my sudo credential stays strong over time.
17. As a human **Character** who forgot my rarely-typed sudo password, I want to reset it through a magic-link verification flow, so that I can recover sudo access without administrator intervention when email is working.
18. As a human **Character**, I want to confirm my sudo password in a dialog before revoking all of my other active sessions, so that an opportunistic attacker cannot silently tamper with my session security.
19. As a **Dungeon Master**, I want to confirm my sudo password in a dialog to massively revoke all active sessions and **Familiar** tokens across the instance, so that I can respond immediately to a security incident.
20. As a **Dungeon Master**, I want to access global administrative endpoints that return `403 Forbidden` to **Adventurers**, so that platform-wide configuration and user management are strictly isolated by mega-role.
21. As an **Adventurer**, I want to soft-delete my own identity after confirming my sudo password in a dialog, so that my credentials, active sessions, and owned **Familiars** are immediately revoked while historical financial records remain intact.
22. As a **Dungeon Master**, I want to soft-delete an **Adventurer** after confirming my sudo password in a dialog, so that I can remove a user from the instance cleanly.
23. As a **Dungeon Master**, I want my own **Dungeon Master** identity to be impossible to delete or deactivate, and all **Character** mega-roles to be immutable after creation, so that the instance can never lose its administrator or silently escalate privileges.
24. As a **Dungeon Master**, I want to re-invite an email address that previously belonged to a soft-deleted **Adventurer** and have it create a brand-new **Adventurer** record, so that returning users can rejoin without corrupting historical audit attribution.
25. As a **Master** (**Dungeon Master** or **Adventurer**), I want to spawn a dedicated **Familiar** for each external client, MCP server, or CLI integration and receive its API token once at creation, so that audit trails clearly identify which tool performed each action.
26. As a **Master**, I want to see each **Familiar**'s non-secret token prefix, `last_used_at` timestamp, and optional expiration date, so that I can recognize tokens in the UI and spot suspicious activity.
27. As a **Master**, I want to rotate a **Familiar**'s token or soft-delete the **Familiar**, immediately invalidating its previous token, so that I can revoke compromised integrations instantly.
28. As a **Familiar**, I want to authenticate per-request against the API boundary using an `Authorization: Bearer <token>` header without creating browser sessions, so that automated integrations work cleanly over HTTP.
29. As a **Master**, I want all of my owned **Familiars** to be immediately locked out of the API the moment I am soft-deleted, so that no bot or AI agent can ever outlive or act after its **Master** is removed.
30. As a **Dungeon Master**, I want expired sessions, expired magic links, expired invitations, and password history older than 5 entries to be cleaned up automatically via SolidQueue background jobs, so that the SQLite database stays lean without manual maintenance.

## Implementation Decisions

- **Reference ADRs & Glossary**: Follow the canonical terminology in `GLOSSARY.md` (`Character`, `Dungeon Master`, `Adventurer`, `Familiar`, `Master`, `Padlock`) and the architectural decisions recorded in ADR-0001 (Character STI identity hierarchy) and ADR-0002 (Padlock credential module, passwordless sign-in, and sudo-only password).
- **Fat Models / Domain Logic Placement**: Per `CODING_STANDARDS.md`, all domain actions and business logic live directly on ActiveRecord models (e.g., `Character.spawn_familiar(...)`, `invitation.accept!(...)`, `Padlock::Password.rotate_for!(...)`, `Padlock::MagicLink.issue_for!(...)`, `Padlock::MagicLink.consume!(...)`, `Padlock::Token.issue_for!(...)`, `Padlock::Token.authenticate(...)`, `adventurer.soft_delete!`). Controllers, jobs, and rake tasks stay thin adapters.
- **Character STI Hierarchy (Flat Siblings)**:
  - Base `Character` STI table with `type` (NOT NULL, immutable after creation), `name` (NOT NULL), `master_id` (nullable self-join FK to `characters`), and `deleted_at` (nullable timestamp).
  - Three flat sibling subclasses inheriting directly from `Character`: `Character::DungeonMaster`, `Character::Adventurer`, and `Character::Familiar`.
  - Explicit `Character.humans` scope covering `Character::DungeonMaster` and `Character::Adventurer`; `Character.active` and `Character.deleted` scopes based on `deleted_at`.
  - Database-level SQLite partial unique index on `characters(type) WHERE type = 'Character::DungeonMaster'` enforcing strictly one **Dungeon Master** per instance.
  - `Character::DungeonMaster` blocks soft-deletion and hard-deletion; `Character::Adventurer#soft_delete!` transactionally sets `deleted_at`, destroys all owned `Padlock` records and `Session`s, and cascades soft-deletion (plus `Padlock::Token` destruction) to all owned `Character::Familiar` records.
  - `Character::Familiar` requires an active human `Master` (`master_id`), and its `active?` check synchronously verifies both its own `deleted_at.nil?` and `master.active?`.
- **Padlock Credential Namespace (FKs owned by `Padlock::*`)**:
  - `Padlock` is a namespace module (`table_name_prefix = "padlock_"`), not a database table. Every `Padlock::*` table holds `character_id` so `Character` subclasses stay decoupled with `has_one` / `has_many` associations.
  - `Padlock::Username`: 1-to-1 per human `Character` (unique `character_id`). Stores normalized email in a deterministically encrypted, unique `key` column (plus deterministically encrypted `unconfirmed_key` for email-change verification using a timed confirmation token). Swapping `key` revokes all other active `Session`s.
  - `Padlock::Password`: 1-to-many per human `Character`, backed by `bcrypt` (`has_secure_password`), ActiveRecord integer `status` enum (`0: active`, `1: inactive`, NOT NULL, default `0`), SQLite partial unique index on `(character_id) WHERE status = 0`, and a self-join `previous_password_id` linked list. Rotation checks up to 5 prior linked passwords to block reuse, marks the old head `inactive`, inserts the new `active` head linked to the old head, revokes other active `Session`s, and enqueues an async SolidQueue pruning job to keep 5 nodes.
  - `Padlock::MagicLink`: `has_secure_token :key`, 15-minute TTL, single-use (destroyed on consumption). Issuing a new link invalidates prior unused links for that `Character`. Rejects non-human or soft-deleted characters.
  - `Padlock::Invitation`: standalone until accepted, `invited_by_id` FK to `characters`, deterministically encrypted normalized `email`, `has_secure_token :key`, 48-hour TTL, `accepted_at`. Acceptance always creates a `Character::Adventurer`, `Padlock::Username`, and initial `Padlock::Password` in one transaction.
  - `Padlock::Token`: 1-to-1 per `Character::Familiar` (unique `character_id`). Generates a prefixed raw token shown once on creation, stores its SHA-256 hex digest in `key` alongside a short non-secret `prefix`, tracks `last_used_at`, and supports an optional nullable `expires_at`. Authentication synchronously checks expiration and `character.active?` (including `master.active?`).
- **Top-Level `Session` & `Current` Context**:
  - Top-level DB-backed `Session` (`character_id`, `has_secure_token`, `ip_address`, `user_agent`, `last_active_at`, `expires_at`), with 30-day idle timeout and 90-day absolute lifetime checked on every request and purged via SolidQueue.
  - `Current` (`ActiveSupport::CurrentAttributes`) exposes `Current.session` and `Current.character`.
- **Two Strict Controller Boundaries**:
  - **Web UI (`ApplicationController` + `Authentication` concern)**: Expects a valid DB-backed `Session` via signed `HttpOnly` / `SameSite: :lax` / `Secure` (prod) cookie; character selection happens in the sign-in controller so `Familiar`s never hold `Session`s. Provides declarative `allow_unauthenticated_access`, `require_character_type` (returning `403 Forbidden` on mismatch), and per-action sudo password verification (`require_sudo_password!`) for dialog-gated actions.
  - **API / MCP / CLI (`ApiController` + `ApiAuthentication` concern)**: Authenticates `Character::Familiar` per-request via `Authorization: Bearer <token>` against `Padlock::Token.authenticate`, returning `401 Unauthorized` on missing, invalid, expired, or master-deleted tokens.
- **Background Jobs & Recurring Maintenance**:
  - SolidQueue jobs for password history pruning (triggered on rotation, detaching the 5th node's `previous_password_id` before deleting older nodes) and recurring cleanup of expired `Session`s, `Padlock::MagicLink`s, and `Padlock::Invitation`s configured in recurring schedule.
- **Mailers & Rake Tasks**:
  - `PadlockMailer` for magic links, invitations, username-change confirmations, and sudo password resets.
  - Server rake tasks for one-time `DungeonMaster` bootstrap (`nami:bootstrap`), password-authenticated no-SMTP magic-link issuance (`nami:dm_magic_link`), and no-SMTP DM sudo password reset (`nami:dm_reset_password`).
- **Encryption Configuration**:
  - Enable `bcrypt` in `Gemfile` and configure deterministic test encryption keys in the test environment so `bin/ci` runs cleanly without requiring a production master key.

## Testing Decisions

- **Philosophy**: Test observable external behavior through high-level entry points against real SQLite and ActionMailer test deliveries rather than mocking internals or testing private helpers. Run `bin/ci` (RuboCop, Brakeman, bundler-audit, importmap audit, Minitest suite, seed replant) as the verification gate.
- **Primary Seam — HTTP Integration (`ActionDispatch::IntegrationTest`)**:
  - Web UI boundary: passwordless magic-link sign-in (anti-enumeration, rate-limiting, single-use, 15m expiry, cookie flags, sign-out), mega-role `403 Forbidden` enforcement on `DungeonMaster`-only endpoints, sudo confirmation dialog enforcement on username change, invitations, character deletion, and mass revocation, invitation acceptance creating an `Adventurer` with initial password, email-change confirmation and other-session revocation, password rotation (5-password history check) and magic-link reset.
  - API boundary: `Familiar` Bearer token authentication (`200` for active `Familiar` with active `Master`, `last_used_at` update, `401` for invalid/expired token or soft-deleted `Familiar`/`Master`).
- **Secondary Seam — Rake Tasks**:
  - Invoke `nami:bootstrap`, `nami:dm_magic_link`, and `nami:dm_reset_password` directly with controlled I/O to verify first-run creation, second-run refusal, password validation, and printed magic-link output.
- **Secondary Seam — Background Jobs (`ActiveJob::TestCase`)**:
  - Run password history pruning (verifying 5-node retention and clean FK detachment) and expired session, magic-link, and invitation cleanup jobs against real SQLite records.
- **Focused Model Tests (Non-HTTP DB Invariants)**:
  - Verify DB-level and model-level invariants not reachable through HTTP: immutable `Character#type`, single-`DungeonMaster` partial unique index, `DungeonMaster` deletion protection, and `Adventurer#soft_delete!` cascading to `Padlock`s, `Session`s, and `Familiar`s.
- **Prior Art**: Greenfield Rails 8.1 Minitest suite (standard `ActiveSupport::TestCase` / `ActionDispatch::IntegrationTest` with parallel execution).

## Out of Scope

- **OAuth providers and Passkeys**: Designed for via the decoupled `Padlock` namespace, but not implemented in this initial authentication layer.
- **Ledger/Campaign Authorization & `Familiar` Permission Sync**: Per-ledger roles (`owner`/`admin`, `editor`, `viewer`), background permission sync jobs between **Master** and **Familiar**, and per-**Familiar** permission restriction overrides belong to the upcoming authorization layer.
- **Gmail / SMTP Settings UI**: Configuring Gmail credentials through the web UI is a separate feature (the no-SMTP DM rake task in this spec prepares the entry point for it).
- **Full Visual Design Polish**: Minimal functional Tailwind forms are included to exercise all flows; polished UI/UX design comes later.

## Further Notes

- Remember to ensure `RAILS_MASTER_KEY` or `ACTIVE_RECORD_ENCRYPTION_*` keys are provisioned for production/development environments (via `bin/rails db:encryption:init`), while the test environment uses deterministic test keys so GitHub Actions CI passes without extra secrets.
- `GLOSSARY.md`, `CODING_STANDARDS.md`, `docs/adr/0001-character-sti-identity-hierarchy.md`, and `docs/adr/0002-padlock-passwordless-auth-and-sudo-password.md` are already present in the repo and serve as the canonical domain references for this spec.
