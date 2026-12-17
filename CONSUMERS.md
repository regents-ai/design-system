# Shared design system: consumer configuration

## Current contract

The standalone local Touch ID shell is `standalone/agent-key.html`. SIWA's
`scripts/build_agent_page.py` embeds this shell, the canonical tokens, the upright Geist
Sans file (`Geist-Variable.woff2`), Geist Serif and Geist Mono, and the crown marks into
its Python/Node clients and the Regents CLI. The page sets nothing in italic, so it needs
no `Geist-Italic-Variable.woff2`.
The shell owns presentation only; SIWA owns passkey behavior and state messages in
`assets/agent/passkey.js`. No remote assets are loaded on the local credential page. Whatever serves the page
replaces `__NONCE__` in its `<style>` and `<script>` with a new random value per page
and sends a Content-Security-Policy that allows only that nonce, `data:` images and
fonts, and requests back to the page's own address.
Ash Template and the sites link to the shared SIWA guide and client instead of
maintaining copies of this page.

`Regent.AgentMetadata.head` owns canonical, sharing and agent-discovery head tags,
including JSON-LD encoding with script-safe escaping. Call it once from the root
layout, replacing the corresponding local tags; keep the document title, viewport,
CSRF, provider configuration and styles/scripts product-owned. Pass truthful brand,
canonical URL, share image and alt, and a structured-data map. `image_width` and
`image_height` are optional and print only when set: give them for a picture whose
size is known, such as the site's own, and leave them out for a page's own picture,
such as a blog post's cover. A page that holds a blog post, a forum thread or
question, or a table of data adds its own schema.org node beside the site graph with
`Regent.StructuredData` (`blog_posting/2`, `discussion/1`, `dataset/1`, joined by
`graph/2`); every fact in it must be one the page shows. Optional guide,
sitemap and OpenAPI links must name real routes. `markdown` defaults to false:
enable it only for the product's explicit supported-page set. Site classification
is optional and caller-owned, never selected to inflate a score. `nonce` supports
the consumer's existing CSP without weakening it. This presentation-only component
does not implement HTTP negotiation, authentication, routes or WebMCP registration.
The workspace `ash-webmcp` skill governs staged adoption and those separate owners.

The page's theme is `data-theme` on the root: `light` or `dark` once the person has
chosen on the site, and no `data-theme` at all until they do. With no choice the page
is dark, or light when their device asks for light (`prefers-color-scheme: light`);
the tokens and shared CSS follow the device by themselves. A product's own CSS that
changes with the theme covers the no-choice case the same way (see the media block near
the end of `design_system_tokens.css`), or uses `light-dark()`, which follows the root's
`color-scheme`.

`Regent.ThemeToggle.button` owns the shared animated prism/laser theme icon used
by all six product platforms. Pass `id` and the product's event data attribute. The
button always names the theme that is showing: it carries one sentence for each
theme and the shared CSS shows the right one, so the server needs no theme and
product script never rewrites its words, ARIA or title. Theme persistence and the
click stay product-owned: the click sets `data-theme` and the saved choice to the
opposite of the theme showing, which is `data-theme` when set, otherwise `light`
when `matchMedia("(prefers-color-scheme: light)")` matches and `dark` when it does
not. Its styles ship through `primitives.css`. The prism turns only while the button
is pointed at or focused; reduced motion disables rotation.
The button is a borderless 2.75rem press target with the prism as a 1.75rem box with
slightly rounded corners in its middle, and pointing at it shows the other theme's
colours. A product header gives it no border, background, corners or height of its own;
it only sets the gap to the icons beside it.

`Regent.Primitives.copy_button` owns the copy button's markup: pass `id`, one of the
`text` to copy, the `target` id of an element on the page whose text it copies, or the
`url` on this site whose text it fetches when pressed (for a text too long to carry in
the page), and the label as its slot. It works on every page, LiveView or
controller-rendered: the product calls the template's `installCopyButtons()`
(`assets/js/copy_buttons.ts`) once from `app.ts`, and that one page-wide listener copies
`data-copy-text`, the target's text or the page at `data-copy-url`, selects the target
instead when the browser refuses the clipboard, sets
`data-copy-state` to `copied`, `selected` or `failed` for a moment and writes the same
word into the element named by `data-copy-status`. The button tells LiveView to leave
`data-copy-state` alone on patches (`JS.ignore_attributes`), and the component renders
the status element as a polite `role="status"` with `phx-update="ignore"`, so a patch
never clears either. There is no copy hook.

`Regent.Discussion` owns the forum thread's look, from Patchbay's discussion page:
`thread` (title, Solved mark, reply, view and like counts, Compact replies switch),
`post` (opening post or reply: picture slot, name, time, words, `solved` and `actions`
slots), `solved`, `replies` (filters as `%{label, href, current}`, the list and its empty
line), `like` (a heart and its count, which also stands alone under a chat message), `label`, and `posts` (posts listed outside a thread, such as one person's
replies across threads). `thread` and `posts` take the product's own attributes. The
product owns the records, routes, sign-in, pictures, the
words for times, and the like press: pass `phx-click` and its values to `like`, or wrap it
in the product's form with `type="submit"`. Import `discussion.mjs` (copied by
`mix regent_ui.assets`) once to remember the Compact replies choice; the switch works
without it and survives LiveView patches.

A live figure is `Regent.Primitives.figure` (`value`, and `width`, the characters of the
widest value it can take). It carries `data-count`, so a site rolls it with the
template's `MotionCount` hook on the part of the page around it; the package ships no
roll of its own. A column of numbers takes the `rg-figure` class on each cell.

The Points total is the exception: wrapping its section breaks the rule that makes the
total span the row. Pass `phx-hook` and `data-*` to `Regent.Points.total` instead; they
land on the element holding the figure, whose id is `"<id>-figure"`, so the site's roll
reaches the figure alone. While the total is loading or absent that element shows "…"
or "–", carries `data-placeholder="true"` and has no `data-count`. The template's
`MotionCount` rolls the `data-count` figures inside the element it sits on, not that
element itself, so a site that rolls the total brings its own hook for it.

Something a page waits for sits in `Regent.Primitives.waiting` with the same size
class as what it will show; the page passes `state` from its own read (`:loading`, then
`:slow` once it has waited 10 seconds, `:error` on a failure, `:ready`) and its retry
button in the `retry` slot. `Regent.Primitives.tick` takes `done`. The package moves
both in CSS, so the motion kit needs no hook or attribute for them; a list that lands
inside a waiting box still takes the kit's `MotionList`.

`Regent.Primitives.status_word` takes `id`, `word` (the word showing now) and `width`:
how wide its line stays, in `ch`, which is the width of a figure and not a letter, so
give what the widest word it can show needs ("Done" needs 5, "Waiting for you" 12; a
word wider than `width` widens the line). The page holds only that word. Import
`status_word.mjs` (copied by `mix regent_ui.assets`) once from the site's `app.ts`:
when a patch changes the word, the new one rises in and the old one leaves from a copy
in the component's `phx-update="ignore"` holder, aria-hidden and inert, removed when
its transition ends. Without the module the word changes at once. Reduced motion swaps
it at once either way, and a patch or reconnect that leaves the word as it was moves
nothing.

What a site changes when it takes this version (14 November 2026): every
`status_word` call drops `words` and `current` and passes `id`, `word` and `width`
(`<.status_word words={["Waiting", "Done"]} current={@word} />` becomes
`<.status_word id="pairing-word" word={@word} width={7} />`), and `app.ts` imports
`status_word.mjs`. A page using `Regent.Agents.activity` with `variant="line"` or
`Regent.Agents.fleet` needs only the import.

`Regent.Primitives.segmented` takes `id`, `label`, `name`, `options` (two to five
`%{value, label}`) and the chosen `value`; `event` puts the page's `phx-click` on each
choice, or the page's own form hears the radios by `name`. The server's value wins
after its redraw. Import `segmented.mjs` (copied by `mix regent_ui.assets`) once from
the site's `app.ts` so Home and End choose the first and last option; arrow keys work
without it. `Regent.Primitives.tabs` takes `id`, `label` and `tabs` (`%{label, current}`
with `href`, `patch` or `navigate`, at most five).

The motion kit moves both from these marks, and the package works without it:

- `data-travel` marks the control or the row of tabs for the kit's travel hook.
- The segmented control's indicator is `data-travel-indicator`. Its edges are
  `--rg-travel-start` and `--rg-travel-end` on the control, in cells (the second cell is
  1 to 2). The package slides them in CSS; the kit sets `data-travel="kit"` on the
  control once it moves them itself, which turns the CSS slide off, animates the
  leading edge first and the trailing edge after it (`spring({bounce: 0.15, duration:
  300})`), lets a press dragged across the cells carry the indicator and choose the
  cell it is let go over, and then removes its own values.
- A tab's bar is drawn by the tab with `aria-current="page"`. To slide it, the kit
  measures the tab before and the new one, sets `--rg-travel-x` (the old tab's left
  less the new one's, in px) and `--rg-travel-scale` (old width over new) on the new
  tab, and animates them to `0px` and `1`. It also scrolls the new tab into view in a
  row that scrolls.
- Neither moves for a key press or under reduced motion.

`Regent.Primitives.breadcrumb` takes `id` and `crumbs`: every level from the top, then
the page showing, at least two. Each is `%{label, icon}` (`icon` a Lucide name) with
`href`, `patch` or `navigate` on the levels above; a level above may carry `siblings`
(`%{label, href}`) for its chevron menu, and the page showing `card`, a few short facts
("PNG", "2400×3000", "4.2 MB"). Import `tip.mjs` once from the site's `app.ts` so the
card opens on hover as well as a press. The kit moves it from these marks:

- `data-crumbs` marks the list for the kit's crumbs hook; each crumb is an `li` with
  `data-crumb` (its name) and `data-place` (`first`, `gap`, `parent` or `here`).
- On a path change the kit compares the names: a new `here` rises 4px into place over
  280ms on `--ease-out`, crumbs that left fade out in 140ms on `--ease-out`, and the old
  `here`, now a level above, turns muted with no movement.
- The `[popover]` menus and the card grow from the button that opened them.
- Nothing moves for a key press or under reduced motion.

`Regent.Agents.activity` takes `id`, `steps` and `now` (the time the page was drawn),
and in its full form a `label` to read out ("Pira's activity"). `steps` is `:loading`,
`:unavailable` or the steps the viewer may see, oldest first, each `%{id, kind, label,
started_at, finished_at}`: `kind` one of `:read`, `:think`, `:tool`, `:write`,
`:waiting_for_you`, `:done` or `:failed`, any other raises; `label` names what the step
touched in one to four words, never a tool's inputs, a key, a wallet detail or a
message body. The state follows the times alone: no `started_at` is next, no
`finished_at` is running (or waiting for the person), both is done. The `action` slot
is the page's button for a step waiting for the person, given that step; `retry` is the
page's retry when the steps could not be read. `variant="line"` shows the latest
started step on one line. `Regent.Agents.fleet` takes `id`, `label`, `now` and `agents`
(`:loading`, `:unavailable` or `%{id, name, kind, href, steps}`; `href` `nil` for no
page). Neither runs a timer: the page sends new steps and a new `now` when it has them.
The package moves the tick and the running step's dash in CSS; the line's verb is a
status word, swapped with `status_word.mjs` imported. The motion kit may use these
marks:

- `data-activity` marks the list of latest steps for the kit's `MotionList`; each row is
  an `li` with `data-step` (the step's id) and `data-state` (`queued`, `running`,
  `asks`, `done` or `failed`), so the kit can tell a row that arrived from one that
  changed.
- `.rg-activity__rail` is each row's line; the kit may grow a new row's line down from
  the mark above.
- Each step's time is a `Regent.Primitives.figure`, carrying `data-count`.
- Nothing moves for a key press or under reduced motion.

`Regent.Charts.line` takes `id`, `label` (one or two words with the unit, such as
"Price (USDC)") and `series`: `:loading`, `:slow` (once the page has waited 10 seconds),
`:unavailable`, or one or two `%{name, points}`, points oldest first, each `%{at, value,
figure, time}`: `at` a `DateTime`, `NaiveDateTime` or `Date`, `value` a number, and
`figure` and `time` as the page shows them ("1,204.50", "12 Nov"). Anything else raises.
`fill` puts a flat fill under a lone series. The `period` slot holds the page's
`Regent.Primitives.segmented` and the `retry` slot its retry button. The rules are worked
out from the values; their labels group thousands and show the decimals the step needs,
so the label carries the unit. `--rg-chart-height` (12rem) sets the plot's height. Use
`trend` for a single price series to show its direction, first reading and endpoint.
When paired with `fill`, it shades the distance from the first reading.

`Regent.Charts.bars` takes an ordered list of `%{label, value, figure}` points.
Use short category labels. Values set the scale, and figures include units and
signs. The first item supplies the resting readout. Use `signed` for gains and
losses. For an empty list either chart keeps its height and shows an empty state.

Run `mix regent_ui.assets`, import `{ParticleChart}` from
`../vendor/regent_ui/particle_charts.mjs` in `assets/js/app.ts` and add it to the
LiveSocket hooks. Keep the chart ID stable as the page updates the values or kind.

```heex
<Regent.Charts.bars id="activity" label="Daily changes (%)" points={@changes}
  signed phx-hook="ParticleChart" />
<Regent.Charts.line id="history" label="Price (USD)" series={@history}
  trend fill phx-hook="ParticleChart" />
```

For a custom SVG in a positioned wrapper, mark the paths or polylines with
`data-chart-line`, rectangles with `data-chart-bar`, and fills with
`data-chart-area`. Use `const settle = capturePlot(svg)` immediately before
redrawing its marks, then `settle()` once after. The SVG needs a zero-origin
viewBox. `Regent.Charts.segments` supplies a reusable SVG mask for the bars.
Skip motion for keyboard changes and call `stopPlot(svg)` on teardown.
The hook handles this for shared charts. Both charts render without JavaScript.

The chart cursor and motion kit share these marks.

- `data-chart` marks the chart. The kit sets `data-chart-at` on it (the index of the
  point shown) and `--rg-chart-x` (that point's place across, 0 to 100), which shows the
  1px rule there; it removes `data-chart-at` when the pointer leaves or focus goes.
- `data-chart-plot` is the area the pointer follows. The kit gives it `tabindex="0"`, so
  Left and Right step through the points; it already carries `role="img"` and its label.
- Each point is a `tr` with `data-chart-point`, `data-x` and `data-y` (its place across
  and down, 0 to 100) in the chart's table, oldest first; its `th` is the time and each
  `td` a series' figure.
- `data-chart-readout="figure"` (a `Regent.Primitives.figure`, so `MotionCount` rolls it)
  and `data-chart-readout="time"` are the words above the chart; the kit writes the
  point's figure and time there, and puts the latest back when it lets go.
- `data-chart-line` (`0`, `1`) marks each series' path. On a new period the kit morphs
  the path to the new one (`svg.morphTo`, 280ms `--ease-in-out`) when the point counts
  match, otherwise crossfades it over 200ms.
- Nothing moves for a key press or under reduced motion.

`Regent.Cells.meter` takes `id`, `label` (what the meter shows, for screen readers),
`used` and `capacity` as the page shows them ("64", "100 Points"), `max` (the capacity
as a number above zero), `parts` in order, each `%{key, name, value, amount}` with
optional `icon` (a Lucide name) and `note` (one line), and `busy` (true while the total
is still being counted). `key` stays the same across renders and `value` is a number;
the values add up to at most `max`, and anything else raises. The `status` slot holds the
line above the bar and the `footer` slot the line under the parts, such as the page's
button. The package draws the meter still, in CSS, and runs no script. A site's hook
(passed like any attribute) may draw the moving picture with vgpu on the canvas behind
the cells, using these marks:

- The root carries `data-cells-state` (`idle`, or `counting` while `busy`, when it also
  carries `aria-busy="true"`) and `data-cells-capacity` (`max`).
- Each part is an `li` with `data-cells-key`, and in its `style` `--rg-cells-start` and
  `--rg-cells-share` (where it starts and how wide it is, as fractions of the capacity);
  its colour is the computed `--rg-cells-color`, the theme's `--color-category-1` to
  `-8` by its place, a ninth part taking the first again. The part's `.rg-cells__run` is the
  run's box in the bar: pointing at it, or at the row, lights the part, so the hook
  follows `pointerover` and `focusin` on `[data-cells-key]` to light it on the canvas.
- `[data-cells-canvas]` sits in a `phx-update="ignore"` stage, `aria-hidden`, behind the
  runs and the list, with no stacking number. It is as wide as the bar and reaches
  `--rg-cells-headroom` (48px, one bar high) above it, over the status line, so sparks
  can rise there: its height is the headroom plus the bar, and the bar's top edge is
  the headroom down from the canvas's top. Read the headroom once from the root's
  computed style (`parseFloat`, CSS px) and draw every cell that far down; the
  headroom holds only what leaves the bar. The canvas takes up no room and lets presses
  and text selection through to the words under it. The cells' measures are
  `--rg-cells-cell` (3px), `--rg-cells-gap` (2px) and `--rg-cells-rows` (10); the bar is
  as many whole cells as fit.
- Once a frame has drawn, the hook marks the root `data-cells-ready="true"`: the still
  cells give way to the canvas, as the foil card's do to its renderer, and the runs stay
  to be pointed at. The twinkle, the bright head while counting and the sparks when a
  part is released are the canvas's alone; the hook keeps still under reduced motion.

Import `pill_select.mjs` (copied by `mix regent_ui.assets`) once from the site's
`app.ts`: an open `details.rg-pill-select` menu a person can see then closes on Escape, handing focus back
to its summary, and on a press outside it in its own layer (its window, or else the
page). A `select` pill needs nothing.

Render `Regent.Structure.confirm` once in the root layout and import `confirm.mjs`
(copied by `mix regent_ui.assets`) once from the site's `app.ts`, before the LiveSocket
connects and in place of `phoenix_html`'s script: a press on any control with
`data-confirm` (the question) and `data-confirm-action` (one or two words on the button
that goes ahead, such as "Delete") then asks in that window, and the browser's own
confirm box never shows. Every `data-confirm` gets a `data-confirm-action`. The window
carries `data-opened-by="key"` or `"pointer"` while it is open, so the motion kit opens
it at once after a key press.

Import `tip.mjs` (copied by `mix regent_ui.assets`) once from the site's `app.ts`: a
`Regent.Primitives.tip` then opens while a mouse rests on its "i" or figure and closes a
moment after the mouse leaves that and its words; a click keeps it open. Touch, pen and
keyboard still open a tip with a press, without it.

`Regent.HolographicCard.card` owns the pointer-lit graphite foil card. Pass `id`, the
product's hook attribute and the content that sits on the face; the component renders the
face, a `phx-update="ignore"` stage holding `[data-holo-canvas]`, and the content on top.
`mix regent_ui.assets` copies `holographic_card.mjs` and its `.d.mts` next to the styles;
`createHolographicCardRenderer(canvas, size, onDeviceLost)` draws the foil with `vgpu`,
which the consumer pins itself, together with `@vgpu/wgsl`: both at 0.6.0. vgpu 0.6 only
accepts a prepared shader, so the renderer prepares the foil's WGSL as it loads. On
13 October 2026 the card was drawn in Chrome with 0.6.0: a full frame, lit by the pointer,
crown engraved. A typecheck does not prove this, because the renderer is plain
JavaScript; a site moving to another vgpu version draws the card before it releases. The
product owns the mount: when to load the
chunk, the frame loop, reduced motion, device loss and the pointer. It calls
`point(light)` with the pointer as fractions of the canvas the light falls on, `rest()` on
leave, and marks the root `data-holo-ready="true"` once a frame has drawn. The card never
moves. On a face the light keeps to a thick frame round the edge, `--rg-holo-frame` wide
(12px), which the renderer reads from the canvas on every resize; inside the frame the face
stays still graphite. Without a renderer the static foil in `holographic_card.css` is the
whole picture. Attribution for the foil material is in
`THIRD_PARTY_NOTICES.md`.

The same foil covers part of a card through `Regent.HolographicCard.foil`. As a face, pass
it in `capability_card`'s `foil` slot (or put it first inside any panel marked
`rg-holo-ground`) with `class="rg-holo-foil--face"`. As ink, put it beside an inline line drawing in a technical figure with
`class="rg-holo-foil--ink"`, set the canvas's `mask-image` to `holographicInkMask(svg)` and
pass the drawing's colour as `look.ink` and the colour it sits on as `look.ground`, so the
ink lights in the two palette colours that stand out from it. The renderer's fourth argument, `look`, also takes
`crown` (`false`, or `"beside"` to engrave it only where it stands clear of the content) and
`shine`, which scales the light against the account card's. Ink lights wherever it is,
with no frame. Every
surface on a page shares one GPU device.

Preserve the eight base palette values. Use Geist Sans for interface text, forms, tables
and figures, Geist Serif 400 for headings, and Geist Mono 400 for code only. Never
synthesize bold. The generator packages `Geist-Variable.woff2` and
`Geist-Italic-Variable.woff2` from `geist-font/Geist/webfonts/` and
`GeistSerif-Regular.woff2` from `geist-font/GeistSerif/webfonts/`; rerun `mix regent_ui.assets` and serve
`/fonts/regent-ui/` from the consumer origin.

A site moving to the Geist Sans version (1 December 2026) does this:

- Headings need nothing: `--font-family-title` is still Geist Serif at 400.
- `--font-family-ui` and `--font-family-paragraph` are now Geist Sans, so the site's own
  text in those roles changes face with no edit.
- Weights 500 and 600 now render in sans text, and `strong` and `b` render at 600. A
  `font-weight` above 400 left in the site's own CSS used to render at 400 and now shows;
  remove it or take it from `--font-weight-medium` or `--font-weight-semibold`, following
  `STYLE.md`.
- A table's header cells take 500 from the base rules, in place of the browser's bold. A
  site rule that set `th` to 400 or to bold is removed.

A site taking the field text floor and the wrapping button (3 December 2026) does this:

- The base rules now give every `input`, `select` and `textarea`
  `font-size: max(1em, var(--field-text-floor))`: 16px or more on a touch screen, the
  inherited size with a mouse. A site's own `font: inherit` on those three, written after
  the base rules, wipes that out: take them out of the site's reset (the base rules
  already reset them) and delete any copy of the floor or of the token. The same holds
  for a reset inside `@scope` (it outranks the base rules whatever its order) and for a
  stylesheet a page loads beside the main one, such as a showcase's own.
- A class rule that sets `font: inherit` on a field follows it with
  `font-size: max(1em, var(--field-text-floor))`, or drops the `font: inherit` when the
  base rules already give the same font.
- A site rule that gives a field a size of its own under 16px wraps it:
  `font-size: max(0.875rem, var(--field-text-floor))`. This covers a rule that shrinks
  the text of `rg-field`, `rg-select` or `rg-pill-select`.
- A page script that pins the `:root` tokens inline on an element, as a showcase does to
  show the design system's own look, leaves `--field-text-floor` out. The token follows
  the device; pinned at its 0px default it switches the floor off inside that element.
- `html` carries `text-size-adjust: 100%`, and `button` and `[role="button"]` carry
  `user-select: none` and `-webkit-touch-callout: none`. Delete the site's own copies.
- `.rg-button` wraps its label between words when it is wider than what holds it.
  Delete every `white-space: normal` the site set on a shared button. Keep
  `white-space: nowrap` only where a button must stay on one line and has the room.
  A grid that holds a button takes `minmax(0, 1fr)` columns, so its track can be
  narrower than the label.
- A label that only fit by running into its button's padding now wraps as well, and so
  does a button that only fit by pushing its grid column wider than the column's own
  room. Compare every page at ordinary text size before and after, at each phone width
  the site supports; a button that grows by a line is one of these. Where it looked
  right on one line, the site keeps `white-space: nowrap` on that button for as long as
  the label stays inside the button's edge, inside a container query measured in `em`
  (`@container (inline-size >= 15.375em) { .row > .rg-button { white-space: nowrap; } }`),
  so enlarged text still wraps it. The row that becomes the container holds buttons
  only, and takes `justify-self: stretch` where its grid would size it to its contents.

A site taking the wrapping address row and the link row (4 December 2026) does this:

- `Regent.Primitives.address` wraps: where its words and its icons do not fit side by
  side, the icons drop under the words. The row's smallest width is now its words
  alone, where it used to be the words and both icons, so it no longer pushes a
  heading, a list or a page wider than the screen. Delete any site rule written only to
  stop that. A layout chosen for its own sake stays.
- A row that ended in an ellipsis in a narrow place now shows its words in full, with
  the icons on a second line, and is taller there. Compare every page that shows an
  address before and after, at ordinary text size, at every width the site supports; a
  row that grows by a line is one of these. Where a row must stay on one line and has
  the room, the site sets `flex-wrap: nowrap` on it. The compact form, the points
  board row and a row inside a table cell already do.
- Put `rg-link-row` on every row of small links: a product's links, a trail, a set of
  linked chips. On a touch screen each link in it takes a press 44px tall around its
  words; with a mouse nothing changes. The link, its line and the row keep their size
  on one line, and a wrapped row's lines sit a press apart, so the row grows only
  where it wraps. The class sets nothing else, so the row keeps its own flex or list
  rules and its column gap. Delete any site rule that gave those links a touch size.
  A link inside a sentence is not a row and does not take it.
- The press is the link's `::after`. A link that draws its own `::after` (an arrow,
  say) loses it inside a link row: draw the arrow another way, in the link's words or
  as an icon inside it.
- In a list where only some items link (a legend), marking the list would set every
  line a press apart. Mark each linked item instead and give it the height on touch
  (`min-block-size: 44px`), so two linked items that wrapped one under the other keep
  their presses apart. regents.sh does this for Keyfleet's worldline legend.
- `Regent.Discussion` sizes its own links for touch: the links above the title, which
  are a link row, and a post's time. A post's line keeps its height. Delete any site
  rule that did either.

Supporting figure/band/panel surface and ink roles expose the other three palette
constants per brand; use their paired utility classes coherently, not random per-card
accents.
Shared selects reserve a 24px right chevron inset and 48px text padding, with native
forced-colors appearance. Primary CTAs are rounded plates (`--radius-md`, about 40px
tall, 16px inline padding, `--shadow-sm`) filled with `--color-button`
and `--color-fg-on-button`: the site's accent pair, except where it sits too close to
the page: Regents fills Charcoal with Platinum words in light and Platinum with
Charcoal words in dark, and Techtree in light fills its green-black with lime words.
A site part drawn to match the main button reads `--color-button`, not
`--color-accent`; to recolour one button, set `--rg-p-accent` (fill) and
`--rg-p-on-accent` (words) on it. On hover the fill moves 10% toward the words; focus
draws the ring outside the plate; a disabled primary is gray with no shadow. A Regents
main button in dark is Platinum, so it does not
show on a Platinum panel (`rg-support-panel`); put it on the page or a surface there,
or give that one button a pair of its own. Secondary CTAs
sit on the site's surface with a `--hairline-strong` edge and `--shadow-sm`; quiet
controls have no edge and take `--color-surface-hover` on hover.
The template's `hooks/motion/buttons.ts` supplies a single chevron nudge on pointer
entry and a small press response on pointer-down through Anime.js. Copy that module
and its `mountMotion` integration when adopting this package. CSS-only consumers
receive the same static appearance. Quiet, copy, theme and tab controls do not gain
CTA chevrons. Reduced motion and keyboard activation stay still. Hit areas never
scale and actions are never delayed. Disabled controls stay still.
Import canonical token CSS then
`primitives.css`, which now includes `structure.css`. Use `Regent.Structure` for the
optional page frame, section bars, rounded panels and technical figures, and existing
`Regent.Primitives` for primary/secondary/quiet buttons and indexed native disclosures.
Every corner comes from the radius scale: `--radius-xs` 4px, `--radius-sm` 6px,
`--radius-md` 10px (buttons, fields), `--radius-lg` 16px (panels, cards, menus, tips),
`--radius-xl` 24px (windows) and `--radius-full` (pills). A surface nested inside another
with an even gap takes the outer radius less the gap, written as
`calc(var(--radius-lg) - var(--space-1))`. Only the Cells meter's cells and the activity
marks stay square.

### Rounded look, 30 November 2026

The cut-corner look is gone; a site taking this version drops its own cut, bracket and
corner-mark styles in the same change. Removed, with what replaces each:

| Removed | Use instead |
| --- | --- |
| `--radius` | a `--radius-*` step |
| `--rg-cut-panel`, `--rg-cut-control`, `--rg-cut-nest`, `--rg-cut-nested-8`, `--rg-cut-nested-16`, `--rg-cut-chip` and every `clip-path: polygon(…)` cut | `--radius-lg` (panels), `--radius-md` (controls), `--radius-full` (chips), `calc` nesting |
| `--color-button-mark`, `--rg-button-border-color`, `--rg-button-mark-color`, `--rg-button-edge-ink`, `--rg-button-cut-ink`, `--rg-button-cut-gap`, `--rg-button-ring-ink`, `--rg-button-active-border` | nothing: the main button is a filled plate with `--shadow-sm`, and focus uses the shared ring |
| `--rg-dialog-cut`, `--rg-dialog-mark-length`, `--rg-dialog-fill`, `--rg-dialog-edge`, `--rg-dialog-cut-ink`, `--rg-dialog-mark-ink` | the window's `--radius-xl`, `--hairline` and `--shadow-lg` on `--color-surface-elevated` |
| `--rg-shimmer-color` and the card shimmer | nothing: cards hold still and their edge firms on hover |
| `--rg-p-control-border` | `--color-border-strong` |
| `--rg-p-tone` (a status pill's or notice's edge colour) | `--rg-p-tint`, the tinted fill behind it |
| `--pill-h` | `--radius-full` |
| Patchbay's fixed `--color-accent-tint` (`#E5EBFF` / `#273853`) | the shared mix below |

Added:

| Token | Value |
| --- | --- |
| `--radius-xs` … `--radius-full` | `4px`, `6px`, `10px`, `16px`, `24px`, `999px` |
| `--shadow-sm` | `0 1px 2px` at 6% black and `0 1px 3px` at 4% (18% and 12% in dark) |
| `--shadow-md` | `0 6px 16px -4px` at 12% and `0 2px 4px` at 6% (34% and 18% in dark) |
| `--shadow-lg` | `0 24px 48px -12px` at 22% and `0 8px 16px -4px` at 8% (60% and 24% in dark) |
| `--rg-layer-panel-shadow` / `--rg-layer-tip-shadow` | `--shadow-lg` / `--shadow-md` (were `none`) |
| `--color-accent-tint` | `--color-button` 9% into `--color-surface`, in oklab |
| `--color-success-tint`, `--color-warning-tint`, `--color-error-tint`, `--color-info-tint` | the tone 14% into `--color-surface` |
| `--color-surface-hover` | `--color-fg` 6% into `--color-surface` |
| `--color-surface-sunken` | `--color-fg` 4% into `--color-bg` in light; 25% black into `--color-bg` in dark |
| `--color-border-strong` | `--color-fg` 52% into `--color-surface`, at least 3:1 on every surface |
| `--rg-local-tint` | the tint a panel with its own fill hands to the status pills and field errors inside it |
| `--rg-p-tint` | the fill behind one status pill or notice, from its tone's tint |

Patchbay's light `--color-surface-elevated` is now `#FFFFFF` (was `#EAEDF4`); a Patchbay
fill that used it as a tinted block moves to `--color-surface-sunken`.

The page frame draws no rules: `Regent.Structure.frame` is a centred column with a gutter
each side, and its rows and rail carry no borders. `--rg-rule-width` is removed. A site
taking this version deletes any override that hid those rules.
Patchbay's `--color-border` is now the hairline `#DCE1EB` / `#2C3852` (was `#7B869B` / `#6D7D99`);
a Patchbay control that drew its edge in `--color-border` moves to `--color-border-strong`
to keep 3:1. A section bar marked
`rg-support-band` is a rounded strip of `--color-accent-tint` behind the body words, its
diamond in `--color-chart-line`, no longer a full-width slab of the support band colour.
Popovers grow in from 96% as they fade; under reduced motion they only fade. A window has
no motion of its own here: the template's motion script opens and closes it.

Page background SVGs are no longer used; the package ships no background component and no
background images. The source SVGs stay in `site svg backgrounds/` for future smaller
illustration sections. Remove product-owned background mounts during deliberate consumer
adoption.

## One site

Every regents.sh page wears `Regent.Site.bar` and stands in its product's look
(`STYLE.md`, One site). Only regents.sh takes it; no other site changes, and a page
without `data-product` renders as before. The regents chief adopts it on the `one-site`
branch:

1. Move the pin to the design-system commit that carries it.
2. Write three attributes on `<html>` in the root layout, all from the page's product id,
   one of the ids in `Regent.Site.products/0`: `data-product={product}`,
   `data-brand={Regent.Site.brand(product)}` and `data-home`, plus `class="rg-bar-page"`
   so anchor scrolling clears the sticky bar without a root `:has()` selector. `data-home` is the home
   colour, `ink`, `tangerine` or `blue`, and the layout always writes it: there is no
   default set, and without it Regents has no colours. Which set visitors get is Sean's
   later pick; until then the one-site branch may carry a preview control that flips
   `data-home` on the root, and the tokens follow at once.
3. Put the bar where the shell's header was. Its crown and product menu replace the
   shell's crown link and its apps menu; delete those and their styles and scripts.
   Whatever else the old header held is the chief's to place, in the links or in a page.

   ```heex
   <Regent.Site.bar id="site-bar" product={@product}>
     <:links>
       <a href={~p"/stake"} aria-current={@page == :stake && "page"}>Stake</a>
     </:links>
     <:account>
       <%!-- signed out: the theme switch, then Sign in --%>
       <%!-- signed in: the account's button, then Regent.Account.menu with its theme slot --%>
     </:account>
   </Regent.Site.bar>
   ```

4. Import `product_menu.mjs` (copied by `mix regent_ui.assets`) once from `app.ts`. The
   browser's popover opens and closes the menu without it; the module moves focus into
   the menu when it opens and adds the arrow keys, Home, End, Space and Tab. It listens on the
   document, so it needs no hook and works on controller-rendered and LiveView pages.
5. The links slot shows from 48rem up and is hidden below it; a product that needs links
   on a phone puts them in its page. Mark the page showing with `aria-current="page"`. A
   long set scrolls sideways in its own strip and never moves Account.
6. The account slot is the site's own, as the header's account control was. Signed out
   it holds the theme switch and Sign in; signed in, the account's button and
   `Regent.Account.menu`, with the theme switch in the menu's `theme` slot. A main
   `Regent.Primitives.button` in the slot wears the Regents plate on every product, and
   44px on a phone; the slot sets both itself.
7. The eight addresses are the regents chief's to confirm against the one-site router;
   each is one line in `Regent.Site.products/0` (`regent_ui/lib/regent/site.ex`), so a
   change is a design-system commit. Protocol is `/stake` and SIWA `/siwa`. At
   `origin/one-site` `22ed48dc` every address has a route except `/siwa`.
8. The root's attributes come from the root layout, which a LiveView navigation does not
   redraw. A link from one product to another loads the page with a plain `href`, as the
   bar's menu does, unless each product has its own live session.
9. The home page's own CSS reads the home colour from `--rg-home-ink` (small words and
   links), `--rg-home-large`, `--rg-home-line`, `--rg-home-picture`, `--rg-home-fill` and
   `--rg-home-on-fill` (the slab and the main button on home, and the words on them),
   never from a hex value.
10. The bar is `position: sticky` at the top of whatever scrolls it, on
    `--rg-layer-header`. Rebuild and look at a page of every product at 1440 and 390
    wide, light and dark: the bar is 64px tall, 56px on a phone, and the crown, the
    product button and Account sit in the same places on every product.

## Style check

`mix regent_ui.assets` copies `style-check.sh` with the styles. A site runs it from its
`platform/` directory, for instance from `make check`:

```bash
sh assets/vendor/regent_ui/style-check.sh
```

It reads the site's own CSS and scripts under `assets/` and its templates under `lib/`,
skipping `assets/vendor/`, `node_modules` and anything the site's git ignores, and prints
`file:line: rule: text` for each break of a `STYLE.md` rule: a shadow other than `none`,
a `--shadow-*` step or a layer token (`flat`),
stacking numbers outside an isolated artwork root (`stacking`), glass and blur (`glass`),
a weight above 400 written as a number or `bold` rather than taken from
`--font-weight-medium` or `--font-weight-semibold` (`weight`), a radius that is not a `--radius-*` step, a `calc` starting
from one, 50% or `inherit`, and any `polygon` clip (`shape`),
layout properties animated from scripts (`motion`), an `<svg>` that is neither hidden
artwork nor a named logo (`icon`), "KeyFleet" (`name`), page words that say how a
page is built (`words`) and a CSS gradient that does not blend `in oklch` (`gradient`).
It exits 1 when it finds any. It needs ripgrep, awk and perl.
The `gradient` rule arrived on 12 November 2026: a site that takes this version converts
its own gradients, writing `in oklch` after any direction, shape or starting angle
(`linear-gradient(to right in oklch, …)`), as `STYLE.md` "Gradients" says.
It exits 2, never 0, when it cannot check: one of those is not installed (it names which),
the root has no `assets/` or `lib/`, or a file cannot be read.
A stacking number counts as isolated when its rule sits inside the rule of the root that
sets `isolation: isolate`, written with CSS nesting (`.art { isolation: isolate; &::before
{ z-index: -1; } }`), as the package's own panel, button, dialog, figure and foil card do.
design-system's own `mix check` runs it over the package and passes with no breaks.

See [MOBILE.md](MOBILE.md) for the iPhone-oriented composition and acceptance contract.
Coarse/no-hover shared buttons retain a 44px minimum hit box, and text-like `rg-field`
controls have a 16px font floor without shrinking larger inherited text. Pointer-only
sticky hover no longer leaves button/card sweeps running on touch; keyboard focus
still works. These defaults do not fix raw product controls or stronger legacy CSS
overrides automatically. Product managers own adoption and actual-route checks.

See `STYLE.md` for the current API and real-component showcase commands. Shared changes
are verified first; consumer rollout follows visual acceptance and each app's own build.

## One edit, every consumer

- **Palette source:** `design_system_tokens.css`. The `site color palettes/` images document
  the approved values; edit the CSS tokens to change a palette.
- **Component source:** `regent_ui/lib/regent/` and `regent_ui/assets/`.
- `node scripts/generate-tokens-json.mjs` regenerates the JSON, the packaged token CSS and the
  packaged fonts; `--check` reports stale generated copies without editing files.
- Every consumer runs `mix regent_ui.assets` before its asset build. It copies the resolved
  package's CSS, JSON and browser modules into ignored `assets/vendor/regent_ui/`, its fonts
  into ignored `priv/static/fonts/regent-ui/` and its pictures (agent pictures, World's mark)
  into ignored `priv/static/images/regent-ui/`. Never hand-edit those outputs.
- Build each app after updating the shared revision. Production bundles are local assets, so
  deployed sites receive a change only after their own builds and deployments.
- Shared component edits reach every app that renders that component (see the Shared
  compositions table in `STYLE.md`). A shared token import does not turn a product-owned
  component into a shared one; avoid copying a component into an app to recolor it.

## Release builds

Each app pins one design-system commit in `platform/mix.exs`:

```elixir
@design_system "https://github.com/regents-ai/design-system.git"
@design_system_ref "<full commit>"
{:regent_ui, git: @design_system, ref: @design_system_ref, sparse: "regent_ui"}
```

`mix.lock` records the same commit. The release image runs `mix deps.get`, which fetches
exactly that commit; the repository is public, so the build takes no credentials. Only a
commit published on GitHub can be pinned, and a pin never names a branch.

## Taking a new release

Publishing a design-system commit starts the sites' updates; nothing moves on its own.
After the commit is on GitHub, run from an ash-template checkout:

```bash
scripts/regent-ui-update <full design-system commit>
```

For each of Regents, Autolaunch, Patchbay, Keyfleet and Techtree, the script works in that
site's standing update checkout (`worktrees/ui-standardization/update-<site>`), starts a new
branch from the site's `origin/main`, or from the branch given with
`--base <site>=<branch>` when a site releases from a release branch, sets the pin, updates
`mix.lock` for `regent_ui` alone, and runs `mix compile --warnings-as-errors`,
`mix assets.build` (which runs `mix regent_ui.assets`) and the site's `npm run typecheck`.
It commits the pin and lock on that branch and pushes nothing. It refuses a commit that
would drop design-system changes the site already has.

It ends with a table: each site is either **updated** (branch and commit named) or
**blocked** (the step that failed and its log). A blocked site stays on its old pin until
its owner fixes it; nothing is hidden. Each site's owner then reviews, pushes and releases
the branch as usual. Ash Template is updated first, by hand, as the place a shared change
is tried before the sites take it.

## Reproduce the build

Run `node scripts/generate-tokens-json.mjs --check` from the design-system root and
`mix check` from its `regent_ui/` directory. Then run `mix assets.build` inside each affected
consumer's `platform/` directory and review light and dark pages, a mobile viewport and
keyboard focus. Do not copy generated assets from another application's checkout.

## Consumers

The consumers are `repos/regents/platform`, `repos/autolaunch/platform`,
`repos/patchbay/platform`, `repos/techtree/platform`, `repos/ash-template/platform` and
`repos/keyfleet/platform`. Each pins `regent_ui` to one design-system commit, as under
"Release builds".

### Utility pages

Use `Regent.Utility.page` for standalone errors and recovery messages, with `class="rg-utility-page"`
on `<body>` so the page fills the screen on the utility ground without a `body:has()` rule. Use `rg-utility`
on account/settings content; `Regent.Account` sections and dialogs share the same
typography (Geist Sans, with Geist Serif headings) and neutral palette.
Shared OAuth consent markup must adopt the utility classes alongside this package;
release the shared CSS first. No consent policy, status or callback behavior changes.
Render `mix run ../scripts/render-utility-showcase.exs` from regent_ui for local
light/dark examples with synthetic account data. These are not live account sessions.
