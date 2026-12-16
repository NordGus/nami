# Padlock Credential Module, Passwordless Sign-In, and Sudo-Only Password

Authentication credentials live in a `Padlock` namespace (`Padlock::Username`, `Padlock::Password`, `Padlock::MagicLink`, `Padlock::Invitation`, `Padlock::Token`) where every `Padlock::*` record owns the `character_id` foreign key, keeping `Character` decoupled via `has_one`/`has_many` associations and making future additions (OAuth, Passkeys) additive. Human sign-in is strictly passwordless via single-use `Padlock::MagicLink`s; `Padlock::Password` (`bcrypt` via `has_secure_password`) is never used for normal sign-in and instead acts as a per-action sudo confirmation dialog (for changing `Padlock::Username`, deleting characters, inviting `Adventurer`s, mass session/token revocation, and server-side rake tasks when SMTP is unconfigured).

## Considered Options

- **Devise / Rodauth**: Mature out-of-the-box auth, but conflicts with Nami's minimal-dependency goal and fights the custom `Character` STI + `Padlock` + passwordless-with-sudo-dialog design.
- **Standard email+password login**: Familiar, but forces maintaining two parallel sign-in flows alongside magic links and weakens the passwordless-first posture planned for Passkeys/OAuth.
- **Foreign keys on `characters` pointing to `Padlock::*`**: Works for 1-to-1 heads, but breaks down for 1-to-many credentials (`Padlock::Password` history, `Padlock::MagicLink`, future Passkeys/OAuth).

## Consequences

- `Padlock::Username` stores the normalized email in a deterministically encrypted, unique `key` column with a unique `character_id` (1-to-1); changing it requires sudo confirmation plus verifying the new email (with a `DungeonMaster` rake fallback when SMTP is unconfigured).
- `Padlock::Password` uses a self-joined linked list (`previous_password_id`) with an ActiveRecord `status` enum (`0: active`, `1: inactive`) enforced by a partial unique index (`WHERE status = 0` per `character_id`) to block reuse of the last 5 passwords, pruned asynchronously via SolidQueue.
- `Session` is a top-level DB-backed model (Rails 8 signed cookie + `Current.session`/`Current.character`, expired at request time and purged via SolidQueue) restricted to the Web UI boundary (`ApplicationController`), while `Familiar`s authenticate per-request with a single 1-to-1 hashed `Padlock::Token` (`key` SHA-256 digest + prefix, `last_used_at`, optional `expires_at`) isolated to `ApiController`.
- First-run setup uses a one-time `DungeonMaster` bootstrap rake task (refusing to run once a `DungeonMaster` exists); ongoing no-SMTP admin access uses a separate password-authenticated rake task that issues a one-time `Padlock::MagicLink`.
