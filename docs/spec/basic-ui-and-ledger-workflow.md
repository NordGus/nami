# Basic UI & Ledger Workflow Specification

## Overview

Establish Nami's foundational authenticated/unauthenticated UI shell and single-**Leader** **Ledger** workflow, using the semantic Tailwind CSS v4 design tokens defined in [ADR-0003](../adr/0003-tailwind-system-synced-semantic-theming.md), the asynchronous soft-delete model in [ADR-0005](../adr/0005-asynchronous-soft-delete-for-super-records.md), and the session-authoritative **Selected Ledger** architecture in [ADR-0006](../adr/0006-session-authoritative-active-ledger.md).

## Scope

### In Scope
- Single-**Leader** **Active Ledgers** scoped to `Current.character.led_ledgers.active`.
- **Ledger** selection, switching, creation, editing, and asynchronous deletion.
- **Selected Ledger** routing under `/ledgers/:ledger_id/...` with `Ledgers::BaseController` and `Ledgers::DashboardsController#show`.
- Three clean layouts built with Nami's semantic Tailwind tokens (`app/assets/tailwind/theme.css`):
  1. **Selected Ledger** desktop shell (`app/views/layouts/ledgers/base.html.erb`).
  2. Clean **Ledger** selection & management layout (`LedgersController`).
  3. Minimal centered authentication layout (`SessionsController`, `PasswordsController`).
- Restyling existing sign-in and password views to use semantic tokens.
- Fixtures/seeds providing initial **Ledgers** for development and tests.

### Out of Scope
- Multi-**Character** **Ledger** memberships, invitations, and role-based permissions.
- Automatic first-**Ledger** creation during **Character** onboarding/registration.
- Per-action sudo **Password** confirmation for **Ledger** deletion.
- Financial modules inside the **Ledger** (Accounts, Transactions, Budget, Files).

## Domain & Data Model

### `Session`
- `belongs_to :ledger, -> { active }, class_name: "Ledger", foreign_key: :ledger_id, optional: true`.
- Fresh sessions created on sign-in start with `ledger_id: nil`.
- `Current.ledger` (delegated to `Current.session`) is the single source of truth for the **Selected Ledger**.

### `Ledger`
- Rename `scope :inactive` to `scope :deleted` (`where.not(deleted_at: nil)`) to align with `Character`.
- Scope the `(name, leader_id)` uniqueness constraint — both the database unique index (`WHERE deleted_at IS NULL`) and ActiveRecord validation (`conditions: -> { active }`) — to **Active Ledgers** so a **Leader** can immediately reuse a deleted **Ledger**'s name before background cleanup finishes.
- Asynchronous deletion (`Ledger::OnDeletedJob`):
  - Deleting a **Ledger** sets `deleted_at = Time.current`, nullifies `sessions.ledger_id` on any `Session` pointing to that **Ledger**, and enqueues `Ledger::OnDeletedJob` to perform the actual `destroy!` cascade asynchronously.
  - `deleted_at` is strictly an internal tombstone (no archive/restore feature).

## Routing & Controller Architecture

```ruby
root "home#show" # or equivalent root redirector

resources :ledgers, except: :show do
  member do
    post :select # or patch :select
  end

  resource :dashboard, only: :show, module: :ledgers
end
```

### Control Flow
- **Root (`/`)**:
  - If `Current.ledger` is present → redirect to `ledger_dashboard_path(Current.ledger)`.
  - If `Current.ledger` is `nil` → redirect to `ledgers_path`.
- **`LedgersController`** (clean selection/management layout):
  - `index` (`GET /ledgers`): Full **Ledger** selection and management page listing `Current.character.led_ledgers.active`. Leaves `Current.ledger` intact on the session; shows a **Selected** badge and an **Open** link (`ledger_dashboard_path`) on the **Selected Ledger**, **Select** (`select_ledger_path`) on other **Active Ledgers**, and create, edit, and delete actions.
  - `new` / `create`: Form with `name` (required) and optional Lexxy rich-text `description`. Always assigns `leader = Current.character` server-side. On success, calls `Current.session.select_ledger!(@ledger)` and redirects to `ledger_dashboard_path(@ledger)`.
  - `edit` / `update`: Edits `name` and `description` of an **Active Ledger** led by `Current.character`. Reached strictly from `/ledgers`, renders in the clean selection/management layout, and returns to `ledgers_path` on update or cancel.
  - `select` (member action): Validates the **Ledger** is in `Current.character.led_ledgers.active`, calls `Current.session.select_ledger!(@ledger)`, and redirects to `ledger_dashboard_path(@ledger)`.
  - `destroy`: Marks `deleted_at = Time.current`, nullifies `sessions.ledger_id` for all sessions referencing `@ledger`, enqueues `Ledger::OnDeletedJob`, and redirects to `ledgers_path`.
- **`Ledgers::BaseController < ApplicationController`**:
  - Uses layout `ledgers/base` (`app/views/layouts/ledgers/base.html.erb`).
  - Enforces `Current.ledger` as the single source of truth:
    - If `Current.ledger` is `nil` → redirect to `ledgers_path`.
    - If `params[:ledger_id].to_i != Current.ledger.id` → redirect to `ledger_dashboard_path(Current.ledger)`.
- **`Ledgers::DashboardsController < Ledgers::BaseController`**:
  - `show` (`GET /ledgers/:ledger_id/dashboard`): Displays `Current.ledger`'s name, rich-text description, and a clean placeholder surface for upcoming financial modules.

## UI & Layouts

All views use semantic Tailwind tokens from `app/assets/tailwind/theme.css` (`bg-background`, `text-foreground`, `bg-card`, `bg-primary`, `bg-muted`, `border-border`, `bg-destructive`, etc.) so light and dark modes follow the OS/browser automatically with zero custom theme JS. Keep markup clean and minimal so patterns can be refined easily later.

1. **Selected Ledger Shell (`app/views/layouts/ledgers/base.html.erb`)**:
   - Persistent left sidebar on desktop; collapsible drawer on narrow viewports.
   - Top: **Ledger** switcher link (`#ledger_switcher`) showing `Current.ledger.name` with a switch-arrows icon and descriptive `title`/`aria-label`, navigating directly to `ledgers_path`.
   - Middle: Primary navigation (**Dashboard**), structured cleanly for future modules (**Ledger** management lives strictly on `/ledgers`).
   - Bottom: `Current.character.name` + **Sign out** button.
   - Main content area with flash notifications (`notice` / `alert`).
2. **Ledger Selection & Management Layout** (used by `LedgersController` for `index`, `new`, `create`, `edit`, `update`):
   - Minimal top header (Nami brand, `Current.character.name`, **Sign out**) + centered content area.
   - No **Selected Ledger** sidebar.
   - Delete action uses `turbo_confirm` confirmation prompt.
3. **Authentication Layout** (used by `SessionsController`, `PasswordsController`):
   - Minimal centered card layout on `bg-background`, restyling existing sign-in and password forms with semantic tokens and accessible focus/error states.

## Acceptance Criteria

- [ ] `Session` allows `ledger_id: nil`; signing in lands on `/ledgers`.
- [ ] `Ledger` has partial unique index `(name, leader_id) WHERE deleted_at IS NULL`, `scope :deleted`, and `Ledger::OnDeletedJob`.
- [ ] `/` redirects to `/ledgers/:ledger_id/dashboard` when `Current.ledger` is set, and `/ledgers` when `nil`.
- [ ] Visiting `/ledgers/:other_id/dashboard` redirects to `Current.ledger`'s dashboard (or `/ledgers` when `Current.ledger` is `nil`).
- [ ] Selecting a **Ledger** via `LedgersController#select` updates `Current.session.ledger` and lands on its dashboard.
- [ ] Creating a **Ledger** selects it on `Current.session` and lands on its dashboard.
- [ ] Editing a **Ledger** lives on `/ledgers`, uses the clean selection/management layout, updates `name` and Lexxy `description`, and returns to `/ledgers`.
- [ ] Deleting a **Ledger** soft-deletes it, clears affected sessions, enqueues `Ledger::OnDeletedJob`, allows immediate name reuse, and redirects to `/ledgers`.
- [ ] Sidebar **Ledger** switcher (`#ledger_switcher`) navigates to `/ledgers`, where the **Selected Ledger** shows a **Selected** badge and **Open** link while other **Active Ledgers** show **Select**.
- [ ] All three layouts (**Selected Ledger** shell, **Ledger** selection/management, authentication) use semantic tokens and render cleanly in light and dark mode.
- [ ] `bin/ci` passes with full model, job, controller, and integration/system test coverage.
