# WEB-01 review evidence

The approved reference is on the left and the production preview is on the
right. The previews use the original clipped poster and editable LondonTwo
headings. The code and install sections extend farther down the page because
they show the runnable Counter excerpts and actual setup steps.

| Viewport width | Full-page comparison |
| --- | --- |
| 320 px | [Reference and preview](comparison-320.webp) |
| 390 px | [Reference and preview](comparison-390.webp) |
| 768 px | [Reference and preview](comparison-768.webp) |
| 1024 px | [Reference and preview](comparison-1024.webp) |
| 1440 px | [Reference and preview](comparison-1440.webp) |

## Verification

- The [website commands](../README.md#local-preview) passed with Node 22.23.5
  and Corepack Yarn 1.22.22. Astro check reported zero errors, warnings and
  hints. The production preview and the development server returned HTTP 200.
- `yarn run check:dist` verified eight public files, their references, the
  original brand assets, one accessible headline, and exact source excerpts
  and install commands. Both source and scene URLs resolve to existing paths
  on `main`. PaperCraft Games and the public npm beta registry endpoint
  returned HTTP 200. The npm package UI returned HTTP 403 to the command-line
  request, so npm package availability was verified through the registry.
- Chrome 158.0.8127.108 passed at all five widths. The smoke exercised the
  actual font and artwork, one accessible H1, explicit white under a dark
  browser preference, reduced motion, no horizontal overflow, 320 px reflow
  at 200% root text size, 200% visual zoom, keyboard focus and skip link,
  native code disclosure, navigation, and copy success and fallback.
  Axe reported zero WCAG 2.0/2.1 A/AA violations with the disclosure open at
  each width. WebKit 26.0 passed the 390 px navigation and command display
  with JavaScript disabled.
- `bun install --frozen-lockfile` and `bun run check` passed at the repository
  root, including 31 policy tests and the reproducible curated addon pack.
  The website, reference and font are outside the native addon package.
  `actionlint .github/workflows/website.yml` passed with actionlint 1.7.12.
- The GitHub Pages API confirmed Actions publishing, the configured custom
  domain, HTTPS enforcement, and a `main` branch rule for the deployment
  environment. The canonical URL returned HTTP 404 before the first
  deployment. The first workflow deployment and live HTTPS check depend on
  owner merge. Native engines and a manual Godot visual session were outside
  the local website verification.

## Reproduce the browser smoke

Start the production preview on `127.0.0.1:4321` using the website commands.
With Google Chrome installed, run this from the repository root:

```sh
reference="$(pwd)/Assets/Website/estragon-threshold.html"
browser_check_dir="$(mktemp -d)"
cp website/evidence/browser-smoke.ts "$browser_check_dir/browser-smoke.mts"
cd "$browser_check_dir"
printf '{"private":true}\n' > package.json
corepack yarn@1.22.22 add --exact playwright@1.58.2 @axe-core/playwright@4.11.1
corepack yarn@1.22.22 run playwright install webkit
node --experimental-strip-types browser-smoke.mts "$reference"
```

The smoke writes the reference and implementation PNGs in the temporary
directory. The committed comparisons use ImageMagick `+append -quality 88`.
