# WEB-03 review evidence

The library includes nine runnable scenes from the reviewed source at
`a9ec4e8d2c76de81eae5eba68648d94f250e31d4`. The
[examples portion of the source manifest](source-manifest.json) names the
authored files, exact excerpt ranges, scene attachments, prior native
revisions, and nine archived native captures.

## Fixtures and native verification

| Tutorial | Prior native scope |
| --- | --- |
| Counter | Both approved Linux engines ran the direct installed Counter at `5478f0e`. The displayed Count: 1 capture is from the earlier P05 direct package run at `1585cac`. [Beta consumer](../../../docs/PACKAGING.md#current-source-consumer) · [P05 proof](../../../docs/evidence/P05_PACKAGE_SPATIAL.md) |
| Native composition and native 3D | Both approved Linux engines rendered and played the scenes at `3643d9e`. Current TwoD explicitly selects row layout and ThreeD supplies scale 1 where its lengths are authored in world-sized units. The archived runs precede those explicit settings. Scene files and shared native actions are unchanged. [Paired GGX acceptance](../../../docs/evidence/E05_SCENE_COMPONENTS.md) |
| Keyed components | Both approved Linux engines ran the Named gallery at `7c5bdc2`, including reorder, focus and conditional removal. [Named components evidence](../../../docs/evidence/CORE03_COMPONENT_IDS.md) |
| Typed native inputs | Both approved Linux engines ran the Values gallery at `a430ffb`, including both slider axes and native menu and numeric editing. [Value controls evidence](../../../docs/evidence/UI05_VALUES.md) |
| Typed data | Both approved Linux engines ran the Gallery at `c4fd448`, including collection hydration and native row actions. [Paired data regression](../../../docs/evidence/CORE03_COMPONENT_IDS.md#qualified-regressions-and-source-boundaries) |
| Layout presets | Both approved Linux engines ran the Layouts gallery at `d59b0cf`, including native Play after editor repair. [Final paired layout editor proof](../../../docs/evidence/E03_PAIRED_NAMES.md) |
| Responsive Grid and Wrap | Pinned Linux 4.7.0 ran the legacy ResponsiveGallery at `594041f`. Earlier 4.0.4 collector failure remains documented. The published PNG is an earlier native render at `9de6acf`. [Gallery regression](../../../docs/evidence/LAYOUT03_RESPONSIVE_RECIPES.md#legacy-gallery-regression) · [Archived render](../../../docs/evidence/L0910_RESPONSIVE_GRID.md) |
| Text and scroll | Both approved Linux engines ran TextLayout at `3d0617c`, including native wrapping, viewport changes and focus. [Text form proof](../../../docs/evidence/TEXT01_NATIVE_TEXT.md) |

The reviewed examples were unchanged by WEB-03. Git blob checks verified
all nine current authored sources and scenes against the manifest. All
nine scenes and seven Gogo files match their cited execution revision.
The two older GGX source deltas are identified above and on the pages.
The publication audit also compares each emitted capture byte-for-byte
against its original. Native runs and images are reused from the cited
Linux evidence. Fresh local Godot execution and manual visual Godot
testing were outside this website-only effort.

The other audited galleries remain available in the repository.
The older reactive, two-way, Input, Checkbox and inventory galleries overlap
the selected state examples. The node_runtime scenes focus on imperative
native APIs. Browser demos remain WEB-04.

## Website verification

- Node 22.23.5 and Corepack Yarn 1.22.22 ran the [website commands](../../README.md#local-preview).
  Frozen install, Astro check, build, dist audit and preview passed. The
  dist audit verified 47 public files, 29 HTML pages, 1,825 links/assets,
  52 exact excerpts and nine complete native examples.
- The TypeScript source validator rejected a mismatched scene pair, source
  digest drift, capture engine mismatch, capture digest drift and a scene
  root with its Script attachment removed even when the scene digest matched.
  The Counter source and 3D scene URLs also resolved through the GitHub API.
- Chrome 158.0.8127.108 passed the seven page/viewport checks below and axe
  reported no WCAG 2.0/2.1 A/AA violations on those samples. Keyboard skip
  focus, the mobile menu, heading links, previous/next links, and 200% text
  reflow passed. The main copy button wrote the exact checked-in Counter file.
  The denied-clipboard path selected the complete visible code. Chrome's
  selection omits the final empty line. The homepage install copy still works.
  WebKit 26.0 passed mobile disclosure and readable full source with
  JavaScript disabled.
- Root `bun install --frozen-lockfile` and `bun run check` passed 31 policy
  tests. `actionlint .github/workflows/website.yml` passed with 1.7.12.
  The library and captures are outside the addon package.
- WEB-02 is live. The first `/examples/` deployment and HTTPS verification
  follow owner merge.

## Browser captures

| Width | Pages |
| --- | --- |
| 1440 px | [Examples](catalogue-1440.webp), [Counter](counter-1440.webp) |
| 768 px | [Value controls](values-768.webp) |
| 390 px | [Examples](catalogue-390.webp), [Counter](counter-390.webp), [3D adapters](spatial-390.webp), [Full source and copy](copy-390.webp) |
| 320 px | [Responsive Grid](grid-320.webp) |

Serve the production preview on port 4321. With Chrome installed, run
the following from the repository root to reproduce the web checks:

```sh
repo_root="$(pwd)"
browser_check_dir="$(mktemp -d)"
cp website/evidence/web03/browser-smoke.ts "$browser_check_dir/browser-smoke.mts"
cd "$browser_check_dir"
printf '{"private":true}\n' > package.json
corepack yarn@1.22.22 add --exact playwright@1.58.2 @axe-core/playwright@4.11.1
corepack yarn@1.22.22 run playwright install webkit
node --experimental-strip-types browser-smoke.mts "$repo_root"
```

The smoke writes the website PNGs into the temporary directory. The
committed browser captures are WebP copies. Native PNGs retain their
original tested bytes.
