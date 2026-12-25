# Asynchronous Soft-Delete for Tenant-Like Super Records

Top-level tenant-like super records (**Ledger** and **Character**) use a `deleted_at` column strictly as an internal tombstone to immediately remove the record from the UI and active queries while a SolidQueue background job (`OnDeletedJob`) destroys the record and its potentially large cascade of associated rows. This is **not** a user-facing archive or restore feature; once triggered, deletion is permanent.

## Considered Options

- **Synchronous `destroy!` in the web request**: Simpler, but a **Ledger** or **Character** can own thousands of accounts, transactions, files, and rich-text records, risking request timeouts and long SQLite write locks.
- **User-facing soft-delete archival with restore**: Adds restore flows, archived views, and ongoing data-retention complexity that Nami does not need for deleted **Ledgers** or **Characters**.

## Consequences

- User-facing actions and copy must say **Delete** (not **Archive**), and no restore UI should be built around `deleted_at`.
- Queries and associations exposed to the UI must filter through the `active` scope (`deleted_at IS NULL`), and `deleted` (`deleted_at IS NOT NULL`) is used only for internal hygiene and cleanup checks.
- Uniqueness constraints scoped to active records (such as **Ledger** `(name, leader_id)`) use partial indexes (`WHERE deleted_at IS NULL`) so a **Leader** can immediately reuse a name after deleting a **Ledger** even before the background cleanup job completes.
- Deleting a **Ledger** immediately nullifies `sessions.ledger_id` for any sessions pointing to it before enqueueing `Ledger::OnDeletedJob`.
