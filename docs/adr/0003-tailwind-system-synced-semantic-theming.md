# System-Synced Semantic Theming with Tailwind CSS v4

Nami uses a single swappable shadcn-inspired semantic design token layer in Tailwind CSS v4 (`app/assets/tailwind/theme.css`), defining light and dark color pairs in `oklch(...)` via modern CSS `light-dark(...)` and exposing them as utilities through `@theme inline`. Color mode strictly follows the OS/browser preference (`color-scheme: light dark` and Tailwind's native `prefers-color-scheme` `dark:` variant) with zero JavaScript, no in-app Light/Dark override, and no npm CSS plugins (such as `tw-animate-css`), keeping UI components utility-first with minimal `@layer base` defaults in `app/assets/tailwind/base.css`.

## Considered Options

- **Standard shadcn `.dark` class + inline JS sync + manual toggle**: Allows verbatim copy-paste from `ui.shadcn.com/themes` / `tweakcn` and per-app overrides, but requires an inline `<head>` anti-FOUC script, persisted override state, and a `@custom-variant dark` selector—and lets stale manual overrides fight the OS color scheme.
- **Separate `:root` and `@media (prefers-color-scheme: dark)` blocks**: Avoids JavaScript, but splits every token across two blocks instead of keeping light/dark pairs co-located in a single declaration.
- **Disabling Tailwind's default color palette (`--color-*: initial`)**: Strictly enforces semantic-only colors, but adds friction for one-off illustrations and category accents where raw palette utilities are pragmatic.
- **Multi-theme runtime matrix (`data-theme` × light/dark)**: Enables user-selectable theme packs, but adds complexity before Nami's final UI direction exists; the single semantic token file already allows restyling the entire app in one place later.

## Consequences

- Light and dark modes switch automatically and live with the OS/browser UI (`<meta name="color-scheme" content="light dark">` + `:root { color-scheme: light dark; }`), with zero JavaScript and no FOUC.
- There is deliberately no `.dark` class, no `@custom-variant dark`, and no **Character** color-scheme override setting; future contributors should not add a manual Light/Dark switcher without revisiting this ADR.
- Theme restyling is isolated to `app/assets/tailwind/theme.css` (seeded with a Neutral grayscale placeholder palette plus `success`, `warning`, and `info` status tokens), while Tailwind's default palette stays available alongside semantic tokens.
- Specialized token groups (`sidebar-*`, `chart-*`) and animation utilities are deferred until needed, favoring native CSS transitions and `@starting-style` over vendored npm CSS packages.
