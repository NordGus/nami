# Coding Standards

Judgement-call conventions for code review in Nami. Mechanical style rules live in `.rubocop.yml` and are enforced by `bin/ci`.

## Models & Business Logic

- **Fat models over service objects**: Domain actions and business logic live directly on ActiveRecord models (or concerns included in them) rather than in standalone service/interactor/command classes. Express domain operations as expressive model methods (for example, `character.spawn_familiar(...)`, `Character.spawn_familiar(...)`, `invitation.accept!(...)`, `Padlock::Password.rotate_for!(...)`), keeping controllers, jobs, and rake tasks thin adapters that parse input, invoke model methods, and render responses.
