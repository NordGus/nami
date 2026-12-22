## Agent skills

### Issue tracker

Issues and specs are tracked in GitHub Issues (`NordGus/nami`) via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout (`GLOSSARY.md` and `docs/adr/` at the repo root, created lazily). See `docs/agents/domain.md`.

### Vision and constraints

Architecture, dependency, deployment, or scope decisions: see `docs/general-vision-and-scope.md`.

### Coding standards & Rails conventions

For Nami's stack overrides and review rules, see `CODING_STANDARDS.md`. Before creating or modifying Rails code, load the relevant `superpowers-rails` convention skill (`rails-migration-conventions`, `rails-model-conventions`, `rails-controller-conventions`, `rails-view-conventions`, `rails-job-conventions`, `rails-stimulus-conventions`).

### Verification

Run `bin/ci` before completing work.
