# Nami Coding Standards

Judgement-call standards and stack overrides for code review. Mechanical style and security checks live in `bin/ci` (RuboCop, `Nami/SemanticTailwindTokens`, Brakeman, bundler-audit, importmap audit, tests, seeds).

## Stack Overrides (vs `superpowers-rails`)

- **Minitest, not RSpec**: All tests use Rails' built-in Minitest (`test/`).
- **Minimal dependencies**: No Pundit, ViewComponent, or JS bundlers (see `docs/general-vision-and-scope.md`). Authorization and scoping live in controllers and domain models; reusable UI lives in ERB partials and Stimulus controllers.
- **ActiveJob deletion/expiration jobs**: Match `app/jobs/session/on_expired_job.rb` and `app/jobs/ledger/on_deleted_job.rb` — pass ActiveRecord objects via GlobalID, use `discard_on ActiveRecord::RecordNotFound, report: true`, guard invalid states, and return a descriptive status symbol.
- **Soft-delete tombstones**: `deleted_at` on super-records (`Ledger`, `Character`) is an internal asynchronous-deletion tombstone per `docs/adr/0005-asynchronous-soft-delete-for-super-records.md`, not an archive/restore feature. UI copy must say **Delete** (never Archive).
- **Session-authoritative active Ledger**: `LedgersController#select` is an explicit member action per `docs/adr/0006-session-authoritative-active-ledger.md`.

## Judgement Calls

- **Thin controllers & message passing**: Keep cross-model queries and multi-step state transitions on the owning model (e.g., `Character.find_active_human_by_username`, `Session#activate_ledger!`, `Ledger#soft_delete!`).
- **Domain terminology**: Follow `GLOSSARY.md` in code, routes, params, and user-facing copy (avoid discouraged synonyms like "user", "workspace", "credential", or "archive").
- **Shared layout & test setup**: Extract repeated layout chrome (e.g., `app/views/shared/_head.html.erb`, `app/views/shared/_flash.html.erb`) and repeated test setup helpers (`test/test_helper.rb`) rather than duplicating them across files.
- **Turbo-first UI**: Prefer Turbo Frames/Streams over custom `fetch` in Stimulus unless a spec explicitly requires a custom `.turbo_stream` fetch (such as the lazy-loaded Ledger switcher).
- **Semantic theming**: Follow `docs/adr/0003-tailwind-system-synced-semantic-theming.md` — OS-synced `light-dark(...)` tokens in `app/assets/tailwind/theme.css`, zero theme JS, and `stylesheet_link_tag "lexxy"` before `stylesheet_link_tag :app`.
