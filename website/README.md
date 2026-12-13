# Estragon website

The official site is [estragon.papercraft.games](https://estragon.papercraft.games/).
Use this directory from a full Estragon checkout. Astro reads the root README,
the native Counter source and the original brand files during the build.

## Local preview

Use Node **22.23.5** and Corepack Yarn **1.22.22**.

```sh
cd website
export ASTRO_TELEMETRY_DISABLED=1
corepack yarn@1.22.22 install --frozen-lockfile --non-interactive
corepack yarn@1.22.22 run check
corepack yarn@1.22.22 run build
corepack yarn@1.22.22 run check:dist
corepack yarn@1.22.22 run preview --host 127.0.0.1
```

Open the printed local URL. Use `corepack yarn@1.22.22 run dev` for live editing.
Edit homepage copy, metadata and navigation in [home.md](src/content/site/home.md).
The snippets use [Counter.gogo](../examples/counter/Counter.gogo) and the
[installation examples](../README.md#get-started). Update the excerpt boundaries
in [repository-source.ts](src/lib/repository-source.ts) when the upstream sections
move or their declarations change. The dist check verifies the excerpts, links,
metadata and public file allowlist against the checkout.

## Guides and API reference

Edit the typed Markdown under [src/content/articles](src/content/articles/).
Each section has an `index` at order zero, unique slugs and an explicitly ordered
sidebar. Use relative-to-site links beginning with `/` for topic navigation.
The article's `sources` point to reviewed repository files. The source revision
in [documentation-source.ts](src/lib/documentation-source.ts) pins those links.

Record every code excerpt in the article frontmatter. Provide the repository
path, inclusive line range, language and a note on surrounding context. The
`sha256` covers the selected lines joined with LF, with no extra final newline.
Review the new range, its claims and prerequisites when refreshing an excerpt.
Use `yarn run build` and `yarn run check:dist` to verify the rendered text and
cross-page anchors. The build publishes `/docs/source-manifest.json` with the
reviewed revision, linked sources, excerpt ranges and hashes. The [WEB-02
evidence](evidence/web02/README.md) includes a review copy.

## Native examples

Add a walkthrough under [src/content/articles/examples](src/content/articles/examples/)
using the existing article layout. Its `example` metadata pins one checked-in
Gogo file and scene, their SHA-256 digests and the prior native run. The build
checks the scene root's generated Script attachment and reads the source
directly for full-file copy. Add exact code excerpts for the lines discussed.

Use a named, source-qualified native capture for an illustrative image. The
build copies only explicitly referenced PNGs to `/examples/captures/`, preserving
their original bytes. The source manifest includes the reviewed scene, evidence
revision and capture provenance. See the [WEB-03 review evidence](evidence/web03/README.md)
for the selected fixtures and known limits.

## Demo showcase

The catalogue and detail pages read [typed demo content](src/content/demos/).
Go Do's source and native capture are pinned to its reviewed public repo
revision. The Counter is a single-thread Godot Web export that loads on request.
The ordinary Astro build copies the reviewed static files. Use the separate
[export recipe](demo-export/README.md) to regenerate and audit the Counter.
The [WEB-04 review evidence](evidence/web04/README.md) records the layout
comparison, native capture provenance and browser behavior.

## Estragon IDE showcase

The homepage IDE feature uses typed content in `src/content/site/home.md` and
`src/components/IDEFeature.astro`. It links to the separate public IDE repository
and its releases collection, including prereleases. The bundled
`public/ide/media/estragon-ide-scene.png` is the original 1440 × 900 native development capture
from [the reviewed IDE revision](https://github.com/papercraftgames/estragon-ide/blob/1e22be663133f644ae6699981bddc4f725949d93/docs/evidence/ide-uxr-07/scene-dark.png), Git blob
`de78e66960ad67018cd66d56ef6bd785ea3f8f7b`. It is not a mockup or a claim to depict the latest binary.
The dist check verifies the original blob digest, image dimensions, alternative
text, release and repository links, and site-wide navigation anchor. Replace a
capture only with reviewed native evidence and update the metadata and checks.

## Link behavior

Keep internal page navigation in the current tab (right arrow where an arrow
is used); use a down arrow for an in-page jump. Reserve the diagonal arrow
for explicit new-tab actions, including the featured IDE download, source and
capture, shared GitHub navigation, demo source and featured reference actions.
These links use `target="_blank"`, `rel="noopener noreferrer"`, a decorative
arrow and an accessible new-tab announcement. Ordinary inline citations remain
normal links. The dist check enforces the diagonal-arrow contract on every
generated site page.

## Artwork and LondonTwo

The [approved Threshold reference](../Assets/Website/estragon-threshold.html) stays
in the repository. The site uses its fixed, clipped poster artwork as a
decorative image and supplies a single semantic heading. The visible lead and
section headings use editable LondonTwo text. The logo and font are bundled from
their original files in [Assets](../Assets/).

François Bruel's [London archive](https://www.dafont.com/london-between.font)
contains the original `london_README.txt` and a `LondonTwo.ttf` with the exact
repository Git blob `3048bf81037f2f792812df1bbba246c6e76c7ff3`. The author's
notice grants use and redistribution when there is no charge. The public site
and font are free. [The distributed notice](public/london_README.txt) preserves
the author's text with UTF-8 encoding and normalized line endings. The addon
itself uses its [MIT license](../LICENSE).

## GitHub Pages

[Website CI](../.github/workflows/website.yml) checks and builds affected PRs.
A successful build on canonical `main` uploads only `website/dist` and deploys
through the `github-pages` environment. The existing Actions publishing source
and custom domain settings supply the deployment configuration. After the first
owner merge, check the Pages run and open the canonical HTTPS URL to verify the
homepage and its assets.

The [review evidence](evidence/README.md) records the browser comparisons and
package-boundary checks for WEB-01.

## Analytics

The canonical site's consent-gated integration sends custom events directly
through the existing Google tag to the Estragon GA4 stream. See the
[analytics guide](docs/analytics.md) for the automatic page-view privacy
settings, activation, event definitions and receipt verification.
