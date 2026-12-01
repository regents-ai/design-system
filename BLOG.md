# Shared blog presentation

Generated Markdown headings exclusively own `blog-section-*` IDs. Product shells
must not use that namespace; section names such as “Title”, “Content” and “Theme
Control” must never target the article title, main container or theme button.

`Regent.Blog.gallery/1`, `article/1`, `contents/1` and `not_found/1` provide the
standard editorial layout for Regents, Techtree, Autolaunch and Patchbay.
Data must come from the validated `regent_blog` catalog in `elixir-utils/blog`;
never pass request-supplied HTML into the article component.

Each product names its page and its address: `gallery/1`, `article/1` and
`not_found/1` take `name` and `path` (Regents: `name="Articles" path="/articles"`).
The components link only to that address and use no other word for the page.

- Gallery: one narrow reading column under a large heading and nothing else above the
  list (no line under the heading; STYLE.md, Few words on screen). A plain list in the catalog's order, newest
  publication date first: no pictures, authors, cards or categories. Each post is one
  link holding its date, title and a summary cut to two lines. From 48rem the dates sit
  left of a dotted rail that fades out below the list, each post's tick lit in the
  chart colour beside its title; on phones the date sits above the title.
- Load more: the first nine posts show. Each next nine sit in a native `details`
  nested in the one before; its summary is the "Load more" control and hides once
  open, so the list simply grows. It needs no script, and every post is in the page
  for search engines and find-in-page.
- Article: centered title, author/X/date, wide cover, readable prose, sticky left
  contents rail with active section on desktop and a native disclosure on mobile.
- An article may supply `authors`, an ordered list of maps with `name` and `x`
  (a validated HTTPS X profile URL). Every author gets its own byline link. If
  absent or empty, the existing `author` and `author_x` fields supply one author.
- Typography follows the shared contract: Geist Serif headings, Geist Sans body, Mono code. Surfaces/ink inherit the active product and light/dark palette.
- Native fragment links work without JavaScript. The small `blog.mjs` enhancement
  updates active sections, accounts for a sticky site header, and renders local
  KaTeX as accessible MathML. It does not fetch posts, mutate auth or own themes.
- Products compose their existing header and light/dark control. Autolaunch's blog
  preference is separate from its market's existing OS-following behavior.
- Images are author-owned assets, not automatically generated product artwork.
- Prose table cells keep a 10rem minimum width so narrow pages do not break words
  into single letters. At 40rem and under the minimum is dropped and a cell is as
  narrow as its longest word (never split): a two-column table fits a 320 px phone,
  and a wider one scrolls inside its region. The catalog renderer's `.rg-blog-table` region contains
  horizontal scrolling and carries a name and `tabindex="0"`. Custom Markdown
  compositions must retain that wrapper; do not hide page overflow to mask a table.
- `structure.css` includes `blog.css`; `mix regent_ui.assets` stages `blog.mjs`.
  Consumers import the staged module and invoke `mix regent_blog.assets` before
  bundling. Do not edit generated vendor copies or fork these styles per product.

Authoring instructions and an unpublished example live in each monorepo's root
`blog/`. Keep release source contexts and pinned dependency revisions aligned when
shipping a shared component change. Development/example data is not a published post.
