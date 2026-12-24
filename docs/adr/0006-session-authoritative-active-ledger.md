# Session-Authoritative Selected Ledger with Scoped URLs

The **Selected Ledger** for a human **Character**'s Web UI session is stored authoritatively on `sessions.ledger_id` (exposed via `Current.ledger`, optional so fresh or post-deletion sessions can have no **Selected Ledger**). All ledger-scoped controllers live under `app/controllers/ledgers/` and inherit from `Ledgers::BaseController`, serving `/ledgers/:ledger_id/...` routes with `Current.ledger` as the single source of truth: visiting a mismatched `:ledger_id` redirects back to `Current.ledger`, and visiting with `Current.ledger` nil redirects to `ledgers_path`. Switching the **Selected Ledger** only happens explicitly via `LedgersController#select` (or automatically when creating a new **Ledger**).

## Considered Options

- **URL-authoritative `/ledgers/:ledger_id/...` without session enforcement**: Allows independent **Ledgers** per browser tab, but lets any `GET` URL silently mutate or diverge from `Session#ledger`, complicating desktop-like single-workspace state and navigation.
- **Session-only Selected Ledger without `:ledger_id` in URLs**: Avoids `:ledger_id` in routes altogether, but loses explicit URL scoping and the clean `app/controllers/ledgers/` + `views/layouts/ledgers/base.html.erb` namespace boundary.

## Consequences

- Two browser tabs sharing the same session share the same **Selected Ledger**; switching in one tab updates the session for both.
- `GET` requests under `/ledgers/:ledger_id/...` (and `GET /ledgers`) never mutate `Session#ledger`; changing the **Selected Ledger** always goes through `LedgersController#select` (or `LedgersController#create`).
- `LedgersController` itself (`index`, `new`, `create`, `edit`, `update`, `destroy`, `select`) stays outside `Ledgers::BaseController` and renders in the clean selection/management layout rather than the **Selected Ledger** sidebar shell.
- `root` (`/`) simply redirects to `ledger_dashboard_path(Current.ledger)` when `Current.ledger` is present, or `ledgers_path` when `nil`.
