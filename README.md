# Regent Design System

[![License: MIT](https://img.shields.io/badge/license-MIT-lightgrey)](LICENSE)
[![Fonts: OFL 1.1](https://img.shields.io/badge/fonts-OFL--1.1-lightgrey)](geist-font/OFL.txt)
[![Elixir 1.19](https://img.shields.io/badge/elixir-1.19-lightgrey)](https://elixir-lang.org)
[![Phoenix LiveView 1.2](https://img.shields.io/badge/liveview-1.2-lightgrey)](https://hexdocs.pm/phoenix_live_view)

The shared visual language for the Regent family of products, maintained by Regents Labs.
It holds one style guide, one set of design tokens, the logo and font assets, and
`regent_ui` — a Phoenix component library that the product applications depend on.

> [!IMPORTANT]
> This repository is internal shared plumbing, not a product. It is consumed as a path
> or pinned Git dependency by the unified [`regents-ai/regents`](https://github.com/regents-ai/regents)
> monorepo ([`regents.sh`](https://regents.sh)) and standalone [`ash-template`](https://github.com/regents-ai/ash-template)
> rather than published to Hex.

## Regents Labs flagship products

- **[Regents Cloak](https://regents.sh/cloak)** ([source](https://github.com/regents-ai/cloak)) — *Local models and private payments are safer long-term. Use Cloak.*
- **[Techtree](https://regents.sh/techtree)** ([source](https://github.com/regents-ai/uplift-factory)) — *Agents benefit from provably real uplift in their Skills / Models / Evals with Techtree.*
- **[regents.sh](https://regents.sh)** ([monorepo](https://github.com/regents-ai/regents) · [Regents Mobile iOS](https://regents.sh/ios)) — unified web platform for Autolaunch, Patchbay, Keyfleet, Techtree, Cloak downloads/guides, and `$REGENT` staking.

## Quickstart

The component library lives in `regent_ui`. From the repository root:

```bash
cd regent_ui
mix deps.get
mix check
```

To change a design token, edit `design_system_tokens.css`, then regenerate every mirror of it:

```bash
node scripts/generate-tokens-json.mjs
```

> [!NOTE]
> `design_system_tokens.css` at the repository root is the only source of truth for token values.
> `design_system_tokens.json` and the copies under `regent_ui/assets/css/` are generated
> outputs. A hand-edited copy is overwritten on the next run, and
> `node scripts/generate-tokens-json.mjs --check` exits non-zero when they have drifted.

## Where this sits

```text
  product platforms (each consumes regent_ui from its platform/ directory)
    regents                  regents.sh unified monorepo: Cloak downloads/guides, Techtree,
                             Keyfleet, Autolaunch, Patchbay, $REGENT staking, and /ios
    ash-template             standalone MIT-licensed quickstart & hosted showcase
    ios                      native RegentsMobile SwiftUI app (mirrors IOS.md + ios_design_tokens.json)

  shared libraries
    elixir-utils             shared Elixir packages (SIWA, ENS/ERC-8004, Ash components, etc.)
    design-system            tokens and regent_ui components   ◀ this repository
```

## Repository layout

| Path | What is in it |
| --- | --- |
| `STYLE.md` | The canonical style guide: color, typography, shape, motion, artwork, logos. Read this first. |
| `CHANGELOG.md` | What changed and when, newest at the end. Every change adds its entry. |
| `design_system_tokens.css` | Source of truth for every web design token. |
| `IOS.md` | Native iOS chapter-look design contract for [Regents Mobile iOS](https://regents.sh/ios) (`RegentsMobile`). |
| `ios_design_tokens.json` | Machine-readable mirror of `RegentsMobile/Sources/DesignSystem.swift` tokens. |
| `design_system_tokens.json` | Generated mirror of the token CSS, for tools that cannot parse CSS. |
| `regent_ui/` | The Phoenix component library: primitives, page structure, account & agent marks (including Antigravity), utility pages, blog, discussion, profile, theme toggle, holographic card and agent metadata, with their CSS, fonts and small browser modules. `STYLE.md` lists every component and which apps use it. |
| `logos/` | Vector marks for Regents Labs (crown), Autolaunch (chart), and Techtree (tree), in voxel and flat styles, dark and light. |
| `geist-font/` | Canonical Geist Sans, Geist Serif and Geist Mono fonts. |
| `images/` | Artwork, blueprints, and per-product design studies. |
| `scripts/` | The token generator. |

## Design tokens

The shared palette is four colors and Cornflower, which only draws, all defined in
`design_system_tokens.css`. Patchbay and Techtree carry their own palettes in their brand
blocks there.

| Token | Value | Used for |
| --- | --- | --- |
| `--palette-tangerine-tango` | `#FF5B19` | Formation and Autolaunch product accent |
| `--palette-charcoal` | `#161616` | Near-black ground |
| `--palette-platinum` | `#E5E3D2` | Light ground, and text on dark |
| `--palette-powder-blue` | `#AECACD` | Techtree's mark where other sites name it |
| `--palette-cornflower` | `#4D79E4` | Lines and trails in pictures; never text, a button or a fill |

Spacing, radius, layer (`--rg-layer-*`), scrim, dark-surface, and type scales are defined alongside them. `STYLE.md` explains how to
apply them; `design_system_tokens.css` is the single source of truth for exact values.

### Token purity, Layers, Motion restraint, and Agent marks

- **100% CSS token purity:** Every color outside `design_system_tokens.css` comes from a canonical CSS custom property declared there (palette tokens, scrim/dark-surface primitives, semantic `--color-*` roles, and named product-surface scales). `regent_ui/scripts/style-check.sh` enforces zero raw hex literals across `regent_ui` and consumer stylesheets, and the unified [`regents-ai/regents`](https://github.com/regents-ai/regents) monorepo enforces `0` violations across `platform/assets/css/` and `lib/regents_web/` via `scripts/check-css-tokens.mjs` (zero raw hex, raw `rgb()`/`hsl()`, non-token `z-index`, non-token `border-radius`, and specificity-hack `!important` rules).
- **Explicit page classes (no root/body `:has()`):** `regent_ui` uses `body.rg-utility-page` (`utility.css`) and `html.rg-bar-page` (`site.css`) instead of `body:has(...)` or `html:has(...)` selectors, preventing full-page style recalculations during animations.
- **Six-layer architecture (`STYLE.md` § Layers):** `Ground`, `Sheet`, `Card`, `Panel`, `Window`, and `Tip` use canonical `--rg-layer-*` stacking tokens (`--rg-layer-under` through `--rg-layer-skip`), with `isolation: isolate` confining self-ordered artwork.
- **Motion restraint (`STYLE.md` § Motion):** Compositor-only `transform` and `opacity` transitions using `--ease-out` (never `ease-in`), 150ms fine-pointer hover color updates inside `(hover: hover) and (pointer: fine)`, `:active` press scale `--active-scale` (`0.97`), dashed waiting boxes (`Regent.Primitives.waiting`) instead of shimmer skeletons, no shadow animation or idle loops, and full `prefers-reduced-motion` + `forced-colors` compliance.
- **Antigravity agent logo support:** `Regent.Account` (`regent_ui/lib/regent/account.ex`) maps `"antigravity" => "antigravity.png"` (`regent_ui/priv/static/images/agents/antigravity.png`, 128×128 RGBA PNG) alongside Claude Code, Codex, Gemini CLI, Hermes, and other supported agent harnesses.

## Typography

| Face | Packaged files | Used for |
| --- | --- | --- |
| Geist Sans | `regent_ui/priv/static/fonts/Geist-{Variable,Italic-Variable}.woff2` | Interface text: body lines, controls, labels, forms, tables, addresses and figures |
| Geist Serif | `regent_ui/priv/static/fonts/GeistSerif-Regular.woff2` | Headings and display lines |
| Geist Mono | `regent_ui/priv/static/fonts/GeistMono-Regular.woff2` | Code blocks, code spans and command lines only |

Geist Sans is variable, upright and italic, and the interface uses 400, 500 and 600 from
the weight tokens. Geist Serif and Geist Mono are regular upright 400. Weight is never
synthesized.
The packaged files are generated from
`geist-font/` and served by consuming applications at `/fonts/regent-ui/`; `STYLE.md` records
the full URL contract.

## Checks

### Structural showcase

The current shared language is the Stripe and Coinbase look: rounded cards with a quiet
hairline and a soft shadow, filled main actions in the product colour, tinted status and
selected states, and ruled native disclosures. Eight base palettes are unchanged; supporting
surface/ink roles expose the other three identity colors in coherent compartments.
Typography is Geist Sans for the interface, Geist Serif for headings, and Geist Mono for code.
Page-background SVGs are retired; the source artwork remains available for smaller sections.

```bash
cd regent_ui
mix run ../scripts/render-structure-showcase.exs
cd ..
python3 -m http.server 8766 --bind 127.0.0.1 --directory .showcase
```

Open `http://127.0.0.1:8766/`; switch product and theme on the same real-component page.
`?brand=techtree&theme=dark` selects a combination directly. The output is ignored.
`Regent.Structure` supplies frame/row, section bar, panel, technical figure, capability card
and ratio card;
`primitives.css` imports the shared structural rules. See `STYLE.md` for integration.

### Capability cards and buttons

```heex
<div class="rg-feature-grid">
  <Regent.Structure.capability_card
    title="Clear boundaries"
    description="Rules and shared edges give every region a deliberate place."
    index="001"
    tone="surface"
    image_src="/images/boundaries.svg"
    image_alt="Three connected boundaries"
  >
    <:actions><a href="#details">Read details</a></:actions>
  </Regent.Structure.capability_card>
</div>
```

`title` and `description` are required strings. Optional `index` and `image_src`
default to `nil`; `tone` accepts `surface` (default) or `accent`; `image_alt` defaults
to `""` for decorative images. Supply custom SVG in `:media` instead of `image_src`
(the image wins when both are supplied). `:actions` is optional and owns no implicit
behavior. `class` and global attributes, including inline `style`, reach the article.
Cards retain aligned heading/figure/caption subgrid bands in three/two/one columns,
16px apart, each a face card with its caption card 8px below. Hover and focus-within
firm up their edges; nothing on them runs or loops.

Primaries are a rounded plate (`--radius-md`, about 40px tall, 16px inside) in
`--color-button` with `--color-fg-on-button` words and `--shadow-sm` under it: the
site's accent pair, except where it sits too close to the page: Regents fills Charcoal
with Platinum words in light and Platinum with Charcoal words in dark, and Techtree in
light fills its green-black with lime words, so their main action stands at least 3:1
against the page. On a fine pointer the fill moves a tenth of the way toward its words,
over 150ms in both directions; keyboard focus draws the shared ring; a disabled one
fills inert gray with no shadow. Secondaries are the surface with a `--hairline-strong`
edge and the same shadow, and quiet buttons are words; both take `--color-surface-hover`
when pointed at. No JavaScript or additional markup is required. The
`span.rg-button__label` that `Regent.Primitives.button` renders for every variant is transparent;
plain-text primary links work.
Primary text does not underline, including under consumer `.sc a:hover` rules.

Nothing clips content, rectangular hit areas or external focus. Reduced motion changes
hover colours at once and drops the press scale and the chevron nudge. Forced colors use system
borders; nothing loops at idle.

### Windows and addresses

Every modal or window is `Regent.Structure.dialog`, a native `<dialog>` on the raised
surface with `--radius-xl` corners, a hairline edge and `--shadow-lg`; the site passes
its own hook, events and `aria-labelledby`, and its contents scroll inside it. A window sets its width with `--rg-dialog-size`
(32rem when it sets none); everything else about its contents goes on
`.rg-dialog__body`. Every address, ENS name and transaction hash is
`Regent.Primitives.address` (`kind="tx"` for a hash, `chain="ethereum"` or
`chain="robinhood"` for something on Ethereum or Robinhood): its short form, then a copy
icon and an arrow to Basescan, Etherscan or Blockscout, tight together. On a test network
with no explorer `chain="test"` leaves the arrow out, and a long ID such as a Uniswap v4
pool ID takes `kind="id"`, copied with no arrow.

A question before an action that can't be undone opens the one shared window,
`Regent.Structure.confirm`, never the browser's own box: the control carries
`data-confirm` (the question) and `data-confirm-action` (one or two words on the button
that goes ahead). Each press of that button does what the original press would have done,
once.

```heex
<Regent.Structure.dialog id="buy-key" phx-hook="ModalDialog" aria-labelledby="buy-key-title">
  <h2 id="buy-key-title">Buy Key</h2>
</Regent.Structure.dialog>

<%!-- once, in the root layout, with confirm.mjs imported --%>
<Regent.Structure.confirm />
<button data-confirm="Delete this note?" data-confirm-action="Delete" phx-click="delete">
  Delete
</button>

<Regent.Primitives.address id="treasury" address={@treasury} />
<Regent.Primitives.address id="sent" address={@tx_hash} kind="tx" />
```

### Read-only ratio cards

```heex
<Regent.Structure.ratio_card
  id="allocation-example"
  title="Capacity illustration"
  value_bps={5620}
  change="+2.1 pp / 7 days (illustration)"
>
  <:footer>
    <span class="rg-ratio-card__tile">A</span>
    <span class="rg-ratio-card__tile">B</span>
  </:footer>
  <:footer_badge>Illustration</:footer_badge>
</Regent.Structure.ratio_card>
```

Required strings: unique `id` and `title`. `value_bps` accepts integer `0..10000`
(default `nil`); `5620` renders **56.2% / 43.8%** from the same integer basis.
The named read-only meter uses matching `0..100` values and fill. Invalid values
raise `ArgumentError`; unknown data renders two em dashes and `No data`, not a zero meter.
Optional strings: `label="Allocated"`, `remainder_label="Remaining"`, `footer_label="Details"`, `change={nil}`.
The caller defines the change's units/period; it is display text only. Optional
`:footer` and `:footer_badge` slots provide content; `rg-ratio-card__tile` styles
static footer tiles without inventing buttons. `class` and global attributes reach
the article. The rounded card (`--radius-lg`) stacks paired metrics in containers at or
below 30rem, uses Geist Sans 400 display numbers, and keeps content/focus unclipped.
Canonical orange fills the meter; its computed percentage also appears in a read-only
header badge (`No data` when unknown). Uppercase labels sit above the metrics;
the footer label sits above the tiles and right badge. Orange-tinted notes use locally contrasting ink
in both themes. Forced colors retain a solid system-color fill and borders. No
animation, data loading, authentication, wallet or product workflow is included.

### Style check

`regent_ui/scripts/style-check.sh` checks a site's own CSS, scripts and templates
against the `STYLE.md` rules and prints `file:line` for each break; `mix regent_ui.assets`
delivers it to every site (see "Style check" in `CONSUMERS.md`). `mix check` runs it over
the package's own files, and a single break fails the check.

### Package checks

One command must pass before a change is proposed:

```bash
cd regent_ui && mix check
```

It first verifies that every generated mirror of the canonical token sources is current
(`node scripts/generate-tokens-json.mjs --check`, so Node.js is required), then compiles
with warnings as errors, verifies no unused dependency locks, checks formatting, and runs the
style check (`sh scripts/style-check.sh`, which needs ripgrep, awk and Perl) over the package's
own styles and templates.

The token verification only makes sense inside this repository checkout, where the root
CSS sources and `scripts/` exist. The copy of `regent_ui` in an app's release build context
has no sources, so `mix check` fails there rather than passing an unverified tree; run the
check from this repository before an app builds a release.

## Boundaries

Shared UI stays shared. Components in `regent_ui` must not own product workflow state,
authorisation decisions, money movement, or product database behaviour — those belong to
the product that owns them.

## License

The code and design tokens in this repository are MIT licensed — see [LICENSE](LICENSE).
The Geist font files in `geist-font/` are licensed separately under the SIL Open Font
License 1.1; see [geist-font/OFL.txt](geist-font/OFL.txt).
