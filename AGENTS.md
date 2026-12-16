## Agent skills

### Issue tracker

Issues and specs are tracked in GitHub Issues (`NordGus/nami`) via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default canonical triage labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout (`GLOSSARY.md` and `docs/adr/` at the repo root, created lazily). See `docs/agents/domain.md`.

### Vision and constraints

Architecture, dependency, deployment, or scope decisions: see `docs/general-vision-and-scope.md`.

### Rails conventions

Before creating or modifying Rails code, load and follow the relevant `superpowers-rails` convention skills (`rails-migration-conventions`, `rails-model-conventions`, `rails-controller-conventions`, `rails-view-conventions`, `rails-job-conventions`, `rails-stimulus-conventions`, `rails-policy-conventions`, `rails-testing-conventions`).

### Tools

Remember that you're inside a rails application, remember to use rails `bin/rails`.

### Verification

Run `bin/ci` before completing work (covers setup, RuboCop, Brakeman, bundler-audit, importmap audit, tests, and seeds).
