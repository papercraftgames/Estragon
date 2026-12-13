# P01 — scoped native addon package preparation

[#104](https://github.com/papercraftgames/Estragon/issues/104) records the first public beta, published locally on 2026-11-06. Current betas publish to [@papercraftgames/estragon](https://www.npmjs.com/package/@papercraftgames/estragon) using GitHub’s npm Trusted Publisher workflow. See the [beta readiness audit](#beta-readiness-audit--release-01-206) and the current owner policy below.

## Retained live scene inventory from P01

P01 retained these 11 scenes. The example tree has expanded since that inventory. Inspection found no obsolete eager/static binder implementation to delete; deleting useful cases merely to show cleanup would lose coverage. Gogo and generated GD/maps/UIDs are paired and current; the existing audit rejects stale maps, dangling references, duplicate UIDs and retired entrypoints. Historical compatibility/research/report trees marked .gdignore remain archival. Original Assets, license/copyright and author attribution remain unchanged.

| Scene(s) | Supporting source | Native verification |
| --- | --- | --- |
| counter/Counter | Counter.gogo + generated script/map/UID | Native UI runtime/editor/graphics; distribution/cold/pack; fresh npm consumer |
| ggx/TwoD, ggx/ThreeD | Gogo + generated pairs, base.gd/probe_2d.gd/probe_3d.gd | GGX native metadata/runtime/editor/2D+3D graphics and distribution/cold/pack |
| reactive/Demo | Model/State/Demo Gogo + generated pairs | Reactive runtime/editor/graphics and distribution/cold/pack |
| composition/Counter | Model/Counter Gogo + generated pairs | Composition runtime/editor/graphics and distribution/cold/pack |
| conditional/Counter | Child/Counter Gogo + generated pairs | Conditional runtime/rejection/editor/graphics and distribution/cold/pack |
| inventory/Inventory | Item/Row/Inventory Gogo + generated pairs | Keyed runtime/rejection/editor/graphics, profiling and distribution/cold/pack |
| bindable/Demo | Model/Derived/Demo Gogo + generated pairs | Model/class-wide runtime/editor and distribution/cold/pack |
| twoway/Demo | Model/Row/Demo Gogo + generated pairs | Actual pointer/two-way runtime/editor/graphics and distribution/cold/pack |
| node_runtime/TwoD, node_runtime/ThreeD | Authored scenes + demo.gd/UID | Native adapter/core/runtime/editor/graphics; now explicitly included in distribution/cold/pack |

Paths are relative to examples/. No example is shipped inside the npm artifact. Tests are separate consumer fixtures, not a second addon or package. The fresh-consumer proof copies only the canonical authored Counter.gogo/.tscn (no repository generated code/Assets), plus test-only editor/runtime instrumentation. README/current architecture/language/status claims are updated for merged F01–F06. plugin.cfg now describes native compilation instead of Bun. Current public entry links use the transferred repository; historical ADRs/evidence and old issue URLs remain facts with GitHub redirects. No bulk rewrite of historical records or copyright reassignment.

## Artifact contract

Root `package.json` remains private `estragon-tooling`, with existing Bun scripts unchanged. The **actual published GitHub prerelease tag** is the only release-version authority. Git source `addons/estragon/editor/plugin.cfg` uses `0.0.0-dev`; `packages/estragon/package.json` stays unversioned. Git users and plain local packs therefore identify themselves as development checkouts. Installing a tagged npm release gives both npm and Godot metadata the exact tag-derived version, with no source version-bump PR.

When packaging, the packer materializes the deterministic `estragon-tag-overlay-v1` recipe in a temporary stage: replace the single development plugin version and generate the npm manifest with the same validated version. It never edits the checkout. Every other allowlisted file stays byte-identical to reviewed source. Optional standalone native acceptance can independently reconstruct this context and verify direct Yarn installation and Godot metadata, but the release workflow does not run those tests.

An actual release context requires the canonical repository, clean exact event SHA, published non-draft prerelease, strictly formed tag/ref, resolved tag target and reviewed-main ancestry. Packaging binds every file to reviewed source and the two authorized substitutions. The manifest records tag and release identity, recipe, mode, version and file hashes. Missing or altered overlay data cannot authorize publication. The packer creates a local tarball; it never publishes.

The exact allowlist is all tracked required `addons/estragon/**` (`.gd`, stable `.gd.uid`, `.gd.txt` diagnostic bridge, `.tres`, `.cfg`) plus package README/CHANGELOG/package.json and byte-identical root LICENSE. New file types require explicit review. There are currently no addon-owned raw asset/.import dependencies; supplied Assets are unnecessary and excluded. The full compiler/editor/native runtime/description manager and optional profiling Resources are included. No lifecycle scripts, JS compiler, executable bin, dependencies, tests, examples, raw Assets/screenshots, git internals, .godot, node_modules, .npmrc/secrets or evidence output goes in the tarball.

Packing validates canonical UID uniqueness, plugin path and literal native dependencies; runs `npm pack --dry-run --ignore-scripts --json`; checks exact file membership; packs twice and compares SHA256; unpacks and checks every byte against source. `package-manifest.json` outside the package records clean/dirty source head, exact file hashes, content hash, tar hash, npm integrity/version, overlay context and reproducibility. The publish workflow pins npm 11.21.2. Yarn remains normal dependency management; no Bun migration is smuggled into packaging.

From a directory outside the root's historical Bun packageManager context:

```sh
corepack yarn@1.22.22 node --experimental-strip-types /absolute/Estragon/tools/pack-addon.ts /tmp/new-absolute-addon-package --require-clean
```

This plain command produces a development-version package. The publish job supplies the actual event context via `--release-context`; that option cannot accept a release version from an arbitrary CLI argument. Omit `--require-clean` only for truthful development inspection (manifest then records dirty source); release/CI requires clean source. The tool invokes npm pack locally, not registry publication. Same-source repeated pack is checked; do not assume byte identity across arbitrary npm versions. Per-file/content hashes remain the semantic identity and CI pins the pack implementation.

## Standalone Godot addon ZIP

DIST-01 adds a conventional Godot addon archive for the Asset Store and itch.io. Use the versioned `estragon-*.zip` listed under **Assets** on the matching [GitHub prerelease](https://github.com/papercraftgames/Estragon/releases) when available. Extract it into the existing project root and enable **Estragon** in **Project > Project Settings > Plugins**. The configuration is `res://addons/estragon/editor/plugin.cfg`. The [ZIP README](../packages/estragon/ZIP-README.md) covers switching from Yarn and running the Counter.

Every shipped script, resource, UID and config comes from the tag's own npm packer, including its tag-derived plugin version. The ZIP adds the original MIT license and a standalone README beneath `addons/estragon/`. npm-specific metadata stays in the npm tarball. The archive uses sorted, uncompressed entries and fixed ZIP metadata for reproducibility.

Publishing a reviewed prerelease automatically starts the independent **Attach standalone Godot addon ZIP** workflow. It checks the exact prerelease, canonical tag and reviewed-main ancestry, then attaches the ZIP and its SHA-256 checksum. Releases with a reviewed SDK compatibility declaration also receive [`estragon-sdk.json`](SDK_RELEASE_DISCOVERY.md) after GitHub confirms both payloads. Exact partial uploads can resume. If all expected assets match, a rerun succeeds without writing. Conflicting bytes or incomplete upload records require owner review.

### Backfill beta.61 after merge

The beta.61 and beta.62 prereleases both have ZIP and checksum attachments.
Their downloaded bytes and exact npm addon parity were verified during
#294. The historical dispatch remains available if an owner-approved
backfill is needed for an eligible release. [Read-only verification](evidence/SDK_PRE_RELEASE_02.md#distribution-and-backlog)

An owner can run this with authenticated GitHub CLI, using the exact published tag recorded in the [DIST-01 handoff](https://github.com/papercraftgames/Estragon/issues/284):

```sh
gh workflow run addon-zip.yml --repo papercraftgames/Estragon --ref main -f tag="$TAG"
```

The dispatch re-packs the published tag and verifies the npm registry tarball's exact integrity and provenance. It uses the reviewed ZIP README from main for beta.61, whose source tag predates the ZIP tooling. Later tags supply their own README. After the workflow succeeds, download the two attached files into a fresh directory and verify the checksum:

```sh
gh release download "$TAG" --repo papercraftgames/Estragon --pattern "estragon-${TAG#v}.zip*"
shasum -a 256 -c "estragon-${TAG#v}.zip.sha256"
```

Use the same verified ZIP for both storefronts. The workflow handles GitHub attachments only. The owner enters the version and submits it in the storefront.

### Read-only candidate and focused consumer

Use Node 24, npm 11.21.2, GitHub CLI and unzip from a checkout with up-to-date canonical main and tags. The candidate command reads GitHub and npm and writes into a new absolute output directory:

```sh
node --experimental-strip-types tools/release-addon-zip.ts preview /absolute/new-zip-output "$TAG"
```

On Linux with Xvfb, software OpenGL and the two verified engines, exercise that candidate through the standard package consumer:

```sh
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a node --experimental-strip-types tools/check-package.ts \
  --zip-only=/absolute/new-zip-output --output /absolute/new-zip-proof \
  --engine 4.0.4=/absolute/official/linux/godot-4.0.4 \
  --engine 4.7=/absolute/pinned/linux/godot-4.7
```

The consumer extracts the exact ZIP into a fresh project, uses the standard plugin location and checks generated Gogo output, native input and Live View. See [testing setup](TESTING.md) for Linux engine authentication and graphics dependencies.

Packaging an application scene uses the independent [Godot selected-resource export recipe](SELECTED_SCENE_EXPORT.md).

## Yarn-to-Godot install contract

See the standalone [package README](../packages/estragon/README.md).

Installations contain the features of their published tag. For the current beta, use the explicit `beta` dist-tag in the Godot project root:

```sh
yarn add --exact --ignore-scripts @papercraftgames/estragon@beta
```

Keep the package where Yarn installs it. Do not copy, symlink or ignore the addon. Before opening the editor, add its full configuration path to the existing `editor_plugins/enabled` list in `project.godot` (preserve other enabled plugins):

```ini
[editor_plugins]
enabled=PackedStringArray("res://node_modules/@papercraftgames/estragon/addons/estragon/editor/plugin.cfg")
```

Godot's Plugins panel discovers candidates under `addons/`; the enabled-plugin project setting accepts a full `res://` configuration path outside that directory. Yarn installation alone does not enable the plugin. Install dependencies before opening Godot; keep only one Estragon tree to avoid duplicate classes/UIDs. Commit the package manifest/lockfile and plugin setting, retaining the package's stable `.gd.uid` sidecars. Godot alone handles editing and Play after installation.

Explicit authored preload aliases reference the chosen installation, for example `preload("../../../node_modules/@papercraftgames/estragon/addons/estragon/runtime/composition/element.gd")` in a Gogo file whose generated script lives three directories below the project root. As with ordinary GDScript, relative authored imports resolve from the **generated script's directory**. Canonical registered widget class names also work after Godot indexes the project. Internal dependencies are script-relative; compiler-injected dependencies are calculated from installed Resources and the actual output directory. A different project-relative installation needs only matching authored imports and the plugin configuration setting; no production source edits. Standard `addons/estragon` placement remains supported.

Author `.gogo` files and normal `.tscn` hosts referencing generated scripts. Optional `gogo.config.json`: `{"version":1,"source_roots":["src"]}`. Native save and main/current Play compile with actual-path validation, invalid/unsavable-source rejection, rollback and repair. Generated files must be rebuilt after relocating an installed addon, just as authored imports must be updated.

P02 [#111](https://github.com/papercraftgames/Estragon/issues/111) replaces the former copy-based consumer contract. `tools/check-package.ts` provides seven development verification stages (pack/install/build/import/runtime/editor/visual), with separate direct, nonstandard relocated and standard consumer runs inside each native stage. The direct consumer uses Yarn's untouched `node_modules` package, with no ignored tree, copied addon, symlink or repository fallback. The relocation cases move the single installed addon before import. Test-only fixtures configure authored imports for their chosen locations; package scripts and generated outputs are never rewritten.

Each consumer compiles fresh Gogo and typed bindings, imports native classes, exercises retained pointer/model updates, deletes generated executables/maps and the editor cache, then actually activates the EditorPlugin through the full configuration path to rebuild before opening the scene, tests saved/unsaved main/current Play rejection/rollback/repair, and renders initial/changed/resized captures. Every package byte/UID remains checked after Godot. Optional standalone certification/consumer tests may run the **direct** layout; the release workflow does not run consumers. The original 3-layout/full suite remains an opt-in regression check. Routine CI remains tiny. Exact outcomes and limitations are recorded on #111/its PR.

Godot's native enabled-plugin loader accepts full resource configuration paths in both [4.0.4](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/editor_node.cpp#L3316) and [4.7](https://github.com/godotengine/godot/blob/4.7-stable/editor/editor_node.cpp#L4114). The [4.0.4 Plugins panel discovery code](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/editor_plugin_settings.cpp) searches addons; that UI discovery boundary does not prohibit full-path activation. Native consumer evidence, rather than source inspection alone, determines acceptance. No engine patch or install-time helper is needed.

## GitHub Release → npm publishing (owner policy, 2026-11-25)

**Release is publishing, not a second test pipeline.** Code checks run during PR/main development and review. Publishing a reviewed GitHub prerelease with a strict `v0.<minor>.<patch>-beta.<iteration>` tag now starts **one `publish` job** in `.github/workflows/npm-release.yml`. No automatic certification, pre-publish Godot test, independent prepare job, native consumer, registry polling, extra result job or step after `npm publish`. The separate `ci.yml` workflows and manually dispatched `certify.yml` remain available for development/optional investigations; they are **not** dependencies of publication.

The release job checks out the actual event source/tag with full history, keeps the canonical-repository and reviewed-main-ancestor/tag/source authorization in `currentContext()`, and builds the tag-versioned addon tarball using `tools/pack-addon.ts --require-clean --release-context`. The packer applies the existing `estragon-tag-overlay-v1` to staged npm and Godot metadata without modifying committed source, and produces the package bytes necessary to publish. These are packaging operations, not a rerun of native UI tests.

The job then runs `npm publish` on that tarball with `--access public --tag beta --provenance --ignore-scripts`, using the existing `npm-publish` environment and `id-token: write` Trusted Publisher/OIDC authorization. **The workflow succeeds when this publish command succeeds and ends immediately.** There is no npm token or fallback publishing path. An npm refusal, including a duplicate immutable version or failed OIDC authorization, is a genuine publication failure; no post-publish verification can turn a successful publication red.

The prior pipeline had `certify → prepare → publish → consumer → result`; this is now **historical only**. In [beta.39 release run 45700419735](https://github.com/papercraftgames/Estragon/actions/runs/45700419735), npm publication succeeded but the subsequent Godot 4.7 consumer hit a transient unavailable registry attestation while 4.0.4 passed. Removing the post-publish gate prevents that class of false-negative release. This change is not retroactive for an already published version; future GitHub releases use the simplified workflow.

### First publication (historical, 2026-11-06)

The owner initially published a reviewed beta locally and subsequently configured the package-specific npm Trusted Publisher for organization `papercraftgames`, repository `Estragon`, workflow `npm-release.yml`, environment `npm-publish`. The npm package already exists; no bootstrap token, second npm account authorization or manual publish is necessary for normal future releases.

### Optional read-only certification

A developer can separately dispatch `ci.yml` with `verification_mode=certification`, a candidate branch and `candidate_tag`. That runs diagnostics and can generate candidate evidence, but **does not gate a release**, does not publish and is not automatically triggered by `npm-release.yml`.

```sh
gh workflow run ci.yml --ref CANDIDATE_BRANCH -f verification_mode=certification -f candidate_tag="$CANDIDATE_TAG"
```

This is optional, not an additional step when publishing.

## P05 — L06 spatial consumer regression

Beta.16 certification stopped before publication on the package fixture's obsolete unscaled numeric3D assertion. P05 [#158](https://github.com/papercraftgames/Estragon/issues/158) verifies the current default100px/world-unit conversion and explicit1 migration in the real installed consumer, with unchanged production API and release gate. [Exact two-engine/full-stage/all-layout proof and recovery](evidence/P05_PACKAGE_SPATIAL.md). The local development-overlay gate is not published-tag certification or publication permission. Do not rerun the old beta.16 workflow expecting new source or move that tag; after review/merge, current-source read-only preview and any new prerelease/tag are owner-controlled.

## Beta readiness audit — RELEASE-01 #206

This is a development snapshot from 2026-12-04. The owner had already published beta.60, a [published prerelease with ID `468735756`](https://api.github.com/repos/papercraftgames/Estragon/releases/468735756). The tag resolves to reviewed main `5478f0e6b4a23069db85e60ef7ad11566dc16865`, the merge of #266. At the time of the audit, the [npm registry](https://registry.npmjs.org/@papercraftgames%2festragon) reported beta.60 on `beta` and beta.3 on `latest`. Use the explicit `@beta` selector for the current beta channel.

### Published package

- The [release event run](https://github.com/papercraftgames/Estragon/actions/runs/47275079160) succeeded with one `publish` job on the exact source above. Its pack step used npm 11.21.2 and its publish step used Trusted Publisher with provenance.
- A read-only local replay used the published GitHub release response and exact clean tag checkout with `tools/pack-addon.ts --require-clean --release-context` under npm 11.21.2. The `estragon-tag-overlay-v1` manifest had 237 files and 111 canonical script UIDs. Both staged npm and plugin versions matched the beta.60 tag. The Git plugin metadata stayed at `0.0.0-dev`.
- The registry tarball downloaded from the beta entry’s `dist.tarball` URL matched the reconstructed bytes, with SHA-256 `63b4487199ff1c3564ce770994600072beb98b1cb47f7cf9b2d8cc384e342910` and registry integrity `sha512-+UyCADLP0zKYw4ChmO0GqPeLMGKAGWkmIOqZVM7ZDU9CrpWFMoR+J4w0SSOO7k8kTRWwNB6RR4XhAM11AfkeIg==`. The repository verifier checked that the signed SLSA bundle identifies the exact tar digest, reviewed source, tagged workflow, and GitHub-hosted builder. The bundle invocation identifies run `47275079160`, attempt 1. The registry exposes the attestation in `dist.attestations.url`.

### Current-source consumer

Fresh development verification used the same clean merged source `5478f0e6b4a23069db85e60ef7ad11566dc16865`. The existing direct-only runner installed the untouched Yarn tarball into isolated Counter projects. Both native runs passed pack, install, build, import, runtime, editor and visual stages. Each passed 24 runtime and 50 editor assertions. The editor proof enabled the package at its full plugin path, rebuilt missing generated GDScript and maps, preserved stable UIDs, and checked native edit, main/current Play, rejection, rollback and repair. Rendered captures showed Counter increment, reset and resize. The installed package inventory and content checks passed.

| Approved Linux engine | Executable SHA-256 | Result |
| --- | --- | --- |
| `4.0.4.stable.official.fc0b241c9` | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` | 7/7 direct consumer stages passed |
| `4.7.stable.official.5b4e0cb0f` | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` | 7/7 direct consumer stages passed |

Both used development tarball SHA-256 `e923c9207a9fd02ff4501b60b0f9202d8343d3369b9dafba44d4a9bd59e7f06a`, packed with npm 11.13.0. Every addon file hash matched the addon used in [#266's direct-Yarn revised editor and selected-resource pack proof](evidence/HOT01_FOCUSED_PERFORMANCE.md#native-regression-evidence-and-limits). That paired run exported a selected-resource pack in text-resource mode and launched it in a separate bare process on both engines. The current audit reused that export/reopen proof. Relative to the published tar, the addon hashes differ only in the plugin version line.

The docs snapshot `39cf8c032c3bd4f40a980dc34e4ab0ae9bfb0776` packed cleanly with SHA-256 `cf8079164287b1ba641d93bca476b59059694c993bd3a5239721c633ff01d849`. Its 237-file payload differed from the fresh development consumer in the package README and CHANGELOG only. All addon bytes, UID sidecars and package version metadata matched.

```sh
export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
xvfb-run -a sh -c 'openbox >/tmp/estragon-release01-openbox.log 2>&1 &
exec corepack yarn@1.22.22 node --experimental-strip-types tools/check-package.ts "$@"' sh \
  --direct-only --engine 4.0.4=/absolute/official/4.0.4/godot \
  --engine 4.7=/absolute/pinned/4.7/godot --output /new/absolute/direct-evidence
```

The bounded native path completed without the historical shutdown failures. Manual interactive smoke, macOS, current GogoDemo, binary-conversion export and full platform certification were outside this audit. The audit is separate from publication. After owner review, the owner can merge and choose whether to publish another beta through the existing GitHub prerelease workflow.
