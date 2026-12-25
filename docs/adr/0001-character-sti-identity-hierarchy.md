# Character STI Identity Hierarchy

We model all actors in Nami under a single `Character` STI table with three flat sibling subclasses: `Character::DungeonMaster < Character`, `Character::Adventurer < Character`, and `Character::Familiar < Character`. Mega-roles are immutable once created (no promotion or demotion), a Nami instance has strictly one `DungeonMaster` (who cannot be deleted or deactivated), and every `Familiar` is owned by a human `Master` via a self-join (`master_id`), with one `Familiar` per external integration (MCP, CLI, or bot) so audit trails identify the exact actor.

## Considered Options

- **Three-level STI (`DungeonMaster < Adventurer < Character`)**: Avoids repeating associations between `DungeonMaster` and `Adventurer`, but makes `Character::Adventurer` queries implicitly include `DungeonMaster` and leaks `Adventurer`-only behavior (such as soft deletion) into `DungeonMaster`. Keeping them as flat siblings with an explicit `Character.humans` scope is clearer even if associations/behavior are slightly WET (or shared via a concern).
- **Role enum column on `User`/`Character`**: Simpler schema, but mixes human and non-human behavior into one class and pushes mega-role branching into conditionals everywhere.
- **`delegated_type` for actor kinds**: Avoids nullable `master_id` on `characters`, but adds extra tables and joins for a small, fixed 3-type hierarchy in a ≤10-user single-SQLite app.

## Consequences

- `Character::Adventurer` queries strictly return non-admin users, `Character::DungeonMaster` strictly returns the instance administrator, and `Character.humans` explicitly scopes to both human subclasses (`DungeonMaster` and `Adventurer`).
- Soft-deleting an `Adventurer` (`deleted_at`) destroys all of its `Padlock` credentials and active `Session`s and cascades soft-deletion (plus `Padlock::Token` destruction) to all of its owned `Familiar`s. Re-inviting the same email later creates a fresh `Character::Adventurer`, preserving historical attribution to the soft-deleted record.
- `Familiar` permissions mirror their `Master`'s via asynchronous SolidQueue sync (with future per-`Familiar` restriction overrides), while authentication synchronously checks that the `Master` is not soft-deleted.
