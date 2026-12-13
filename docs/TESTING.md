**Current beta checks:** Follow the [routine CI and publish-only policy](CI_PERFORMANCE.md). Choose feature-specific verification below when a change needs native evidence. The [RELEASE-01 audit](PACKAGING.md#beta-readiness-audit--release-01-206) records the bounded current distribution proof.

# Current native-addon verification

## S01 / S02 local 2D styling

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-styling.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /new/absolute/evidence` runs direct-Yarn native compiler/rejections/runtime/render/input/Inspector/completion/main/current Play/restart checks, including S02 Text/Rect/Button/Toggle content/alias/state/controlled-input proofs under Xvfb/Openbox/software graphics. It audits installed package bytes and UIDs unchanged, uses isolated settings and never enables the checkout addon. `--editor-only` is a bounded fresh editor follow-up. S02 uses public inherited native script icons and directly inspects Text/Rect/Button/Toggle on both approved engines; prior S01 icon failures remain historical. Independent disposable widget fixtures isolate native undo history to avoid rapid same-named MERGE_ENDS actions across objects. [Contract](STYLING.md). This opt-in check does not enlarge routine CI or the release gate.

## L06 / L11 unit lengths and minimum dimensions

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-lengths.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /new/absolute/evidence` runs the focused direct-Yarn native runtime/compiler/render/input/editor/Play/restart proof, including L11 min_width/min_height floor, removal, native/whole-description rejection, overflow and nested-root cases under Xvfb/Openbox/software graphics. `--editor-only` limits an editor-only follow-up to fresh build/editor/restart. Settings/PATH are isolated and installed bytes/UIDs audited unchanged. [Contract](LENGTHS.md). The L11 editor fixture also proves minimum Inspector/undo/completion, invalid unsaved source blocks Play with generated rollback and repaired current/main games. Its one deliberately rejected Play is bracketed and exact; unexpected diagnostics still fail. Historical L02/L05 runners are retired; their evidence remains archival.

## L04 native Controls

Run `tools/check-native-controls.ts --editor` through `corepack yarn@1.22.22 node --experimental-strip-types`, outside the historical Bun tooling package. Supply only official Linux4.0.4 and pinned4.7.0 with repeated `--engine LABEL=/absolute/godot` and a new absolute `--output`. Use Xvfb/Openbox/software OpenGL as in the [exact command/evidence](evidence/L04_NATIVE_CONTROLS.md). A clean tracked checkout is required for the direct-Yarn package; compiler-tool PATH and editor settings are isolated. No shared-checkout addon preference is changed.

The focused runner covers native minimum/allocation, GUI input, borrowed ownership/lifecycle, native Exit quit, editor UndoRedo/save/main/current Play/rollback/restart and runnable examples. Expanded editor processes are bounded at120 seconds; other stages60. This is local/opt-in proof, separate from routine CI's unchanged60-second total budget and release certification. Inspect native captures; headless assertions are not visual proof. No physical-key or additional engine/platform gate is introduced.

> **Historical F04 verification:** [F04 parity and cutover evidence](F04_CUTOVER.md) records the transition to the single description reconciler. The current Gogo language and editor contracts describe the later shipped behavior.


Only official **4.0.4** and pinned **4.7.0**, on Linux in CI. No other-version/platform sweep, Python, physical keypress gate or standalone-application export requirement. Run focused checks while developing, then one relevant two-engine acceptance. Historical nine-engine/macOS/C01/B1–C3 reports remain truthful archives, not rerun instructions or perpetual blockers.

Normal addon authoring needs only Godot. Contributor runners are TypeScript; new orchestration uses Yarn/Node. Existing Bun manifest/typechecking remains optional developer tooling (no compiler implementation or end-user dependency).

~~~sh
bun install --frozen-lockfile
bun run check
~~~

[Routine PR and main CI](CI_PERFORMANCE.md) stays within 60 seconds, using static and policy checks and, for code changes, one tiny native smoke. Use the explicit development commands below as needed for the change at hand. They remain independent of the [publish-only release workflow](PACKAGING.md#github-release--npm-publishing-owner-policy-2026-11-25).

~~~sh
# From a contributor environment; output directory must be new and absolute.
xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-native-addon.ts \
  --engine 4.0.4=/absolute/verified/linux/godot \
  --engine 4.7=/absolute/verified/linux/godot --output /tmp/new-addon-acceptance
~~~

The optional native consumer checks use LIBGL_ALWAYS_SOFTWARE=1, Xvfb and an isolated XDG_RUNTIME_DIR with Godot's GL Compatibility renderer. Vulkan setup/probing is not required for those package scenes. Deeper renderer checks remain opt-in. tests/compatibility/linux-engines.json pins official archive/executable hashes and versions; the downloader additionally authenticates 4.0.4 against its official SHA-512 manifest. Engine copies and editor settings are isolated and native child PATH has no external tools.

Full optional native acceptance covers:

- Native compiler lexical composition, deterministic code/maps, ordinary lambda factories, code-only models, Node-only/type/child/signal negative diagnostics and actual-path publication/dependency/cache/rollback/fresh failure.
- Shared mathematical layout plus native 2D/3D bounds, identity, reparent/free, subscriptions, branch invalidation, batching, native owner packing and real-editor reopen.
- Gogo-authored 2D/3D runtime/signals/type failures and normal editor source-map/save/unsaved main/current Play failure/repair.
- Native Counter geometry/input/resize/cache/identity, native highlighter and real editor Play; real graphics captures for UI and dimensional demos, visually inspected separately from headless assertions.
- Canonical UID pairing/uniqueness and clean import stability, including measured first-import asset defaults on 4.0.4. Research/evidence-only roots are Godot-ignored; there is no known-Logger-error exception in current product import.
- Cache-free fresh addon installation and native scene execution without contributor tooling; remove generated outputs and .godot, rebuild via bundled native API and execute current source; create/load a native resource pack in a separate bare process. Native addon code is the tested artifact, not a standalone application executable.

## Optional certification evidence

The runner hashes execution logs/results/provenance and assembles addon-evidence.json. tools/assert-release.ts supports a bounded opt-in `fast-release` profile (seven direct-package stages) and a separate full 73-stage opt-in profile. Each requires every selected stage PASS, clean matching source, exact approved engine identity, hashed execution reports/logs and summary/report agreement. Missing, dirty, mismatched, forged or unexpected-failure evidence fails closed. There are no automatic legacy development exceptions; development-policy.ts uses the same requirement policy. Policy tests exercise these negative paths. Each artifact assesses one approved engine; a two-engine certification comparison uses both matching candidate-source reports:

~~~sh
corepack yarn@1.22.22 node --experimental-strip-types tools/assert-release.ts \
  /evidence/4.0.4/addon-evidence.json /evidence/4.7/addon-evidence.json
~~~

Standalone executable export, the deleted surface/JSON scenes, RefCounted helpers/callbacks and obsolete raw-string fixtures are no longer product requirements (#83). Their archived FAIL/BLOCKED/UNTESTED outcomes remain unchanged. Any genuine current native-product failure remains a blocker until fixed or explicitly scoped by owner decision; do not suppress native errors or label them PASS. Green checks do not authorize automatic publishing/merging or certify untested minor/platform support. The GitHub prerelease workflow owns npm OIDC publishing; these development commands do not publish.

Current C4 issue/PR records exact source/engine provenance, commands, actual outcomes and captures. [C3 archival evidence](../tests/compatibility/c3/README.md) records the prior native slice under transitional paths; it is not fresh C4 evidence.

## Native addon pack format / Godot 4.0 exporter bridge

The sample project explicitly sets `editor/export/convert_text_resources_to_binary=false`. The pack retains native textual scenes/resources (and generated GDScript), then tests them from a separate bare process. In official Godot 4.0.4, `_export_customize` instantiates scene roots for binary conversion without freeing them; verbose output identifies leaked Counter/2D/3D roots, GDScript/SceneState resources and a canvas RID. The [official 4.0.4 source](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/export/editor_export_platform.cpp#L742) shows that path; the early-return supported text-resource path avoids it. This is a small project export-setting bridge, not an engine patch or error exemption. Consumers exporting with 4.0.4 should retain this setting for Estragon scenes until their own export/cleanup evidence supports another format. Both approved engines verify actual editor pack export and runtime with this explicit format. Binary-conversion export is not claimed fixed or certified; its original #65 failure remains archival evidence.

## T09-A observable-property acceptance

`tools/check-bindable.ts` runs normal Godot-only builds/import, typed code-only base/derived models, ordinary/internal/external/compound/reentrant writes, initialization/equality/reference behavior, actual callbacks/disconnect/free, lexical annotation/declaration negatives and mapped semantic failures. A real isolated editor exercises saved/unsaved main/current Play, current model execution, invalid annotations/types, unsavable source, output/map/UID/timestamp/cache rollback and repair. It is a required group in the strict native-addon evidence gate. Normal Counter/native runtime/GGX/graphics/metadata/fresh/cold/pack checks remain required.

Focused Linux development: workflow mode `bindable`, one approved selected engine, or `corepack yarn@1.22.22 node --experimental-strip-types tools/check-bindable.ts --engine 4.7=/absolute/official/linux/godot --output /tmp/new-bindable-check`. Final normal acceptance runs both approved Linux engines only. The data demo needs no graphics to prove observability; existing native visual demos retain real captures. Exact outcomes/provenance and manual-graphics limitations live on #43 and its sole PR. See [contract/demo](BINDABLE_PROPERTIES.md).

## T09-B reactive property/layout acceptance

`tools/check-reactive.ts` runs native build/import, retained UI/runtime/geometry/cache/batching/lifetime/PackedScene and source-map tests, real saved/unsaved main/current editor failure/rollback/repair, and graphics-backed initial/changed/resized captures. It is required by the strict addon gate. Focused workflow mode `reactive` selects one approved Linux engine. Final acceptance uses official 4.0.4 and pinned 4.7.0 only; exact source/engine hashes, commands, logs and actual outcomes live on #86/its sole PR. Manual interactive smoke status is reported separately from automated editor/rendering proof. See [bounded contract](REACTIVE_GGX.md).

## F01 native function composition proof

`tools/check-composition.ts` is the strict addon group for native getter scopes, typed source descriptions, coalesced observing-component reruns, retained IDs/desired snapshots/handlers, lifetime/foreign children, real editor saved/unsaved main/current rejection/rollback/repair and rendered Counter evidence. Workflow mode `composition` is focused development; full acceptance uses only official Linux 4.0.4 and pinned 4.7.0. Fresh/cold native addon/pack tests include the F01 Counter. Exact commands/provenance/results and manual-smoke status live in #92/its sole PR. See [bounded contract](F01_COMPOSITION.md); F02–F04 cutover remains unimplemented.

## F02 conditional/nested composition

`tools/check-conditional.ts` / workflow mode `conditional` tests single Element/null conditional child results, nested scopes/parent-first cancellation, stable slot IDs, real native writes/layout/lifetime/foreign boundaries, compiler/type/map negatives, real saved/unsaved main/current editor rollback/recovery, and rendered initial/changed/resized captures. It is part of the strict addon and cold/pack acceptance on official Linux 4.0.4 and pinned 4.7.0 only. Exact outcomes/provenance and manual smoke status live on #94/its sole PR; see [contract](F02_CONDITIONALS.md). No F03 keys/lists or F04 cutover claim.

## F03 native mapped/keyed lists

`tools/check-lists.ts` / focused workflow mode `lists` covers loop/map/native Array child sequences, key diagnostics, actual native IDs/state/operation counts, nested model observers, atomic rejection/repair, real editor main/current Play and four rendered inventory captures. It is required by the strict addon and cold/pack gates. Only official Linux 4.0.4 and pinned 4.7.0; exact evidence and manual-smoke status in #96/its sole PR. See [contract](F03_LISTS.md). F04–F06 remain future work.

## F04 cutover acceptance

Focused workflow mode `cutover` runs existing compiler/GGX/native-UI/model groups on one approved Linux engine. Final strict evidence still requires every prior stage, including bindables, nested conditionals/keyed lists, saved/unsaved editor failure/repair, fresh/source-only cold build and bare exported pack execution. Source audit rejects removed compiler/runtime/binder paths and generated readers/attachments. See [removal/parity report](F04_CUTOVER.md) and live #98/its sole PR for exact commands, hashes, captures, outcomes and manual-smoke status. F05/F06 are not included.

## F05-A class-wide annotation

The existing strict bindable group now proves class-scope grammar, idempotent explicit/class markers, generated signals/equality/initialization/reentrancy/lifetime, native exports/maps, scope exclusions, mixed inheritance and class annotation editor rollback/repair. Existing conditional/keyed proofs use class-wide host/model/row declarations and retain IDs/state/subscription boundaries, including an unread class-wide host field. No observer runtime or extra strict group is added. Final acceptance remains only official Linux 4.0.4 + pinned 4.7.0 with existing fresh/cold/source-only/pack/graphics regressions. Exact results and manual-smoke status live in #90/its sole PR; F05-B is excluded.

## F05-B controlled boolean acceptance

`tools/check-twoway.ts` / workflow mode `twoway` adds build/import/runtime/editor/visual evidence to the existing strict gate. Native pointer, one model transition, quiet projection, reentrancy, replacement/stale callbacks, nested/keyed retained controls, lifecycle/foreign owner/pack reload, deterministic maps and compiler rejects are scoped in [the contract](TWO_WAY_BINDINGS.md). Real saved/unsaved main/current Play and unsavable/invalid rollback/repair remain mandatory. Native distribution cold source-only/editor/pack runtime includes the new Gogo demo. Only official Linux 4.0.4 + pinned 4.7.0; exact results and manual smoke status in #101/its sole PR. F06 is excluded.

## F06 native profiling/invariants

`tools/check-profiling.ts` / focused workflow mode `profiling` adds build/import/runtime evidence to the strict addon gate without removing any prior group. Two warmups and seven samples use current Gogo HUD/conditional/inventory/2D/3D/toggle scenes; keyed sizes 8/64/128. Idle/selectivity/identity/minimal native moves/layout caches/lifetime are deterministic assertions, while timings and approximate process memory are descriptive. [Boundaries, exact workloads and evidence](F06_PROFILING.md). Strict final acceptance remains only official Linux 4.0.4 and pinned 4.7.0. Raw samples, source/engine/log hashes, failures/repairs and manual-smoke status live in #103/its sole PR. No physical keypress gate or broad UI completion claim.

## P01 package consumer

`tools/check-package.ts` runs pack/install/build/import/runtime/editor/visual. The default full local suite tests three placement layouts; `--direct-only` tests the direct Yarn layout for fast automatic release and registry verification. The curated local npm tarball is dry-run audited, reproducibly packed twice, unpack-hashed, installed with Yarn in a fresh consumer, used directly in node_modules without copy/symlink/ignore, with separate nonstandard relocation and standard-path consumers per [install contract](PACKAGING.md), then exercised by native compiler/real saved+unsaved main/current editor Play, invalid/unsavable rollback+repair, actual pointer input and rendered Counter initial/changed/resize captures. No repository generated scripts or Assets enter that consumer; test harness files are not package contents. Official Linux 4.0.4/pinned4.7 only. npm pack is a local publishing-tool operation, never publication; manual release workflow is preview by default and requires separate owner setup/authorization. All 11 live scene paths are included in distribution cold/pack acceptance; no prior stage removed.

## E08 scene-child borrowing

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-scene-projection.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /tmp/new-e08-proof` runs focused direct-Yarn build/native rendered runtime, exact expected ownership negatives, real scene authoring/exported edits/UndoRedo, saved/unsaved main/current Play, maps/UID/cache rollback/repair and editor restart. Installed package bytes/UIDs are audited unchanged. Geometry, native saved scenes, logs/provenance and captures are retained. This opt-in local runner does not alter routine CI or release certification. [Borrowing contract](SCENE_CHILDREN.md); live #136/sole PR record exact evidence and whether manual interactive smoke ran.

For EDIT-02 retirement, use the same command with `--editor-only`. It verifies stock input and Create Node across plugin lifecycle, native scene save/reopen and rendered runtime layout, and the existing editor borrowing and Play paths. This profile runs the editor and saved-scene checks independently of the broader E08 runtime matrix.

## E11 native gutter isolation

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-editor-gutters.ts --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /tmp/new-e11-probe` creates isolated stock-editor projects containing no Estragon addon, exercises a hidden native Script tab edit/idle validation, then normal public tab activation and the same validation. Only the exact known negative-index diagnostic in the expected-failure bracket is permitted; every other error, missing marker, leak or post-activation failure rejects. The output distinguishes reproduced upstream failure from a passing mitigation, with no change to existing addon acceptance gates or routine CI. Use existing `check-editor-ux.ts --chains` / `--generated` for direct-Yarn authoring/Play/recovery regressions. [Exact evidence and retained failed exploratory fixture](evidence/E11_GUTTER_INDEX.md); separate leak investigation [#148](https://github.com/papercraftgames/Estragon/issues/148) remains issue-only.

## S03 attribute spreading

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-spreads.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /absolute/new-output` runs focused native syntax/maps, complete-description rejection/repair, retained defaults/signals/layout/paint/input/counters, then actual isolated current/main Play and restart/rendered proof. Packages install directly into node_modules; addon bytes and canonical UIDs must remain identical. Use one approved engine while developing and the bounded two-engine acceptance once before review. No routine workflow change or full73 requirement. Report native semantic versus runtime validation separately, actual commands/provenance, manual interactive smoke status and any genuine failed attempts.

## L08 alignment/distribution

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-alignment.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /absolute/new-output` runs pure transposed slot math, source/rollback/repair, exact runtime/native rejections, retained native geometry/input/counters and isolated Inspector/undo/current+main Play/restart captures. Packages remain immutable at the actual node_modules path; clean native import precedes plugin activation. Focused development then one proportionate two-engine acceptance, relevant existing regressions/static/UID/maps; no routine workflow expansion or exhaustive73. Record exact evidence/provenance, failed attempts, inspected captures and manual interactive smoke status in #161/sole PR.


### L09-10 responsive Wrap/Grid

`tests/responsive` and `tools/check-responsive.ts` exercise pure Wrap/Grid slots,
compiler/placement/completion, complete-description rollback, native lifecycle,
rendered resize/input/pack-reload and optional isolated real editor Inspector/Play/
restart. Use the approved engines and genuine direct-Yarn node_modules consumer;
`--editor` adds editor proof, `--editor-only` resumes only that changed scope.
[Exact commands, source qualification and retained failures](evidence/L0910_RESPONSIVE_GRID.md).
This is a focused local acceptance tool, not an added routine CI job or full73 gate.

## UX01/U02 combined native acceptance

From a clean committed branch, run under Linux Xvfb/software graphics with the
same two approved binaries (absolute output directory must be new):

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 corepack yarn@1.22.22 node --experimental-strip-types tools/check-ux01.ts --engine 4.0.4=/absolute/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/Godot_v4.7-stable_linux.x86_64 --editor --output /absolute/new-ux01-evidence
```

U02 extends this same harness with inherited direct-child VBox/HBox/Grid/Entry,
flag toggles, scaled native bar/capture input, logical child lookup and removal
of obsolete public wrapper identifiers. The collector packs identical immutable addon bytes, installs by actual direct
Yarn node_modules, runs focused syntax/layout/native/rendered input and gallery
checks, and optionally real isolated editor Inspector/undo/both Play paths/source
repair/restart. It audits installed package hashes/UIDs after editor shutdown.
`--editor-only` isolates editor development diagnostics. It does not run release
certification or alter routine CI. [Public contracts and boundaries](UX01.md).
Optional `--candidate-tag VALIDATED_PRERELEASE_TAG` applies the deterministic read-only
preview overlay to staged package metadata; it creates no tag or release and
does not authorize publication. Omit it for a development package.

S04 surfaces: `tools/check-surfaces.ts --editor` uses the same approved engine
selection/output conventions as UX01. It installs an immutable actual Yarn package,
compares square default pixels to the per-engine merged baseline, checks native
radius/texture/Gradient/input/resource/idle/pack behavior and strict negative
rollback, then real Inspector/undo/current+main Play/repair/cold restart. Use
`--candidate-tag "$S04_CANDIDATE_TAG"` only as a read-only preview overlay. Heavy
native graphics/editor acceptance stays local; routine CI policy is unchanged.

D07 import-selected Button acceptance is opt-in: `tools/check-button-imports.ts`
accepts the approved `--engine` selections and a new absolute `--output`, plus
`--editor` or focused `--editor-only`. It uses a clean committed source and a
local Yarn development package, not release certification. See [exact D07
phases, failures, native graphics and regression commands](evidence/D07_BUTTON_IMPORTS.md).

### EL02 layout declarations

Opt-in focused native acceptance (clean committed source, new absolute output):

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-layouts.ts --editor --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-el02-evidence
```

This uses one reproducible Yarn development package, direct node_modules
installation, scoped frontend/runtime/graphics, native Inspector undo/save/reload,
actual current/main Play rejection/repair and cold editor restart. `--editor-only`
is a scoped gallery/editor follow-up after an unchanged-runtime frontend/runtime
proof; retain both source qualifications. It is not release certification or a
routine CI expansion. [Contract](LAYOUT_DECLARATIONS.md), [recorded evidence](evidence/EL02_LAYOUT_DECLARATIONS.md).

## CORE-01 focused acceptance

Use a new absolute output directory and the two approved Linux binaries with isolated settings/Xvfb software graphics:

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-core-reactivity.ts --engine 4.0.4=/absolute/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-core01-evidence --editor
```

The collector requires clean committed source and directly installs identical reproducible development tarballs via Yarn. It checks compiler semantics/maps, independent render-call caches, signals/failure/lifetimes, 128/256-row counters, idle-zero work, real rendered input and isolated current/main editor rollback/repair/restart. This is focused acceptance, not release certification. [Contract and limitations](CORE01_REACTIVITY.md).

## EDIT-01 focused acceptance

With a clean committed checkout and the approved official Linux engines, run:

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-formatting.ts --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-edit01-evidence
```

This opt-in collector installs one development Yarn tarball directly, runs native formatter and CodeEdit tests, then the real Tools menu/Ctrl+I/Meta+I and save/current+main Play fixture, including rejection rollback, repair, restart, stable source maps/UIDs and immutable installed bytes. It retains raw logs, source/engine/tar provenance and native game captures. Settings and plugin activation are isolated from the source checkout. It does not expand routine CI, request physical keypresses, or certify other engines/platforms. See [behavior and limitations](GOGO_FORMATTING.md).

## UI-01 focused acceptance

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-focus.ts --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-ui01-evidence
```

Clean committed source, one directly installed immutable Yarn tarball, native mixed focus/keyboard/pointer/clip/pack/teardown runtime, retained Gogo game and actual isolated editor current/main rollback/repair/Play/restart. Real `Input.parse_input_event` covers the platform GUI/unhandled phases on both engines; direct `Viewport.push_input` omits unhandled delivery on4.0 and is insufficient for this acceptance. Logs retain backend/IME capability without claiming real OS composition; rendered captures and manual-smoke status remain explicit. See [contract/prototype limits](FOCUS_KEYBOARD.md). This opt-in collector does not expand routine CI or require physical keypresses.

## UI-02 Checkbox and implicit Bool acceptance

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-checkbox.ts --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-ui02-evidence
```

Clean committed source; one reproducible development tarball installed directly with Yarn on both engines. Native frontend/maps, Checkbox pointer/key/focus/programmatic notifications/one-way and two-way paths, retained Box/Grid/Wrap identity, reentrancy, replacement/null, five exact deliberate preflight rejection/repair cases, pack/lifetime/idle-zero and actual isolated editor current/main invalid-source rollback/repair/Play/restart. Native captures are inspected separately. Existing live Toggle consumers and generated example maps use the implicit contract; archived F05-B explicit-syntax evidence stays archival. No extra engines, physical-key, OS IME or full release gate is introduced. See [Bool binding contract](TWO_WAY_BINDINGS.md), [Checkbox API](CHECKBOX.md) and [exact native evidence](evidence/UI02_CHECKBOX.md).

## UI-03 editable Input and String binding acceptance

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-input.ts --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-ui03-evidence
```

Clean committed source; one immutable development package installed directly with Yarn on both approved engines. Native frontend/maps and original expressions, real Unicode editing/deletion/navigation/clipboard/mouse selection/Enter/Escape, shared focus and disabled/read-only handling, parent/keyed caret retention, nested border-box hit/clip geometry, String ownership/replacement/null/one-way paths/reentrancy, pack/reload/private endpoint lifetime and idle-zero. Actual isolated editor current/main invalid-source rollback/repair/Play/restart, installed bytes/maps/UIDs audited unchanged. Inspect captures separately; real OS IME composition and manual interactive smoke are reported explicitly. [Input API](INPUT.md), [shared binding](TWO_WAY_BINDINGS.md). No routine-CI expansion or additional engines/platforms.

[UI-03 exact source-qualified results, captures and limitations](evidence/UI03_INPUT.md).

## L12 / UI-04 combined percentage and neutral Input acceptance

Run the existing Input collector with `--proportions` through documented Yarn/Node/Xvfb/software graphics and exactly official Linux4.0.4/pinned4.7.0, using a new absolute output directory. It adds pure numerical parent-budget/track/Wrap/domain tests, actual native retained-target/transparent/borrowed/scroll/grow/reentrant/idle tests, and the L12 game inside each editor current/main/restart Play. Input50, palette12 and existing compiler/rejection/map/UID/byte-integrity checks stay active. [Contract](PARENT_PERCENTAGES.md); no external GogoDemo, extra engines or routine-CI expansion.

[L12/UI-04 exact commands, qualified results and retained failures](evidence/L12_PARENT_PERCENTAGES.md). `tools/check-ux01.ts --scroll-only` selects native clipping/scroll/nested/inherited regressions without changing its default full suite.

## LAYOUT-01 allocated constraint measurement

`corepack yarn@1.22.22 node --experimental-strip-types tools/check-responsive.ts --constraints --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /new/absolute/evidence` extends the responsive runner with the native allocated-constraint matrix and repo-owned nested Gogo gallery. It tests one immutable direct-Yarn package on both approved engines, existing L12/U03/U04/CORE-02 controls, real rendered input/focus/caret/scroll/pack/reopen, isolated current/main Play rejection/repair/restart, and unchanged installed bytes/maps/UIDs. Use Xvfb/software graphics and isolated settings as above. Live editor source_roots are the five-source subject gallery after wider regression consumers build/test. No Text word-wrap, external-demo changes, physical-key requirement, additional engine/platform or routine-CI expansion. [Exact source-qualified results and limitations](evidence/LAYOUT01_CONSTRAINTS.md).

## UI-04 RadioGroup acceptance

Run the opt-in proof under Linux Xvfb/software OpenGL, using only the approved binaries and a new absolute output directory:

```sh
LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 COREPACK_ENABLE_PROJECT_SPEC=0 \
xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-radio.ts --editor \
  --engine 4.0.4=/absolute/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/absolute/Godot_v4.7-stable_linux.x86_64 \
  --output /absolute/new-ui04-evidence
```

The focused runner installs one immutable direct Yarn payload and checks native Radio/compiler/game/negative cases plus existing Input/Checkbox/focus/layout/scrollbar regressions. Isolated editor current/main Play rejects invalid unsaved properties and duplicate IDs, preserves code/map/UID/timestamp/cache, repairs, runs the actual graphical probe and restarts. No user editor preferences change. It verifies installed bytes and source maps/UIDs after editor use. `tests/radio/baseline.gd` is an intentionally failing pre-UI04 reproduction (native pointer clicks leave two independent Toggles selected); it is not an acceptance success fixture. [Public API](RADIO.md).

After the full mode has passed, `--radio-only --editor` supplies focused revalidation for a RadioGroup-only follow-up. It still installs/verifies the immutable package and runs the complete Radio frontend, graphics, negative/lifetime, current/main editor/repair/Play, restart, maps and UID gates on each selected engine. Its summary explicitly records `scope: "radio-only"`; it does not claim to rerun the Input/Checkbox/focus/layout/scrollbar regression stages. Preserve the earlier full-mode source/package evidence and compare affected production bytes when reporting both runs.

## UI-05 value-control acceptance

Under Linux Xvfb/software OpenGL, run `corepack yarn@1.22.22 node --experimental-strip-types tools/check-values.ts --editor --engine 4.0.4=/absolute/Godot_v4.0.4-stable_linux.x86_64 --engine 4.7=/absolute/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-ui05-evidence`. The immutable direct-Yarn collector checks native selection/numeric/frontend/negative cases, Input/Radio/Checkbox/focus/layout/scroll/keyed-data regressions, actual editor current/main invalid/repair/Play and restart, exact maps/UIDs/installed bytes and rendered captures. No user preferences are changed. Manual OS/IME/assistive technology proof remains separate.

After a full run passes, `--controls-only --editor` revalidates every UI-05 frontend/game/wheel/geometry/rejection/editor/Play/restart/package/map/UID gate for a scoped control refinement. It explicitly records `scope: "controls-only"` and does not claim the earlier Input/Radio/Checkbox/focus/layout/scroll/data regressions reran. Keep each run's exact source/package qualification in the evidence report. `tests/value/baseline.gd` records the pre-UI05 native first-item auto-selection and unsupported numeric Binding behavior.

`--geometry-only` is a proportional native fixture recheck after a test-only constraint change. It installs/verifies the same immutable addon package, runs the eight native geometry assertions on the selected engines, and records `scope: "geometry-only"`. It deliberately rejects `--editor` and makes no compiler/game/editor acceptance claim. The undersized fixture uses positive24×14 content (40×30 host), so it exercises native minimum overflow instead of only zero-area hiding.

## LAYOUT-02A independent geometry

Use `corepack yarn@1.22.22 node --experimental-strip-types tools/check-geometry.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /absolute/new-output` under Linux Xvfb/software graphics. Freeze clean committed source before the paired run. One immutable direct-Yarn payload covers independent axes/neutral Stack/Wrap/Grid, sole app Length parsing and scalar references, real native affine/mixed/scroll geometry and event recovery, retained input/focus and exact storage, actual-path transactions and isolated current/main invalid/repaired Play/restart. Include focused L12/LAYOUT-01/U04/UI controls, source maps, stable UID and installed-byte audits. Report actual captures and manual interactive smoke separately. #204 evidence is archival; its removed Bool collector is replaced. No routine workflow or publish-only release changes.

## LAYOUT-02B independent edges

Run `corepack yarn@1.22.22 node --experimental-strip-types tools/check-edges.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /absolute/new-output` under Linux Xvfb/software graphics on clean committed source. One immutable direct-Yarn payload covers transposed local/app edge formulas, intrinsic/minimum changes, paired allocation/dependent layout, final-state conflicts/repair, native affine boundaries/scroll/borrowed projection, exact native storage, Inspector undo, actual current/main invalid→repair Play/restart and captures. It also regresses #233 geometry, L12/LAYOUT01/U04/focus and UI controls. Record exact hashes/counts, failed attempts and untested manual/platform scope. No routine workflow or publish-only release changes.

CORE-03 focused installed-addon proof uses `tools/check-core-reactivity.ts --ids-only --editor` with the two approved Linux engines and a new absolute output directory. It runs component-ID/compiler/source-editor cases, retained native ID/signal lifetimes, actual CodeEdit completion/lookup/import/pairing/undo, current/main Play rejection/repair, the native named-input/keyed gallery and fresh restart. Omit `--ids-only` for the existing full CORE-01 memoization/profiling regression. Both use immutable direct Yarn packages and preserve canonical maps/UIDs; neither expands routine CI or the publish-only release workflow.

## TEXT-01 native text acceptance

Use `corepack yarn@1.22.22 node --experimental-strip-types tools/check-text.ts --editor --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --output /new/absolute/text-evidence` under Linux Xvfb/software graphics with clean committed source. One immutable direct-Yarn package covers compiler/maps, native Label comparisons, fonts/locale/bidi/wrap/allocated layout, rendered mixed form focus/keyboard/scale/pack, actual current/main unsaved rejection/repair/Play and restart. Exact installed bytes and UIDs remain audited. Manual smoke, assistive technology, OS IME and physical monitor DPI are reported separately. [Text contract](TEXT.md). No routine CI or release workflow expansion.

## EDIT-PERF interaction acceptance

`tools/check-editor-performance.ts` uses one immutable direct-Yarn addon package in real isolated approved Linux4.0.4/pinned4.7 editor sessions. It records actual callback/input samples and cold/warm phases for Counter,251-line GGX and ordinary GDScript, asserts no repeated unchanged declaration/build work and checks unsaved dependencies, superseded diagnostics, hidden buffers and close/disable/reopen lifetimes. Use the command/environment in [editor performance](EDITOR_PERFORMANCE.md); `--baseline` records pre-fix measurements and `--disabled` is an explicit native-control experiment with honestly retained engine failure limits. Relevant existing formatting/CORE03 editor/Play regressions remain separate. No routine CI or release gate expansion.

## EDIT-PERF-02 actual refocus acceptance

Add `--focus` to the existing editor-performance collector in isolated approved Linux Xvfb sessions, with xdotool, xwininfo/xmessage and Openbox available to contributor tooling. The controller switches actual X11 applications, verifies window ancestry/native focus signals, and writes external bytes through TypeScript. Reference/disabled controls, same-timestamp imports, GGX expression resources, UID remaps, cached completion freshness, unsaved diagnostics, inventory/artifact integrity, coalescing and explicit validation are recorded separately. Run the existing #245 interaction and actual current/main Play/formatting regressions on both engines; do not expand routine workflows or release gates. [Exact source-qualified evidence and failed controls](evidence/EDIT_PERF02_REFOCUS.md).

## EDIT-PERF-03 native format/refocus acceptance

`tools/check-editor-performance.ts --format` extends the same immutable direct-Yarn native editor collector: actual menu/Ctrl/Meta+I, no-op/small/many/invalid source, processed frames, one logical revision/patch-per-row counts, undo/redo, saved/unsaved actual focus and exact generated/map checks. `--format-saved-only` is a proportional development probe; preserved reference-package source and driver identities must remain separate. Run approved Linux4.0.4/pinned4.7 plus existing formatting semantic/multi-caret/current-main Play and #245/#249 regressions. The refocus fixture also checks immediate native formatting while feedback is pending. [Exact evidence, failures, costs and macOS limitation](evidence/EDIT_PERF03_FORMATTING.md). No routine CI/release/platform/physical-owner gate expansion.

## GOGO-01 exact highlighting and native drawing

`tools/check-formatting.ts --highlight` extends the existing immutable direct-Yarn formatter/current-main Play/rollback/repair/restart collector with the Home-shaped exact color-run, ownership, native preview, theme and actual rendered glyph proof. `--highlight --highlight-only` is a proportional development probe, ending with an explicit fixture save/validation rather than repeating Play/restart. Only approved Linux4.0.4/pinned4.7 and fresh absolute output directories. Tests check native drawing order, embedded native GDScript versus the supported fallback, incremental suffix caching, undo/format/refusal/repair and repeated warm callbacks. [Source-qualified commands/results, failure history and macOS limits](evidence/GOGO01_HIGHLIGHTING.md). These profiles are opt-in and do not expand routine CI/release gates or #44's accepted hidden-tab exception.

### Shared live semantic diagnostics

Under Linux with Xvfb, run
`corepack yarn@1.22.22 node --experimental-strip-types tools/check-live-diagnostics.ts --engine 4.0.4=/absolute/official/linux/godot --engine 4.7=/absolute/pinned/linux/godot --editor --output /absolute/new-evidence`
with `LIBGL_ALWAYS_SOFTWARE=1`. The focused fixture covers the unsaved Counter
cases, build diagnostic parity, exact snapshot and dependency revisions, and
execution sentinels. The optional editor probe measures edits and frame gaps
in stock CodeEdit and checks gutter repair, tab switching, dirty dependencies,
and generated file/map/Script identity. Run Openbox on the Xvfb display for
the stock editor probe. It uses isolated settings and the two
pinned Linux binaries. [SDK contract](SEMANTIC_DIAGNOSTICS.md)
