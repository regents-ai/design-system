<!-- BEGIN REPO CONTRACT -->
## Repo Contract

Repository ownership is documented below and in the local `repo.yaml`. Follow the workspace `regent-workflow` for execution.

- Repo contract: `design-system/repo.yaml`
- Owner: `design-system`
- Release group: `ops_preview`
- Owned areas: `shared_visual_language`, `tokens`.
- Change API or CLI behavior in the owning YAML contract before changing code.
- Hermes/Astra coordinates scoped Claude/Fable work; no ticket tracker is required.
<!-- END REPO CONTRACT -->
# Regent Design System Agent Guide

This repo owns the shared Regent visual language: tokens, fonts, palettes, logos, the native
iOS chapter-look contract (`IOS.md`, `ios_design_tokens.json` for [Regents Mobile iOS](https://regents.sh/ios)),
and the `regent_ui` Phoenix component package consumed by the unified [`regents-ai/regents`](https://github.com/regents-ai/regents)
monorepo (`regents.sh` — anchored by flagship **[Regents Cloak](https://regents.sh/cloak)** and
**[Techtree](https://regents.sh/techtree)** alongside Keyfleet, Autolaunch, and Patchbay) and
standalone [`ash-template`](https://github.com/regents-ai/ash-template).

## Start here

- `STYLE.md` is the canonical contract. Read it before changing anything visual.
- `design_system_tokens.css` owns every palette and typography value; `node scripts/generate-tokens-json.mjs`
  regenerates the JSON mirror, the packaged CSS and the packaged fonts. Never hand-edit generated
  copies or a consumer's `assets/vendor/regent_ui/`.
- `regent_ui/lib/regent/` owns shared presentation: `Primitives`, `Structure`, `Account` (including
  the Antigravity agent mark `"antigravity" => "antigravity.png"`), `Blog`, `Discussion`, `Cells`,
  `Profile`, `ThemeToggle`, `HolographicCard`, `AgentMetadata`, `Utility`, and `Site` (the one
  site's bar and product list). The Shared compositions table in
  `STYLE.md` lists every public component and which apps use it. `regent_ui/assets/css/` owns
  their styles and `regent_ui/assets/js/` their browser modules. A defect in a shared control is
  fixed here once, not in per-product overrides.
- Third-party material redistributed here is recorded in `THIRD_PARTY_NOTICES.md`.
- `CONSUMERS.md` records the current consumer contract. `BLOG.md`, `MOBILE.md`, and `IOS.md`
  (`ios_design_tokens.json`) hold the blog, mobile web, and native iOS contracts.

## Core rules

- Shared components render; products decide. No routes, authentication, persistence, wallet
  admission, money movement or product workflow state lives in this package.
- Typography: Geist Sans for interface text, forms, tables, addresses and figures; Geist
  Serif 400 for headings; Geist Mono 400 for code only. Weights come from
  `--font-weight-regular` (400), `--font-weight-medium` (500: buttons, field labels, table
  header cells, tabs, pills) and `--font-weight-semibold` (600, sparingly); a weight never
  changes with state. Never synthesize bold. Fonts are served same-origin from `/fonts/regent-ui/`.
- Shape: the Stripe and Coinbase look. Every corner comes from the `--radius-*` scale (xs 4,
  sm 6, md 10, lg 16, xl 24, full); a surface nested with an even gap takes the outer radius
  less the gap, written as a `calc`; pills take `--radius-full`. Nothing is cut or bracketed,
  and only the Cells meter's cells and the activity marks stay square. Elevation is
  `--shadow-sm` (cards, panels, buttons), `--shadow-md` (menus, tips) and `--shadow-lg`
  (windows); hairline edges stay quiet; status and chosen states sit on tints. Content,
  menus and focus rings never clip. Opaque surfaces with paired surface/ink roles; no glass,
  blur, glow, lift or idle motion.
- Palette & 100% CSS token purity: preserve the eight brand/mode definitions (`platform`, `autolaunch`, `patchbay`,
  `techtree` × `light`, `dark`) plus canonical scrim, dark-surface, utility, and product-surface tokens in
  `design_system_tokens.css`. Shared CSS reads only canonical custom properties — zero raw hex or `rgb()`
  literals outside `design_system_tokens.css`. `regent_ui/scripts/style-check.sh` enforces zero hexes here,
  and [`regents-ai/regents`](https://github.com/regents-ai/regents) enforces `0` violations across `platform/assets/css/`
  and `lib/regents_web/` via `scripts/check-css-tokens.mjs`. Status colors report state, never identity.
- Layers & explicit page classes (`STYLE.md` § Layers): use the six-layer model (`Ground`, `Sheet`, `Card`,
  `Panel`, `Window`, `Tip`) and canonical `--rg-layer-*` tokens (`--rg-layer-under`..`--rg-layer-skip`);
  confine self-ordered artwork with `isolation: isolate`. Never add `body:has(...)` or `html:has(...)`
  rules — use explicit page classes (`body.rg-utility-page`, `html.rg-bar-page`).
- Motion restraint (`STYLE.md` § Motion): movement is compositor-only `transform` and `opacity` with `--ease-out`
  (never `ease-in`): pointer-driven CTA chevron and `:active` press feedback (`--active-scale: 0.97`),
  popovers growing in from 96%, and the travel of a chosen indicator. A window's opening and closing motion
  belongs to the template's motion script, not this library. Hover and focus change fills, edges and outlines
  over 150ms, inside `(hover: hover) and (pointer: fine)` for hover; shadows never animate, waiting states
  use dashed boxes (`Regent.Primitives.waiting`) instead of shimmers, and nothing loops. Reduced motion and
  forced colors are honored.
- Keep examples public-safe: no private user data, billing data, wallet secrets or support details.
- Never read `.env` files. `.env.example` is allowed.

## Validation

```bash
node scripts/generate-tokens-json.mjs --check
cd regent_ui && mix check
mix run ../scripts/render-structure-showcase.exs   # from regent_ui/, renders .showcase/
mix run ../scripts/render-site-showcase.exs        # from regent_ui/, renders .showcase/site/
```

A passing package check is not consumer acceptance: rebuild each affected platform with
`mix assets.build` and look at the real pages in both modes before calling a shared change done.

<!-- BEGIN REGENT ROLLOUT REVIEW -->
## Code Review Rules

### Human and agent guidance drift

For every code review, read `.agents/skills/rollout-guidance-check/SKILL.md` and assess the diff's guidance
impact, even when no prose files changed. Trace affected behavior into public docs,
product/developer Skills, human-to-agent prompts, tooltips and other UI copy,
WebMCP/MCP schemas and descriptions, CLI help/errors/examples, OpenAPI, manifests
and generated or bundled copies. Shared behavior starts in ash-template and its
libraries; inspect affected consumers when available.

Report concrete mismatches introduced or made relevant by this change, with the
failing user/agent action and exact source locations. Distinguish source, packaged,
published and deployed versions; name missing cross-repository or live evidence.
Preserve dated history and avoid cosmetic findings. Do not inflate severity or
claim that no findings proves complete coverage. This is read-only review: never
sign, pay, activate earnings, publish or deploy to test an instruction.
<!-- END REGENT ROLLOUT REVIEW -->
