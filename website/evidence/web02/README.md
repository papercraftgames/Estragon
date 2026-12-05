# WEB-02 review evidence

WEB-02 adds nine guide pages under `/docs/` and nine reference pages under
`/api/`. The [public API inventory](../../src/content/articles/api/index.md)
names the covered classes, syntax and interfaces. Private runtime/compiler
bookkeeping, historical prototypes, full native accessibility/platform
certification, and the separately planned tutorials and demos are outside
the publication.

The [source manifest](source-manifest.json) is the review snapshot of
`/docs/source-manifest.json`. Its entries link to the audited repository
revision `1438d6e6e0ab023d853316f1085a6fda7891a088`. The 27 code excerpts
are exact checked-in source ranges with SHA-256 digests and explanations of
any omitted context. Existing native examples supply the Gogo/GGX, and the
repository README supplies install commands. The responsive recipe comes
from the existing native fixture. [Current tested platform boundaries](../../../docs/NODE_UI.md)

## Captures

| Viewport | Pages |
| --- | --- |
| 1440 px | [Guides](guides-1440.webp), [API index](api-1440.webp), [GGX composition with native excerpts](ggx-1440.webp) |
| 768 px | [Layout and lengths](layout-768.webp) |
| 390 px | [Guides](guides-390.webp), [API index](api-390.webp) |
| 320 px | [Input and choices](choices-320.webp) |

## Checks

- The [documented website commands](../../README.md#local-preview) used Node
  22.23.5 and Corepack Yarn 1.22.22. Frozen install, Astro check, build,
  publication audit and local preview passed. The audit checked 28 public files,
  19 HTML pages, 1,084 link and asset references, and 27 exact excerpts.
- In an isolated checkout, `yarn run build` rejected a duplicate slug, negative
  sidebar order, missing repository file and modified Counter excerpt. The
  local publication audit also caught a cross-page homepage fragment during
  development. The header now consistently targets `/#demo`.
- Chrome 158.0.8127.108 passed the seven listed page/width combinations with
  no horizontal overflow and no reported axe WCAG 2.0/2.1 A/AA violations.
  The smoke checked keyboard skip/focus, mobile disclosure, heading anchors,
  previous/next links, homepage transitions, and 200% text reflow. Headless
  WebKit 26.0 passed installation excerpts and mobile disclosure with
  JavaScript disabled.
- At the root, `bun install --frozen-lockfile` and `bun run check` passed
  all 31 policy tests. `actionlint .github/workflows/website.yml` passed
  with 1.7.12. The examples and Godot sources are unchanged. This effort
  reused the existing [Counter and native gallery acceptance](../../../docs/TESTING.md)
  and the [responsive Grid evidence](../../../docs/RESPONSIVE_LAYOUT.md#container-responsive-named-areas).
  No local Godot compilation, engine execution, or manual Godot visual session
  ran for this documentation change.
- The homepage was already available over HTTPS after WEB-01. The new routes
  require the owner merge and successful Pages run before live verification.

## Reproduce the browser checks

Serve the production build on port 4321 with the [website commands](../../README.md#local-preview).
With Chrome installed, run from the repository root:

```sh
browser_check_dir="$(mktemp -d)"
cp website/evidence/web02/browser-smoke.ts "$browser_check_dir/browser-smoke.mts"
cd "$browser_check_dir"
printf '{"private":true}\n' > package.json
corepack yarn@1.22.22 add --exact playwright@1.58.2 @axe-core/playwright@4.11.1
corepack yarn@1.22.22 run playwright install webkit
node --experimental-strip-types browser-smoke.mts
```

The smoke writes PNG captures to that temporary directory. The committed WebP
files preserve the full page at the tested viewport width.
