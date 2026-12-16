## Agent skills

### Issue tracker

Issues and specs are tracked in GitHub Issues (`NordGus/nami`) via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default canonical triage labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout (`GLOSSARY.md` and `docs/adr/` at the repo root, created lazily). See `docs/agents/domain.md`.

### Vision and constraints

Architecture, dependency, deployment, or scope decisions: see `docs/general-vision-and-scope.md`.

### Verification

Run `bin/ci` before completing work (covers setup, RuboCop, Brakeman, bundler-audit, importmap audit, tests, and seeds).
