# SDK-PRE-RELEASE-02 verification and adoption

[#294](https://github.com/papercraftgames/Estragon/issues/294) starts from
the merge of #293 at `4b9ea804812ceeb54030d2e9a8a2afbc9327875e`.
Verification used Linux x86-64 in Docker, Xvfb, Openbox for the stock package
editor, Mesa 22.3.6 llvmpipe, Node 24.22.2, Yarn 1.22.22 and the two
approved Godot binaries.

| Engine | Executable SHA-256 | Official Linux debug template SHA-256 |
| --- | --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` | `a0342a73eb533b5919af52cbc26defbd003fa6d5a1df5793a972e2fb6df66156` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` | `edaf3670eefe230dc711319e7bd4d08e546652a1c93922910d07baaf2d775fa0` |

The 4.0.4 official TPZ passed the release's SHA-512 listing. The 4.7
TPZ matched the release asset SHA-256
`9714459dc071907c0f3d5f17d608faf69e7cda21331fc5d39c4503ffa4e99eec`.
The contributor runner checks the extracted `linux_debug.x86_64` against
the table. The exported executables had those exact template hashes and
used separate PCKs. [Godot 4.0.4 artifacts](https://github.com/godotengine/godot/releases/tag/4.0.4-stable) ·
[Godot 4.7 artifacts](https://github.com/godotengine/godot-builds/releases/tag/4.7-stable)

## Runtime and export regressions

For fresh absolute output directories, use the established engine binaries
and extracted template layout described in
[the selected-resource guide](../SELECTED_SCENE_EXPORT.md).

```sh
bun install --frozen-lockfile
bun run check
git diff --check origin/main...HEAD

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
export ESTRAGON_EXPORT_TEMPLATES=/proof/sdk294/export-templates
engine4=/proof/engines/Godot_v4.0.4-stable_linux.x86_64
engine7=/engine-cache/Godot_v4.7-stable_linux.x86_64
native() {
  xvfb-run -a -s '-screen 0 1280x1024x24' sh -c '
    openbox >/tmp/sdk294-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"
  ' sh "$@"
}
native tools/check-sdk-dogfood.ts --engine "4.0.4=$engine4" --engine "4.7=$engine7" \
  --output /proof/sdk294/packed-sdk
native tools/check-selected-export.ts --engine "4.0.4=$engine4" --engine "4.7=$engine7" \
  --output /proof/sdk294/export-rendered
native tools/check-geometry.ts --focused --engine "4.0.4=$engine4" --engine "4.7=$engine7" \
  --output /proof/sdk294/geometry
native tools/check-lists.ts --engine "4.0.4=$engine4" --engine "4.7=$engine7" \
  --output /proof/sdk294/lists-final
```

The clean `0e4790ab3e1800633bbb0fbf5c7d75d258a31a9a` SDK and geometry
proofs used the final addon production files. The direct Yarn install
matched all 116 addon UIDs and the development tarball SHA-256
`79f1eb1b1fe6e62bb69bbefd07ce2dbc9721b4395779e01e8fa65012dfe87ceb`.
Each engine passed 59 existing source-query assertions and 25 existing
rotation assertions, plus the foreign context and new nine-assertion
retained-leaf tests. Focused geometry passed build, math, frontend,
native, rendered game and transactions on both engines. Later test
harness changes have separate provenance below.
Typecheck and all 33 policy tests passed. The UID audit found 485 active
scripts with 485 unique canonical UIDs. The website check, build and static
output audit passed on Node 22.23.5 with 32 pages, 1,983 links/assets and 52
pinned excerpts.

## #290 — Incremental same-host leaf reuse

Compare the same 240-row fixture against merged main, which already
indexes foreign sibling names. For each phase use a fresh project root,
copy the chosen revision's addon and the same test directory
`tests/sdk_dogfood/reactivity` to `res://reactivity`, set the Compatibility
renderer, and run:

```sh
"$engine7" --headless --audio-driver Dummy --path "$project" --script res://reactivity/build.gd
xvfb-run -a -s '-screen 0 1280x1024x24' "$engine7" --audio-driver Dummy \
  --path "$project" --script res://reactivity/fixture_probe.gd
```

All 30 same-host updates retain the 240 rows and the status node. Native
property writes stay at 30. Each run checks idle, reentry and the separate
child-host and direct-native controls. The original render-call counters
and one native layout sort identify the unaffected work. The new counters
separate full visits from guarded retained-leaf visits. A dynamic branch
continues through the full path. A cached raw object can still be mutated,
so reuse compares the actual current primitive values and shape. Parent
preflight always checks layout, sibling names and foreign ownership.
The retained leaf test covers independent mounts of a shared descriptor,
native overrides and reparenting, mutation, rollback and reactive repair,
foreign rescue, branch replacement and suspend/reentry.
[Runtime contract](../CORE01_REACTIVITY.md#reuse-of-validated-native-leaves)

| Matched 4.7 stage | Merged main | Candidate |
| --- | ---: | ---: |
| Full normalization / validation / preflight / reconciliation visits, each | 7,350 | 150 |
| Guarded leaf reuses in each phase | 0 | 7,200 |
| View evaluation median, ms | 0.252 | 0.277 |
| Normalization median, ms | 4.032 | 2.982 |
| Intrinsic validation median, ms | 1.447 | 0.760 |
| Preflight median, ms | 18.445 | 8.718 |
| Rescue planning median, ms | 3.957 | 4.051 |
| Reconciliation median, ms | 17.913 | 10.190 |
| Projection median, ms | 1.388 | 1.458 |
| Observed native sort, µs | 11 | 9 |
| Same-host computation median, ms | 48.183 | 28.796 |
| Mutation to drawn frame median, ms | 54.944 | 35.401 |

The 30 host commits, 30 cache hits, 60 misses, 7,320 native sibling
visits and 30 actual writes are present in both traces. Independent
child computation still uses 30 child commits and zero host commits.
Its measured computation median was 1.367 ms on main and 1.206 ms on
the candidate. Layout observations bracket the test's native sort signals
and do not measure GPU time. The guarded checks and parent bookkeeping
remain linear in the number of retained siblings.
[Main trace](sdk-pre-release-02/reactivity-main.log) ·
[Candidate trace](sdk-pre-release-02/reactivity-candidate.log)

## #286 — Stock selected-content export

On merged main, the 4.7 scene-only preset exported a PCK successfully but
the executable could not preload `runtime/composition/element.gd`.
The pack included the generated host and omitted its runtime files,
including `state.tres`, and the authored Badge and imported texture.
The same failure in a scene-only text-resource preset isolates resource
selection from conversion. The verified preset explicitly selects the
scene, both generated Scripts, the native runtime subtree and a texture
referenced by UID in authored Gogo. A fresh native import supplies the
UID-to-path association. The build resolves the literal UID to the
resource path, and the PCK contains the native import remap, texture
payload and UID cache. The selected PCKs exclude compiler/editor scripts,
Gogo source, source maps and an unrelated scene.

| Native launch | 4.0.4 | 4.7 |
| --- | --- | --- |
| All resources, text resources | PASS, 136 members | PASS, 254 members |
| Scene only, default conversion | UNTESTED | FAIL, 7 members |
| Scene only, text resources | FAIL, 5 members | FAIL, 6 members |
| Explicit selected resources, text resources | PASS, 83 members | PASS, 153 members |

The failed controls produced executables, and the runtime log surfaced
the missing preload. The paired passing executable proof injected native
pointer input and captured the drawn frame after the retained button
changed to Count 1. It checked visible pixels in the imported logo from
the reusable Gogo component and inspected the actual PCK directory.
The explicit PCK SHA-256 values were
`9ca6e55b11cd843e8ad064c5f5f9096460b08ac8a9887dfe034be82a69034d51`
on 4.0.4 and
`33cabcc7c4dcf400ba8e2c07d0ea43293b9a063140ba0c877376b1d72eab43eb`
on 4.7. [4.0.4 rendered artifact](sdk-pre-release-02/export-4.0.4.png) ·
[4.7 rendered artifact](sdk-pre-release-02/export-4.7.png)

The 4.0.4 all-resources development attempt with binary conversion
wrote a PCK and reported editor shutdown resource leaks. The paired
positive runs use text resources to match the supported recipe.
[Supported preset and IDE guidance](../SELECTED_SCENE_EXPORT.md)

## Broad F03 repair

The unchanged 4.0.4 main build reproduces the ambiguous `Header` at
`examples/proportions/Layout.gogo:12:6` under the normal project-wide
source roots. Both authored `Header.gogo` files are legitimate. The
proportions fixture intends a plain Estragon Box for its grid area.
It now preloads that base under the exact `Header` alias and regenerates
its existing Script and map. No resolver precedence or source roots
changed. The broad test verifies the same inventory scenarios with the
current authored diagnostics for deliberate duplicate-name and unknown
property failures.

The broad runner at `c5295b3aec18ff49e75d57855b7de6a3699a8d14` passed
build, import, runtime, rejection, editor and rendered visualization on
both engines. Each passed 56 runtime and 52 editor assertions. The original editor section
also exposed a stale test replacement that left the invalid-root case
unchanged after the Inventory root acquired a leading `direction` attribute.
The proof now asserts that the intended invalid replacement changed the
source and exercises that rejection. After the broad build and native
scenarios, the editor part uses the Inventory source root for its repeated
Play and rollback cases.

## Distribution and backlog

The [beta.61](https://github.com/papercraftgames/Estragon/releases/tag/v0.1.0-beta.61)
and [beta.62](https://github.com/papercraftgames/Estragon/releases/tag/v0.1.0-beta.62)
release assets each include the ZIP and checksum. Downloaded ZIPs passed
the release checksums and `unzip -t`. For each exact npm version, the tar
matched `dist.integrity`, the existing provenance verifier matched the
registry SLSA envelope to its tag, source and publish workflow, and every
ZIP addon entry matched the npm addon bytes. Both license copies match
the upstream MIT text. Version markers, member lists and UID uniqueness
were checked.

| Version | Reviewed tag source | ZIP bytes / files / UIDs | ZIP SHA-256 | npm tar SHA-256 |
| --- | --- | --- | --- | --- |
| beta.61 | `3c1d975c0062678a8d471bfc5a928497eed8e36f` | 903,276 / 235 / 111 | `5faea000da4c10a7f1fbdb35758ec4a2beacc92dde1a9a6652669a6f47bd3fb3` | `8653165b97f8c5c260c22a570bc4d56352151fbeb687539190f91f515876d14a` |
| beta.62 | `a3279f9bd2d8578939830414bacdae31e9eeca56` | 920,196 / 241 / 114 | `af3b7ea9b2cf4311833a18bb29125212a0e02d8af7beff9f1d8599b5cc995353` | `fb93afe798048487f3d5f25bf03c49ee004660a350422a489f6fa709ca0a6891` |

Both historical releases are complete on GitHub. Storefront submission
and acceptance remain owner-controlled and unverified. The local preview
uses the synthetic `v0.0.0-beta.0` overlay in memory through the existing
`releaseContext`, `packAddon`, and `packAddonZip` calls. No Git tag exists
for the proof. The paired test ZIP was 961,850 bytes, 245 files and 116
canonical UIDs. Repeated archives matched SHA-256
`5be4fe477b76e69711c8478dc8ae08707503ea1d7f6cf5de681c908af44e8dc7`.
Its preview npm tar SHA-256 is
`f819c4be6633ee54639b2a2732318e7400388cb6f2ac8457aa5fb9ea10b6701e`.
All staged addon files matched, including the semantic API and native
runtime resources. The ZIP adds the MIT license and ZIP-specific README.

```sh
native tools/check-standalone-live.ts --zip-only=/proof/sdk294/preview-zip \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/sdk294/standalone-zip
```

The standalone ZIP Live View path passed through real isolated game and
target build processes. It exercised native input, retained count and
node identity, first draw, incompatible revisions, preflight rollback,
repair, coalescing and real post-commit retirement. The tool rehashes the
installed ZIP payload after use. The stock ZIP consumer passed compile,
24 runtime assertions, plugin discovery and cold activation on each engine.
Those activation stages used the test harness at `e755c539`, with the
4.7 run ending after activation and the unchanged-file audit. The later
4.0.4 dock/Play proof failed in the existing stock editor harness.
The attempted editor restart exposed a Godot progress-dialog error during
startup. The ZIP Live View result above comes from the supported
standalone SDK session and is independent of that editor result.

### Stock ZIP editor follow-up on PR #295

The unchanged stock editor probe ran on fresh projects and editor settings
with the same official Linux 4.0.4 binary listed above, Xvfb at
1280 × 1024 × 24 bits, Openbox and Mesa llvmpipe. Each clean checkout built
its own preview ZIP with the in-memory `v0.0.0-beta.0` overlay.

| Original run | SDK source | Preview ZIP SHA-256 | Stock editor |
| --- | --- | --- | --- |
| Merged base | `4b9ea804812ceeb54030d2e9a8a2afbc9327875e` | `a98cc1e87085c73acda0a055beccb45e4c8f19871b9da511a5e3738e195609ea` | FAIL |
| PR candidate | `c2941fc1457ecb4d7460e9374adb49d69b7c1fd4` | `5be4fe477b76e69711c8478dc8ae08707503ea1d7f6cf5de681c908af44e8dc7` | FAIL |

Both runs passed extraction, compilation, import and 24 runtime assertions.
The editor discovered the ZIP's plugin and version, activated it, generated
code and a source map, and restored the Counter scene. Both then exited 1
after the first failed assertion, `PACKAGE_EDITOR_CHECK dock selects source:
false`, and the runner reported `Error: Package consumer editor failed`.
The Godot process exited on the probe assertion. The identical diagnostic probe on both
original ZIPs observed an empty `get_file_type("res://examples/counter/Counter.gogo")`
with scanning idle, `gogo` present in the configured text extensions, and no
selected file in the visible dock tree. The stock dock had no indexed source
to select. [PR #285's earlier passing runs](https://github.com/papercraftgames/Estragon/pull/285)
remain historical evidence. The matched comparison establishes the failure
on the merged base and on the PR candidate. The expanded probe also failed
its new index check on the original candidate ZIP before restoring the
fixture scene.

An instrumented run separated extension registration from indexing. A
post-startup scan indexed both `Binding.gogo` and `Counter.gogo` as
`TextFile`, and the installed addon opened the authored Counter in the
native editor with its highlighter. In Godot 4.0.4, `is_scanning()` can
report idle before the finished scan thread is joined. At that point
`scan()` silently declines a new request. Cold registration now queues
a scan after the editor processes the extension setting, and the 4.0
path keeps a declined request pending on the existing debounce timer.
The revised probe requires the source to be indexed before it restores
or requests indexing for the test scene.
[Godot 4.0.4 filesystem scan implementation](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/editor_file_system.cpp)

The next run passed cold indexing, authored navigation, Current Play
and pointer input. Its first failure was `stock Save writes the authored
Gogo edit: false`. Godot 4.0's native Save checks the TextFile timestamp
before writing. The older pre-Play bridge has already verified and
written the Gogo buffer through FileAccess. The revised probe delivers
the normal editor refocus notification while that buffer is clean, then
accepts the stock Reload prompt for that tab under the editor's default
reload policy. The prompt listed both `Counter.gd` and `Counter.gogo`.
The probe accepts those fixture files and verifies the native Save
wrote the CodeEdit's final text, including the editor's normal indentation
conversion, before checking Live View.
[Godot 4.0.4 Script Editor focus and Save handling](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/plugins/script_editor_plugin.cpp)

To reproduce, run from each clean checkout. Set `preview_zip_dir` and
`fresh_output_dir` to fresh absolute paths. Use the `native` wrapper from
this ledger.

```sh
PREVIEW_ZIP_DIR="$preview_zip_dir" node --experimental-strip-types --input-type=module <<'JS'
import fs from 'node:fs';
import { packAddon } from './tools/pack-addon.ts';
import { packAddonZip } from './tools/pack-addon-zip.ts';
import { releaseContext, REPOSITORY } from './tools/release-context.ts';
const output = process.env.PREVIEW_ZIP_DIR;
const tag = 'v0.0.0-beta.0';
const event = {repository: {full_name: REPOSITORY}, inputs: {candidate_tag: tag}};
const context = releaseContext(event, 'workflow_dispatch', 'refs/heads/local-verification', tag);
packAddon(output + '-tar', true, context);
fs.mkdirSync(output);
packAddonZip(output + '-tar', output, tag, context.sourceHead, 'packages/estragon/ZIP-README.md');
JS
native tools/check-package.ts --zip-only="$preview_zip_dir" \
  --engine "4.0.4=$engine4" --output "$fresh_output_dir"
```

The stock proof exercises both native Play commands with autosave disabled.
Each run launches a fresh child, saves the latest authored buffer, clicks
Increment, then applies a stock Save title edit through Live View. The child
checks the new rendered title after draw, count 1, and the same native Count
and Title node IDs. The consumer also checks source map parity, rendered
Counter captures, generated UIDs and installed ZIP bytes.

The final clean run at `72b348771170049251419b242a2f258e57d7b1af`
passed extraction, build, import, runtime (24 assertions), stock editor
(17 assertions) and visual checks in 54.51 seconds. Both Play paths passed
the native Reload and Save sequence under the default reload policy. The
preview ZIP SHA-256 is
`7a4b4f280621ddd93651697314d6bd25d228e27b1ce8bce1d96fcba7bf72e7a5`.
The manifest has 245 entries including 116 UIDs. Compared with the original
candidate ZIP, only `addons/estragon/editor/plugin.gd` changed. Installed
addon bytes and generated UIDs passed the post-run audit. This follow-up
used automated native editor and rendered game checks on Linux 4.0.4.
The expanded ZIP probe on 4.7 and manual interactive smoke were untested
in this follow-up.

The live issues #268, #269, #270, #271, #278, #289 and #291 are closed with
their delivery records. The merged website implementations are #272, #273,
#276, #277 and #279 respectively. Their deployment and owner evidence
remain summarized in [work status](../WORK_STATUS.md#official-website).
The website cleanup is complete. The remaining release disposition is
#284's owner storefront step, plus review of #286 and #290 in this batch.
For a future marketplace entry the native target is Godot 4.0+, with
Linux 4.0.4 as the tested minimum patch and pinned Linux 4.7.0 as the
other tested engine. The beta package uses MIT and should remain labelled
prerelease. [Distribution handoff](https://github.com/papercraftgames/Estragon/issues/284)

## IDE and release handoff

Use the [unreleased package changelog](../../packages/estragon/CHANGELOG.md)
as the candidate release-note draft. After a separately authorized release,
the IDE catalog and project locks can identify the exact published Tar/ZIP,
SDK version, addon and engine/template digests. Advertise source-query v1
only when the installed SDK reports that capability. Existing locks keep
completion and definition support. The IDE worker continues to guard the
project and buffer revisions and applies edits through its own transaction.
The native 3D rotation fix preserves authored degrees. Mixed Designer mode
and camera acceptance stay in the IDE. The explicit resource preset supplies
the supported Linux debug export profile for IDE #66. [Source query API](../SOURCE_QUERIES.md) ·
[IDE Batch 2 PR #93](https://github.com/papercraftgames/estragon-ide/pull/93)

Manual interactive smoke, additional platform templates and storefronts
are untested. The npm publish and independent ZIP attachment workflows
retain their existing release boundaries.
