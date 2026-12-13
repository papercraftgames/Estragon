# Architecture decisions and open questions

> **Latest owner-approved target (2026-11-19):** [ADR-0031](#adr-0031--ggx-implied-reactive-render-functions-automatic-memoizationbinding-and-observable-typed-data). Its future semantics supersede conflicting design suggestions in older ADRs, but **do not describe currently shipped code**. Implementation belongs to existing issues [#195](https://github.com/papercraftgames/Estragon/issues/195), [#200](https://github.com/papercraftgames/Estragon/issues/200) and the form-control issues.

> **Implementation status note (2026-11-18):** Accepted ADR-0015/0016 product architecture is **implemented** through native C4, F01–F06, L07–L10, and merged EL02 [PR #193](https://github.com/papercraftgames/Estragon/pull/193). Individual earlier ADR paragraphs saying a milestone is “queued” preserve historical decision dates, not current implementation state. Read [post-EL02 baseline](PROJECT_BASELINE_2026-11-18.md) and live [#195–#209 issues](https://github.com/papercraftgames/Estragon/issues/195) for gaps and current order. No old-alpha compatibility obligations; accepted design decisions remain authoritative unless replaced explicitly.


This file is a lightweight decision log. Decisions marked **provisional** are not settled by the code scaffold.

## ADR-0001 — Own the UI stack

**2026-11-02 supersession note:** The self-rendering mandate and prohibition on per-component Nodes are superseded by ADR-0015. The paragraph below records the original decision.

**Status: accepted. 2026-10-25.**

Estragon is **not** a declarative generator for Godot `Control` nodes. Estragon manages its own components, layout, styling, input handling, observable state and graphics rendering. Godot provides hosting, platform/window/input facilities and graphics APIs. A small host node is acceptable. Per-component node adapters, if they are ever introduced, must be **optional**.

## ADR-0002 — Naming

**Status: accepted. 2026-10-25.**

Estragon names the framework. Gogo names the language and its compiler; markup files end in `.gogo`. Inspiration comes from Adobe Flex's MXML and bindability, but the actual markup is a new language, not MXML compatibility mode.

## ADR-0003 — Graphics API and backends

**2026-11-02 supersession note:** The requirement to choose a framework-wide competing renderer is superseded by ADR-0015. RenderingServer implementation and historical research remain factual.

**Status: provisional. 2026-10-25.**

The initial proof uses `RenderingServer` canvas primitives to render pixels without `Control` nodes. This is not a selection of the final engine backend. Investigate `RenderingDevice`, custom shaders, batching and native/GDExtension implementation when we have representative UI workloads. Keep IR, component tree, layout and binding independent of the graphics interface.

## ADR-0004 — Bindable syntax strategy (historical proposal)

**Status: superseded by ADR-0013 on 2026-10-29.** Original R01 research premise retained below as history.

The desired experience is `@Bindable` in ordinary user-authored `.gd`, transformed into typed getters/setters and notifications. **Stock GDScript does not accept arbitrary addon-defined annotations**, and a simple `EditorPlugin` cannot register them. Explore real pre-parse source transformation/editor integration before considering a separate source extension (`.bgd`) or engine/parser modification. None of these mechanisms is confirmed; do not silently replace the requested `.gd` experience with `.bgd`.

**R01 evidence, 2026-10-29:** [Feasibility report](BINDABLE_FEASIBILITY.md) records native runtime, loader/cache/remap/import/language and real ScriptEditor experiments. Fixed generated setters work, but native authored-buffer validation rejects `@Bindable`. **The owner subsequently chose Gogo-only lowercase `@bindable` in ADR-0013; the old `.gd` requirement is no longer an open blocker.**

## ADR-0005 — Edit the original Gogo source

**Status: provisional. 2026-10-25.**

Favor Godot's editable text-file workflow plus editor plugin first; do not convert Gogo source to a `.tscn` tree. Later, add semantic editing, build integration and a preview backed by the actual Estragon renderer.

## ADR-0006 — Project license

**Status: accepted. 2026-10-25.**

Estragon is distributed under the [MIT License](../LICENSE).

## ADR-0007 — Gogo generates GDScript with TSX-like authoring

**2026-11-02 supersession note:** ADR-0015 broadens component expressions to general-purpose Node composition named GGX; native generation and namespace-free authoring remain accepted.

**Status: accepted direction. 2026-10-26.**

Gogo (`.gogo`) should support **XML-like component expressions directly mixed with GDScript**, borrowing TSX's compositional authoring model and Flex 4's runtime/component principles. Component tags are **unprefixed** (`<VBox>`, `<Button>`); mandatory XML namespace prefixes and `xmlns` declarations are rejected as the product direction. The transpiler generates valid GDScript for typed Estragon components, automatic event/signal wiring, and later bindings. The first prototype's JSON output and namespaced XML are **temporary scaffolding**, not the final language contract.

The *experience* is accepted; precise grammar, imports, binding semantics, parser architecture, editor integration and GDScript class organization remain implementation decisions. ADR-0013 settles the annotation spelling and authored `.gogo` boundary. See [design direction](DESIGN_DIRECTION.md).


## ADR-0008 — Framework-owned automatic component lifecycle

**2026-11-02 supersession note:** ADR-0015 supersedes the target RefCounted surface/dispose ownership model and no-Node rule. This remains the current runtime lifecycle contract until reviewed migration; native Node lifetime/persistence must be proved separately.

**Status: accepted user requirement, 2026-10-26; T03 implementation reviewed in its PR.**

Application developers must not call `dispose()` during normal Estragon usage.
A surface owns its root and renderer; unmounting/replacing a root or leaving the
scene tree automatically cleans components, subscriptions and rendering resources.
Container removal/replacement likewise unmounts and cleans; direct adoption into
a new parent transfers ownership without disposal. Live surface roots cannot
have another owner. Internal cleanup remains idempotent and terminal.

This explicitly supersedes T02's manual-dispose/remove-to-detach convention.
The user requested this correction for T03; it is not a compiler or binding change.
Keep root/child transfer checks separate from cleanup so moving a subtree does
not destroy it. Deterministic cleanup executes in live owners, not RefCounted
final-deletion callbacks (calling instance cleanup there failed in Godot 4.7).
Raw unmounted values remain reference-counted data; normal application UI is
mounted in a surface. No Node or graphics resource per component is introduced.

T03 uses deliberately narrow fixed/auto/fill sizing and stack gaps, documented
in ARCHITECTURE. These are the first tested rules, not automatic Flex/CSS semantics;
broader sizing/alignment remains an open future design.

## ADR-0009 — Minimal GDScript-first hybrid composition

**2026-11-02 supersession note:** ADR-0015 replaces the target Estragon-only factory/child and surface-mount assumptions. The implemented T05 semantics below remain compatibility evidence.

**Status: T05 implementation contract, reviewed with its implementation PR.**

T05 composes lexically retained GDScript with parsed component expressions and
balanced braced GDScript property/child expressions. No XML document wrapper,
script block or mandatory code-behind is introduced. T04 standalone markup
continues unchanged. The full future language is not fixed by this initial slice.

Lower markup AST nodes to typed static factories within the authored module.
Arguments are evaluated once in authored scope/source traversal order before
construction; nested native conditionals remain lazy. This preserves local/member
references without rewriting variable names or depending on Callable Variant
return inference. Helper names avoid module identifiers and indentation follows
authored GDScript. Application surfaces mount explicitly with set_root; existing
automatic lifecycle remains intact. No reactive expression reevaluation is implied.

Godot supplies GDScript syntax/type authority; the TypeScript frontend supplies
markup/type compatibility, expression boundaries and range maps. Dynamic types
and runtime constraints are not falsely advertised as statically proven.
Range-map sidecars and mapped Godot checks provide traceability without claiming
editor/debugger integration. Named inner-class markup, collection expansion,
bindings, widget/signal features and full semantic analysis remain outside T05.

## ADR-0010 — Minimal generated Button signal connections

**2026-11-02 supersession note:** ADR-0015 broadens target signal sources and requires named handlers/Callable references rather than inline anonymous GGX handler declarations. The implemented T07 callback/lifecycle contract below is preserved pending migration.

**Status: T07 implementation contract, reviewed with its implementation PR.**

Gogo resolves Text/Button to the existing independent runtime classes. In hybrid
modules only, `Button pressed={expression}` accepts a native GDScript Callable.
Ordered typed signal/property attributes retain construction-time evaluation
order. A typed Callable factory argument preserves authored scope; ordinary
synchronous signal connection code is generated exactly once per new component.
No string-handler dispatch, runtime markup interpretation or new event framework
is introduced. Godot owns GDScript syntax/types; generated validity/arity guards
require zero remaining arguments (including optional parameters in metadata).
Bound argument types and arbitrary closure effects remain native runtime concerns.

T06's automatic teardown disconnects outgoing connections. T07 also disconnects
incoming direct method connections on terminal components so live sources cannot
invoke retained disposed targets. Transfers preserve connections/identity. Counter
uses explicit root rebuilding with framework-owned cleanup; reactive bindings and
editor integration remain T09/T08. See GOGO_LANGUAGE for supported props, callback
limits, mapped diagnostics and the runnable no-handwritten-connection example.

## ADR-0011 — Native editor authoring and synchronous compile-before-Play

**Status: T08 foundation; its external compiler contract below is superseded by N03/ADR-0012. TextFile/highlighter contracts remain implemented.**

Use Godot 4.7's native TextFile/ScriptEditor and registered EditorSyntaxHighlighter
with `gogo` extension association. Pinned engine source and isolated real-editor
tests demonstrate automatic selection for new tabs; no replacement IDE or source
importer is needed. **E01 correction:** registration alone misses existing tabs,
and native cached Plain Text state can override extension selection on restore.
An event-driven deferred association pass repairs open/restored `.gogo` tabs;
non-Gogo highlighters and preferences are preserved. The resource-path adapter's
version-sensitive native-list fallback and test coverage are documented in EDITOR.
Disable detaches active Gogo highlighters and owned hooks; re-enable repairs tabs.

The project declares strict source roots in gogo.config.json. Output is adjacent
`generated/<name>.gd` plus hybrid maps, preserving existing scenes and UID files.
Exclude tests/dependencies/legacy explicitly; never rewrite authored Gogo. Reuse
the existing TypeScript pipeline, compiling every source before writing outputs.
Unchanged files are not rewritten. No automatic source deletion migration occurs.

Saved-resource/filesystem notifications coalesce a build. Both native Play modes
share EditorPlugin._build; save buffers and synchronously gate execution on the
bounded direct Bun subprocess and native Godot script validation. No shell is
used; configure an absolute Bun executable when GUI PATH discovery is insufficient.
Any frontend/process/semantic error aborts Play and appears with authored source
locations. Successful output paths update the resource filesystem; fresh game
processes execute current code. Running games are not hot-reloaded.

This intentionally accepts a brief editor pause for the boolean build gate.
Incremental/background compilation, completion/navigation, debugger integration
and live preview remain future work. Tests use a copied self-contained editor
with isolated project/settings, never the user's persistent editor configuration.
See EDITOR/TESTING for setup, API evidence, guarantees and manual procedures.

## ADR-0012 — Gogo compilation must run natively inside Godot

**2026-11-02 supersession note:** ADR-0015 supersedes only the prohibition on per-component Godot Nodes and the independent-runtime target. Bundled native compilation, parser separation, source maps and fail-closed validation remain mandatory.

**Status: accepted owner decision, 2026-10-28; N01–N03 native compiler/editor implemented.**

**Decision:** Users installing and working with Estragon in Godot require **only Godot and the addon**. The Gogo compiler must be bundled and authored in **GDScript**, supporting native lexical/semantic markup processing, GDScript generation, source maps and editor build/Play diagnostics **without Bun/Node/TypeScript installed, configured or spawned**. No new external compiler process, runtime markup/JSON interpreter, engine fork, GDExtension binary or per-component Godot Node/Control is an acceptable substitute without another explicit decision.

**Why:** T04–T07 prove Gogo with a Bun/TypeScript compiler. T08 PR #29 proves the Godot editor can automatically build on save and before F5/F6 through a bounded Bun subprocess; the user personally verified a font-size Gogo edit and Play on 2026-10-28. They explicitly reject Bun as a required developer tool. Therefore **T08/ADR-0011's Bun subprocess and executable configuration are transitional**, not the chosen final architecture.

**Execution:** N01 native GDScript lexer/parser/typed frontend → N02 native emitter/maps, T04–T07 parity and interactive Counter → N03 no-Bun native editor cutover with real F5/F6 failure/recovery tests in a fresh Godot-only project. These tasks move **ahead of T09/T10**. Preserve existing working T08 behavior until N03 passes; do not silently fall back to Bun once cut over. TypeScript/Bun may remain **optional developer/CI reference tests**, never user-facing editor dependencies.

**N01/N02 implementation:** The addon now includes a scene-independent native lexer, hybrid parser, typed built-in validation and source-located diagnostics. Godot-only tests consume checked reference transcripts with Bun unavailable. N02 adds deterministic native GDScript emission, version-1 range maps and explicit native semantic validation. Godot-only Counter/fixture tests prove input, evaluation and lifecycle parity with external tools unavailable. Validation uses a scoped Logger/reload window and Resource.set_path_cache() with the actual output path (including class_name identity), never taking over cached application scripts; Godot reports lines rather than exact columns. N03 directly integrates the compiler/validator into the editor, with no Bun fallback or executable setting. See GOGO_LANGUAGE for API and parity boundaries.

**N03 editor contract:** All compiler modules are tool-callable. Explicit configured roots remain authoritative; absent config scans project sources with addon/dependency/generated/hidden/test exclusions, enabling a setup-free fresh addon. Stage all changed code/maps with rename backups; reject/restore on failure before authorizing Play. Order validation/state-preserving reloads from lexer-proven static resource paths, decoded with native Godot string semantics; refresh dependencies before dependents and roll cached code back on failure; filesystem updates alone do not guarantee fresh GDScript bytecode. Preserve no-op bytes/UIDs and native TextFile highlighting/save behavior. Fresh isolated editor/game tests run with an empty executable PATH, no repository toolchain or generated fixtures, and cover both Play modes, failures/repairs, input/layout, cached identity and restart. Physical keyboard/window-manager checks remain distinct from automated run-command evidence.

**Cost/constraints:** Temporary compiler duplication is acceptable to establish semantic parity. Keep codegen independent of EditorInterface, renderer and application scene tree. Preserve accepted Gogo syntax, deterministic output, authored source maps, event/callback semantics, lifecycle and fail-closed builds. GDScript type semantics remain Godot's responsibility. This does not solve arbitrary `@Bindable` annotations in ordinary authored `.gd`; R01/T09 remain separate.

## ADR-0013 — Lowercase `@bindable` belongs to Gogo; observable models, collections and layout

**2026-11-02 supersession note:** ADR-0015 supersedes the no-Node/shared RefCounted Box target and adapts geometry/lifecycle/repeaters to retained native Nodes and a composed layout core. Lowercase Gogo-only @bindable, non-Node models and observable collections remain accepted.

**Status: accepted owner decision, 2026-10-29. Implementation remains planned. Supersedes ADR-0004's authoring-boundary requirement.**

**Source/annotation:** The one official syntax is **`@bindable` (lowercase) in authored `.gogo` only**. Gogo is the developer-facing language, including code-only typed model modules; the bundled native Gogo compiler transforms declarations into ordinary valid GDScript properties, typed accessors and observable change notifications. No custom annotation is registered in native authored `.gd`; no `.bgd`, engine fork or external compiler is required. The [R01 findings](BINDABLE_FEASIBILITY.md) remain research evidence rather than an implementation or a block on this decision.

**Behavior:** Plain assignments (e.g. `count += 1`) to bindable Gogo properties notify dependent bindings without hand-written setters, manual signals or full root reconstruction. Dependency-aware subscriptions update affected typed component props, including text/paint and **layout geometry** when such props are implemented. Explicitly specify `x`/`y` semantics relative to layout-managed parent coordinates; current components do not expose them. Coalesce invalidation, avoid per-frame polling, detach observers on unmount/transfer according to framework lifecycle and preserve identity where possible.

**Data:** Support non-Node bindable Gogo objects/models and an **ArrayCollection-inspired observable collection**. Model property updates, collection reference changes, structural add/remove/replace/move/reset and bindable item-property updates are distinct events. Repeated/list components must eventually react with stable identity and keyed reconciliation. A raw `Array.append()` is not assumed to emit change events solely because its variable is bindable.

**Shared layout hierarchy:** The current implemented chain is `EstragonDisplayObject → EstragonContainer → EstragonStack → EstragonHBox/EstragonVBox`. Owner target is `EstragonDisplayObject → EstragonContainer → EstragonBox → EstragonHBox/EstragonVBox`: centralize shared box sizing/orientation/gap behavior and preserve existing Stack consumers through a tested migration. Do not create a Godot `Control`/`Node` tree.

**Delivery:** Fix automatic Gogo highlighting separately in [E01 #37](https://github.com/resistdesign/Estragon/issues/37). Stage T09 across reviewable property/model, component/layout, collection/repeater, and two-way/cycle-hardening slices. The [T09 live issue #5](https://github.com/resistdesign/Estragon/issues/5) and [REACTIVITY_PLAN](REACTIVITY_PLAN.md) contain the detailed contracts. Do not claim these features implemented or merge automatically.

**T09-A implementation scope (2026-11-04, #43):** [Observable properties/models](BINDABLE_PROPERTIES.md) supplies the bounded declaration, native signal, initialization, equality, reentrancy and inheritance contract. Custom annotated accessors reject explicitly. This property foundation does not implement automatic GGX dependencies, collections/repeaters or two-way bindings. Review/merge state and measured engine evidence remain in the live issue/PR.

**T09-B bounded delivery (#86):** [Reactive GGX](REACTIVE_GGX.md) supplies explicit self-path property dependencies, typed native model reads, weak target-owned subscriptions and deferred coalescing on the existing layout core. Position/transform bindings defer to #88; collections/repeaters and two-way/general cycle behavior remain future slices. Live issue/sole PR records review and engine evidence.

## ADR-0014 — Support Godot 4.0 and all subsequent 4.x versions

**Status: accepted owner requirement, 2026-10-29. Implementation/verification in progress; 4.0 compatibility is NOT yet established.**

**Decision:** Estragon's distributed GDScript addon, Gogo compiler, native editor integration, emitted code, independent component runtime, layout/rendering and examples must support **Godot 4.0+**, including each later minor release in Godot 4.x. The minimum must not silently rise to the 4.7 version used for current tests. Bun/Node remain optional contributor tools, never a user-side build dependency.

**Current gap:** The published Godot 4.0 `ScriptEditor` API omits `save_all_scripts()` and `get_unsaved_files()` called by N03's F5/F6 build gate; the Godot 4.0 `Resource` API omits `set_path_cache()` used in native Gogo semantic validation. E01 #40 repairs 4.7 restored/highlighting tabs using a bound undocumented `_get_edited_resource()` plus ScriptEditor ItemList path/metadata; this is not evidence of older-version support. The repository's `project.godot` currently carries a `4.7` feature marker. These examples establish the need for a broader audit, not an exhaustive defect list.

**Requirements (2026-10-29 historical verification scope; superseded on 2026-11-02 by the two-version testing amendment below):** Prefer stable public Godot 4.0 APIs; if an internal workaround is unavoidable, version/capability-gate its narrow adapter and test representative supported engines with real editors, without manipulating user preferences or discarding unsaved source. Preserve fail-closed compile-before-Play, source maps, native semantic validation, correct script/class identity, generated GDScript syntax, runtime layout/input/paint, and all E01 new/open/restored Gogo highlighting. Test real 4.0–4.7 engines and maintain a repeatable matrix, including source/scene versioning and plugin load/import evidence. Do not mislabel 4.7 CI green as 4.0+ certification.

**Delivery:** Full cross-cutting compatibility gate [C01 issue #41](https://github.com/resistdesign/Estragon/issues/41). Highlighter E01 PR #40 must receive a specific 4.0+ compatibility review; the Godot-only T09 `@bindable` plan in ADR-0013 remains accepted but implementation must target the 4.0 baseline. No automatic merge, unsupported capability promises or unapproved minimum-version increases.

## Compatibility engineering amendment — progressive enhancement (2026-10-30)

**Accepted owner refinement:** [C01-C #46](https://github.com/resistdesign/Estragon/issues/46#issuecomment-6534935109).
Godot 4.0+ remains mandatory. Implement a compatibility bridge when supported
older APIs provide a clean, safe solution with reasonable ongoing maintenance.
Do not manufacture brittle introspection or elaborate infrastructure solely to
reproduce newer optional diagnostics. Where bridging is disproportionate,
preserve valid behavior, retain all available safeguards, and let incompatible
operations use the older engine's normal error path. Newer engines may provide
earlier or richer diagnostics. Record and test this difference explicitly.

For C01-C, opaque lambda arity cannot be recovered through public 4.0 reflection.
The owner approves skipping only proactive arity checks on 4.0–4.2; invalid and
disposed callbacks, connection errors and automatic cleanup remain guarded.
4.3+ retains early required/optional-argument rejection. Older engines permit
optional-argument invocation and report required-argument errors at invocation.
This does not waive editor freshness, fail-closed Play or other required semantic
behavior, and does not approve unit-helper, Box or reactive implementation.

## Numeric compatibility amendment — native parsing semantics (2026-10-31)

**Accepted owner decision, C01-D #47:** Keep native Godot numeric parsing
semantics. Fix avoidable precision loss, document and test inherent limitations,
and do not implement a full custom decimal parser. Compiler-owned quoted numeric
literals may be normalized into equivalent decimal spellings before conversion;
authored GDScript is copied unchanged. Preserve the native typed value through
emission without an additional lossy formatting round trip. Independent IEEE
oracles remain visible for measured parser discrepancies; native preservation
must not be mislabeled as universally correctly-rounded conversion.
See [C01_D_NUMBERS.md](C01_D_NUMBERS.md). This does not raise the minimum engine,
introduce a runtime numeric adapter, or authorize C01-E/reactive/unit-helper work.

## Unresolved, intentionally not invented

- **Visual implementation:** per-component native drawing/presentation choices and platform proof under ADR-0015; no mandatory competing renderer.
- **Bindable semantics and staged integration:** implement approved Gogo-only `@bindable` in code-only models and UI classes, generated setters/notifications, nested dependencies, observable collections, reactive geometry and lifecycle. See ADR-0013 and [REACTIVITY_PLAN](REACTIVITY_PLAN.md).
- **Gogo language:** TSX-like GDScript/markup grammar, component import/resolution, typed expression/event/binding semantics and optional markup-only shorthand.
- **Node integration:** coordinate boundaries, native adapter authority/measurement, transform feedback and PackedScene ownership under ADR-0015.
- **Layout/style semantics:** borrow selected Flex ideas, establish a new model, or align with modern UI layouts.
- **Text and accessibility:** text shaper/platform integration, IME, screen readers and testable semantics.
- **Editor architecture:** ScriptEditor plugin vs standalone Gogo authoring surface vs language server.
- **Mixed-authoring implementation:** reliable source mapping, parsing GDScript expressions alongside markup, and optional code-behind.

When any of these is decided, record the rationale and tradeoffs here before implementation.

## Semantic compatibility amendment — preflight versus publication (2026-10-31)

**Accepted owner decision, C01-E #48 / PR #60:** Distinguish legacy preflight
from publication. On engines lacking safe isolated script-path assignment
(verified 4.0–4.3), report isolated cached-path checks unavailable/BLOCKED and
return no candidate executable. Require actual-path native semantic validation
inside the file/cache rollback transaction before any build succeeds, including
no-op builds. Do not return a cached application Script as an isolated candidate,
take over its path, hide compile errors or accept stale dependencies/bytecode.
Preserve identity, live state, failure rollback and recovery. 4.4+ retains proved
isolated path validation; Logger engines retain richer mapped diagnostics.
See [C01_E_VALIDATION.md](C01_E_VALIDATION.md) and the live issue for evidence.
This does not authorize C01-F/G startup/Play redesign or reactive/layout work.

## E01-F filtered-tab identity — accepted exception (2026-11-02)

**Status: accepted owner decision.** [Issue #44 approval](https://github.com/resistdesign/Estragon/issues/44#issuecomment-6568383818) and [reproducible nine-engine evidence](E01_F_FILTERED.md).

A never-associated `.gogo` tab hidden by a Script Editor filter may remain Plain Text while Godot exposes no trustworthy edited TextFile identity. Once **revealed and activated**, it must receive normal Gogo highlighting; already-associated filtered tabs retain their colors. Never change the user's filter or preferences, guess path identity, or inject an unstable workaround. This defers only invisible, unidentifiable highlighting. It does not waive Godot 4.0+, normal editor highlighting, native fail-closed Play, or other C01 release gates.

The hidden-tab observation remains FAIL on all nine tested official engines, not PASS; the owner-approved release-scope exception must be recorded separately from test outcomes. C01-H #51 may proceed once the focused evidence/decision PR merges. Reconsider with a new scoped issue if a stable native path API or a concrete interaction bug emerges.

## Godot test matrix cost control — owner decision (2026-11-02)

**Status: accepted.** Mandatory testing is capped at **two distinct engines across both local/Codex work and CI**: official **Godot 4.0.4**, the oldest supported patch, and the existing pinned **Godot 4.7.0** baseline. Do not execute routine nine-engine/all-minor sweeps, including 4.7.2, to support development, PRs, release gates, or evidence collection. No optional third engine is authorized. The owner may explicitly authorize replacing a version for an identified bug, but it still counts against the two-version maximum.

**Reason:** all-minor matrices wasted AI usage, agent time, CPU, CI minutes and review effort without proportionate benefit. Prefer small targeted local checks during implementation and a single relevant two-version review/acceptance pass rather than repeated exhaustive runs. CI must contain only 4.0.4 and 4.7.0 on Linux (owner #81, 2026-11-04 supersedes the former macOS 4.0.4 lane), with duplicate push+PR triggers and superseded runs canceled.

**Scope of proof:** Godot **4.0+ remains the product target** under ADR-0014; this is a **testing-budget change**, not an increase in the supported minimum or a declaration that each untested 4.x minor passed. Historical nine-version results, SHA/provenance, and FAIL/BLOCKED/UNTESTED outcomes remain intact as archive, never relabeled or used to force a rerun. New reports/snapshots accept one or two engines. This decision supersedes the 2026-10-29 requirement to retest every minor in each C01 slice or release check. See `AGENTS.md` and `docs/TESTING.md` for the standing operative policy.

## Native framework and TypeScript-only tooling — owner reaffirmation (2026-11-02)

**Status: accepted and mandatory.** Estragon's product language/framework is
**native Godot/GDScript and Gogo**. Every contributor-side script, test
orchestrator, compatibility runner, evidence validator, report generator, and CI
helper must be **TypeScript**. Python has **no place anywhere in the repository's
source, tests, build scripts, or workflows**, including embedded snippets in YAML.

This is a standing architectural boundary, not a task-specific preference.
Previous C01 test automation violated it. PR #64 replaces the operating
collectors and validators with TypeScript, retains native GDScript fixture
tests and archived factual evidence, removes all Python files, and updates CI.
Do not reintroduce Python as a shortcut for temporary research, compatibility,
or test fixes. For ongoing enforcement see `AGENTS.md` and issue #41.

## ADR-0015 — GGX Node-native composition and layout-first Estragon

**2026-11-05 successor:** [ADR-0016](#adr-0016--signal-driven-function-recomposition-with-retained-native-nodes) supersedes the earlier prohibition on Virtual DOM/reconciliation while preserving the native retained Node and composed-layout invariants. ADR-0015's historical 'no Virtual DOM' statements describe the former target, not the new approved composition architecture.

**Status: accepted owner direction, 2026-11-02; NOT implemented.** Source: [architecture issue #68](https://github.com/resistdesign/Estragon/issues/68). Formalization: [ADR-0015-A #69](https://github.com/resistdesign/Estragon/issues/69). This documentation decision changes the target; it neither retroactively changes implementation nor certifies compatibility/release readiness.

**Implementation note:** [B1 #71](https://github.com/resistdesign/Estragon/issues/71) adds only a separately selected [bounded native composition proof](NODE_COMPOSITION_PROOF.md). [B2 #73](https://github.com/resistdesign/Estragon/issues/73) adds a separate [composed spatial entry/row-layout proof](NODE_LAYOUT_PROOF.md), using proposed bounded coordinates/authority recorded in its task. [B3 #75](https://github.com/resistdesign/Estragon/issues/75) adds the separately bounded [native adapter/metadata proof](NODE_ADAPTER_PROOF.md) for review. [C1](NODE_RUNTIME.md) provides the native runtime foundation; [C2 #79](https://github.com/resistdesign/Estragon/issues/79) integrates bounded native GGX into normal builds with legacy compatibility. Full widget migration/reactivity remain unimplemented; release evidence stays distinct.

### Responsibilities and language

Estragon supplies a Flex-inspired 2D UI suite replacing Godot Control UI for its intended uses, extending layout-first measurement, sizing, positioning, reactive changes and composition to 3D. Godot retains its SceneTree, lifetime, transforms, physics, rendering and platform/window events. Visual components use actual Godot drawing/presentation; Estragon need not own all graphics or implement a competing renderer.

Gogo is the GDScript-like language in authored `.gogo`. **GGX** names its embedded XML-like general-purpose Node composition syntax, in the role of JSX/TSX. Keep namespace-free interleaving, deterministic typed GDScript generation, source maps and bundled Godot-only fail-closed compilation. No virtual DOM or React render loop is implied.

### One creation/child contract and native signals

GGX hierarchy elements must be Godot **Node or subclasses**, including ordinary native/custom Nodes and Estragon Nodes. The sole child-attachment API is inherited **Node.add_child(Node)**. No JSX/GGX pragmas, configurable or type-specific child-adder protocols. Non-Node resources/Objects (meshes, materials, shapes, models) may be property/expression values; they are not tree children.

Typed native properties, Gogo bindings and native signals apply beyond Estragon. **Any referenced Godot Object with a signal may be a signal source**, even though only Nodes may be hierarchy elements. Handler attributes refer to named handlers/Callable values; do not introduce inline anonymous function declarations in GGX handler attributes. Ordinary functions may contain GGX; function-valued children are not required.

Node.add_child returns void, unlike today's EstragonContainer Error contract. Native Node parentage, reparenting/freeing, signal cleanup and PackedScene `owner` persistence must be designed and tested deliberately. A superclass rename cannot provide this migration.

### Visual inheritance, layout and boundaries

2D visual Estragon components inherit appropriate **Node2D** types; 3D layout participants inherit **Node3D**. Share the mathematical layout model/algorithms **via composition**; a plain Node base inserted above both spatial branches is not the intended visual hierarchy. Explicit 2D/3D entry points have working names **Estragon2D/Estragon3D**; exact class names remain TBD.

An ordinary Godot Node is allowed anywhere in GGX and retains native behavior, but is not automatically an Estragon layout participant. Re-enter layout beneath it using another explicit entry point. Do not tunnel layout through arbitrary Nodes. 2D/3D spatial chains differ and plain Nodes can interrupt transforms; coordinate conversions, boundaries and any 2D overlay in a 3D scene require an explicit supported approach.

Retain actual Node identity and subscriptions. Measure → arrange operates on affected participants without rebuilding/reconciling the full tree. 2D supports Flex-like rows/columns, sizes, alignment, gap/padding and responsive layout; 3D extends measurement/arrangement to width/height/depth and native spatial transforms. A possible volumetric RowBox/ColBox fills two axes and layers along the third. The overall model is accepted; **axes, wrap order, spacing, units, constraints and overflow need a focused specification**. Existing 2D pixel decisions stand; pixels are not assumed to be 3D world units.

### Native adapters and event-driven updates

Working **Native2D/Native3D** adapters expose explicit bounds/position and optionally measure/observe native children while preserving their native renderer/behavior. Generic Node/Node3D has no universal size; use an appropriate bounds provider, geometry/rect, mesh AABB or authored size. Specify native-controlled versus layout-controlled geometry. Signals, applicable notifications, bindings or explicit invalidation can request remeasurement when desired. Animated geometry may use fixed/deferred snapshots or opt-in observation, never compulsory per-frame polling.

Cache measurements, invalidate affected branches and batch/coalesce updates. Guard Estragon-authored transform/bounds writes against observer feedback loops. Events include bindable/collection changes, native signals, tree/child changes, explicit adapter invalidation and viewport size changes. Treat relevant Window DPI/scaling changes separately; do not assume they always resize the viewport. Theme changes flow through observable/bound theme data. Collections/repeaters update retained keyed Nodes incrementally and need no function-valued GGX children.

### Supersessions, preservation and delivery

This ADR explicitly supersedes the conflicting future requirements of **ADR-0001** (all rendering/no Nodes), **ADR-0003** (mandatory independent renderer direction), **ADR-0008** (RefCounted surface lifecycle as the future model), **ADR-0012** (per-component Node prohibition), and **ADR-0013** (RefCounted Box hierarchy/no Nodes). It also broadens **ADR-0007/-0009** Estragon-only construction/child assumptions and **ADR-0010** target signal/handler scope. Original text and historical tests remain below their supersession notes as evidence of what was decided/implemented then. Compiler separation does not prohibit generated code constructing Nodes; it prohibits compiler dependence on a live SceneTree.

Preserve ADR-0013's **exact lowercase Gogo-only @bindable**, code-only non-Node models, observable collection/item events and scoped dependency tracking. Preserve native-only product compilation, Godot 4.0+ target, live test cap **4.0.4 + pinned 4.7.0**, TypeScript/Yarn-only future contributor tooling, no Python, no physical-key gate, one PR at a time, durable handoffs and owner-controlled merges. Existing Bun scripts remain unchanged historical contributor tooling in this docs-only task; their conversion needs separate scope.

Today RefCounted components/private child lists/RenderingServer surface and the native compiler/editor remain implemented. No Node-native GGX, 3D layout, adapters or reactivity is claimed. All existing examples/evidence and actual FAIL/BLOCKED/UNTESTED results remain. **Strict release remains BLOCKED**; development CI success is not publishing authorization.

First formalize and plan (#69), then prove minimal native composition, shared 2D/3D layout and adapters in small serial PRs before broader runtime/compiler migration. [NODE_MIGRATION_PLAN](NODE_MIGRATION_PLAN.md) defines prerequisites, acceptance and unresolved decisions; C01, #65, L01 and T09 are not silently completed or waived.

### ADR-0015 C3 owner amendment — 2026-11-04

Accepted in [#81](https://github.com/resistdesign/Estragon/issues/81): both approved engines run on **Linux only** in GitHub Actions. Authenticate official Linux archives/executables and retain actual failures and graphics-backed tests. Historical macOS/nine-engine evidence remains archival, not a current matrix or fresh certification.

Legacy is a temporary migration dependency. C3 introduces explicitly named native 2D widgets without reinterpreting legacy short tags. C4 removes replaced legacy production classes, compatibility shims, obsolete compiler paths and tests after consumer replacement; no permanent dual API. The [removal inventory and canonical-name transition](NODE_UI.md#c4-removal-inventory) define the handoff, not authorization to execute C4. C01 release remains BLOCKED; no architecture task waives it.

### ADR-0015 C4 owner amendment — 2026-11-04

Accepted [#83](https://github.com/resistdesign/Estragon/issues/83): retire the obsolete parallel UI after merged C3, including stage-0 JSON/T10 consumers and optional reference compilers. Canonical native widget classes are EstragonRect/Text/Button/HBox/VBox; Button remains the native Godot class, with explicit imports rather than hidden tag remapping. There are no transitional *2D widget aliases. Node.add_child/native lifetime and the composed core remain the only production architecture. Earlier descriptions of shipped RefCounted compatibility are historical.

**Release artifact scope:** Estragon is a Godot addon, not a standalone executable application. Current gates require native compiler/maps/semantic rollback, editor save/unsaved Play/repair, runtime/layout/input/identity/owners, graphics, metadata, fresh addon/source-only installation and native resource-pack integration. Standalone-app export and deleted legacy scene/raw-string/helper checks are discontinued requirements, not failures relabeled PASS. Historical #51/#65 reports preserve their actual outcomes. Native-product failures/missing/dirty/mismatched evidence still block; no automatic legacy failure exemptions or permanent BLOCKED verdict based on removed functionality. Publishing/merging remains owner-controlled and untested engines/platforms remain unverified. Current native-addon evidence determines the actual candidate verdict.


## ADR-0016 — Signal-driven function recomposition with retained native Nodes

**Status: accepted owner product direction, 2026-11-05; implementation queued.**
**Detailed contract and migration plan:** [Reactive Composition Architecture](REACTIVE_COMPOSITION_ARCHITECTURE.md).
**Tracking:** [architecture issue #89](https://github.com/resistdesign/Estragon/issues/89), [T09 umbrella #5](https://github.com/resistdesign/Estragon/issues/5); [class-wide bindable #90](https://github.com/resistdesign/Estragon/issues/90).
**Predecessor:** ADR-0015 (native Node architecture, preserved).

### Decision

Estragon's declarative authoring model is **React-like functions that return GGX**, with **Flex-like generated Gogo `@bindable` signals triggering automatic recomposition**. No authored state invalidation hooks or immutable game-state requirement. Render/composition functions are rerun on observed changes, **not per frame**. The descriptions they return are reconciled against existing Godot Nodes: stable type/position/optional sibling key preserves identity; only changed attributes/handlers and required add/remove/move operations are committed. This is deliberately a **small Virtual DOM/element-description layer**, not another set of actual Godot Nodes.

**Do not store reconciliation metadata on user Godot Nodes, models, Resources or components.** Keys, previous declared props, child matching, dependency scopes and native Node mappings live in independent framework-owned runtime records. No `set_meta`, per-element binder Node, permanent custom child-adder or shadow scene with live duplicate instances. Native `Node.add_child` and normal Node lifecycle/owner rules remain the only real hierarchy operations.

A changed observable Gogo property emits its typed signal. During a component's declarative function execution, compiler-generated getters record observed property reads in that component's computation scope. On change, a scheduler automatically reruns affected component functions and reconciles their output. Nested conditional subscriptions rewire; deep parents remove obsolete child work/subscriptions; batches avoid repeated commits. **Godot remains mutable**: native transforms, physics and other runtime-only data are not copied/immutably replaced. Props unchanged since the last declared commit are not forcibly reset just because a component recomposed.

### Language, models and future work

- Gogo remains typed, GDScript-first, with namespace-free GGX; the compiler emits native ordinary GDScript plus original-source maps. Authoring supports normal local variables/functions/conditionals/loops returning desired GGX descriptions; keyed arrays/maps should require no mandatory `Repeater` widget.
- Per-property lowercase Gogo-only `@bindable` is shipped by T09-A; reactive individual GGX props are shipped by T09-B. The next stages replace T09-B's helper-Node/static-path internal mechanism with **one** composition/dependency/reconciliation pipeline, rather than keeping two permanent implementations.
- **Class-level Gogo `@bindable`** (#90) is a planned ergonomic extension for eligible typed instance fields; ordinary `.gd` custom annotations remain unsupported. Deep in-place changes to raw Array/Dictionary do not produce automatic signals; an observable list adapter is optional for apps needing this, while reference replacement and ordinary map/for composition work without a custom Repeater.
- Non-Node `RefCounted` and `Resource` data models remain first-class observable values. Plain JSON/dictionaries/arrays remain valid, generally non-observable transport/storage data. Typed conversion/serialization may be introduced only where genuinely needed; no AMF/RemoteObject/universal proxy subsystem.
- Two-way UI/model binding follows the proven one-way/structural mechanism with event adapters, clear input ownership and feedback guards. Godot rendering/physics, composed layout, native signals, scene ownership and editor cache/Play safety remain authoritative.

### Supersessions and execution

**Supersedes** ADR-0015's explicit ban on a Virtual DOM/reconciliation and its assumption that GGX must only instantiate Nodes once, as well as any standing plan requiring perpetual static GGX, manual recreation or a separate long-lived binding/reconciler mechanism. **Preserves** ADR-0015's real Godot Node hierarchy, Node2D/Node3D identity, composed layout, native lifetime, no custom child-adder and arbitrary native Nodes as children. RefCounted **display/UI** trees were already retired by C4 and must not return.

**Unreleased project:** no backward-compatibility shims, migration mode or dual compilation/runtime paths are required. After complete verified cutover, delete old eager-factory and per-target binding-helper implementations/tests/fixtures instead of maintaining both. Keep only historical facts and useful product tests. Do not claim ADR-0016 has shipped until the serial implementation PRs merge.

**Sequence:** documentation/decision PR → focused native getter/renderer spike → scoped conditional reconciliation → keyed mapped lists → complete single-runtime cutover → class-level `@bindable`, two-way bindings and any justified model serialization. Scoped tasks, one open PR at a time, owner-only merge; Linux official Godot 4.0.4 and pinned 4.7.0 verification only, no Python, bundled Godot-only compiler/editor, TypeScript/Yarn for new contributor automation.

**Research incorporated:** React function components and reconciliation; React Compiler's automatic memoization and explicit non-goal of perfect optimization; Svelte 5 compiled conditional/effect scheduling; Solid fine-grained signals; Godot 4.0 Node and GDScript semantics. We **choose function recomposition and honest small reconciliation as the baseline**; Svelte/Solid-inspired local optimizations may be added when measured, without creating disconnected rendering models.

### ADR-0016 / ADR-0015 L03 owner refinement — 2026-11-11

Owner [#137](https://github.com/papercraftgames/Estragon/issues/137) explicitly requires reusable Gogo `extends Node2D`/`Node3D` hosts to pass their managed view root's layout constraints into a contiguous parent Estragon scope, without authors adding independent Entries. This supersedes the earlier boundary for **registered runtime composition hosts**, while preserving arbitrary plain native Node boundaries, independent Entries, native scene lifetime/transforms and one mathematical core/reconciler. The existing external computation owns the bridge/weak registration; user Nodes receive no bookkeeping fields/metadata or helper Nodes. Only the single managed same-dimensional participant root contributes geometry; non-layout/cross-dimension/independent Entry roots have a zero parent footprint. Full contract and boundaries: [NODE_UI](NODE_UI.md#l03--nested-gogo-views-in-parent-layout). Delivery/evidence/review state remains the live issue/sole PR, not approval alone.

## ADR-0017 — Shared retained unit lengths

Accepted by owner directive [L06#156](https://github.com/papercraftgames/Estragon/issues/156), 2026-11-14. This supersedes the numeric-only/helper-only restrictions in #54/#129 and earlier ADR sections. [Length contract](LENGTHS.md) centralizes numeric/string specs, grammar/conversion/validation and reference resolution beneath thin native2D/3D adapters and the same layout core. Immediate inline layout parents determine percentages; visible Viewport signals drive viewport units. Authored values remain separate from resolved geometry. Replace axis fill flags with weighted dimensionless flex and cross stretch; declarative axes are additive slot offsets. Explicit3D pixels_per_unit defaults100. Font units/calc/monitor DPI/absolute modes remain deferred. No polling, user reconciliation metadata, second solver or Godot native transform hijack.

## ADR-0018 — Parent-owned policies and measured slots

Accepted owner direction [L07A #164](https://github.com/papercraftgames/Estragon/issues/164), 2026-11-14. Keep the existing native participant/coordinator tree, core measurement, units and event-driven invalidation. Pure policies assign parent-owned border-box slots from measured preferred/minimum extents and child placement records; the core then applies padding/additive transforms and native arrangement. Stack uses one transposed implementation. Future Wrap/Grid assign the same slots without being forced through a sequential cursor.

Canonical growth is `grow` (replaces experimental `flex`, no alias); zero-natural Spacer is a standard participant. Natural growth adds free space to preferred sizes, without implicit shrink. Native Control minimum/fill behavior remains bounded and Godot-owned internally. Box direction and physical horizontal_align/vertical_align are canonical; initial start/center/end and cross stretch are delivered, full distribution belongs to #161. Internal serializable GridDefinition normalizes tracks/rectangular areas/placements; rendering, automatic placement and compact template parsing remain #163. Area metadata belongs to parent/Element placement, never foreign Node properties. [Exact contracts and scope](LAYOUT_FOUNDATION.md).

## ADR-0019 — Independent 2D Entry percentage containing rectangle

Owner correction [L07 #160](https://github.com/papercraftgames/Estragon/issues/160), 2026-11-14, after L07A #165 merged. This supersedes the former L06/L07A assertion that root Entry percentages must resolve to zero and require vw/vh. Independent2D Entries use the current native visible Viewport rectangle as the containing reference for all eligible root relative lengths (dimensions, insets/margins, direction-aware gap, additive axes).100% fills the visible viewport;50% is half;150% intentionally overflows. Viewport units remain supported. Root margin has no parent allocator and does not shift or shrink the root.

The coordinator already owns entry/viewport identity and size_changed invalidation; supply the reference there. Do not change the shared scalar resolver, StackPolicy, native tree or reconciler. Ordinary child percentages remain immediate-parent content-relative, auto/cyclic/proof references remain unavailable/zero with diagnostics, nested independent Entries use their own Viewport, and3D semantics are unchanged without an inferred viewport plane. [Normative length contract](LENGTHS.md). Original evidence remains truthful history, explicitly superseded for root sizing; no claim that the owner's root100% authoring is invalid.

## ADR-0020 — Local native 2D background and border styling

Owner scope [S01 #167](https://github.com/papercraftgames/Estragon/issues/167), 2026-11-15, adds local style values on eligible Component2D descendants. One base-owned RefCounted helper validates/caches native Color or hex/transparent values and paints native background/border strips. The native draw signal precedes script `_draw`, preserving subclass foreground overrides without helper Nodes or duplicated widget painters. No CSS cascade, parent-style lookup, stylesheet or style inheritance is introduced.

The existing Length parser and mathematical core own border units, axis dependencies and resolved insets. Explicit dimensions are border-box dimensions; border plus padding is subtracted once for child content and added once for natural measurement. Side auto/omission restores the same component's shorthand. Color changes queue redraw only; border changes invalidate the existing layout branch. Fractional native rectangles stay unrounded and clamp inside tiny extents; clipping remains future work. [Normative contract and runnable example](STYLING.md).

Text/Rect and their Button/Toggle descendants explicitly retain their legacy local painters and reject the new API until S02. Their Text color, Rect fill and Button input/palette remain unchanged. S03 explicit shared styles/themes and S04 advanced visuals are separate; 3D receives no styling API. The known inherited-relative-class 4.7 Inspector icon limitation remains unchanged; S01 Inspector evidence exercises the actual direct base API, without cache hacks or error waivers. Live issue/sole PR and exact tests determine review status, not this target decision alone.

## ADR-0021 — Shared widget foregrounds and explicit local state colors

Owner [S02 #169](https://github.com/papercraftgames/Estragon/issues/169), after merged S01 #168 (`e62fcf9`), opts Text/Rect/Button/Toggle into the sole Component2D native painter. Hoist padding once to that base; Text measures glyphs only and draws at the border+padding content origin, Button centers foreground in that content while the whole transformed border-box remains clickable. Button uniform padding auto selects its local14/8 default through the same Length/core; explicit shorthand replaces it, rather than authoring fake side overrides. [Normative contract](STYLING.md#s02--text-rect-button-and-toggle).

One shared color parser/cache supplies Button normal/hover/held-and-hovered/disabled and Toggle checked colors; disabled wins over checked, checked over hover/pressed. State changes redraw only, no layout/length parsing/recomposition. Native input/signals and controlled bool editing remain authoritative. Rect canonical background defaults white; native fill:Color is a synchronized compatibility view, canonical-only storage preserves authored type, and GGX dual assignment rejects transactionally in either order. No extra paint pass, cascade/theme/state-selector engine, child Node or polling. S03/S04 and3D styling remain separate. Public inherited script icon resources support actual native widget Inspector categories without cache mutation/error waivers; exact two-engine evidence determines support claims.

## ADR-0022 — Native 2D border-box minimum dimensions

Owner [L11 #171](https://github.com/papercraftgames/Estragon/issues/171), after merged S02 #170 (`3238dbb`), adds min_width/min_height once on Component2D through the sole Length parser, retained specs and mathematical core. [Normative contract](LENGTHS.md#l11--minimum-2d-dimensions). Default0/explicit auto clear the local floor; GGX omission restores numeric0 on the retained Node. Authored getters stay separate from measured/allocated extents. Native setters, static compiler metadata, complete-description preflight and Inspector use one validation contract.

The core retains authored minima separately from native Control allocation_minimum and combines by per-axis maximum. Clamp explicit/intrinsic preferred and allocated border-box extents, then consume border+padding once. Existing parent-owned StackPolicy accepts the combined floor, including transparent Gogo roots; preserve preferred-basis grow, native expand water-filling, stretch, margins/gap/order and forward overflow when minima exceed available content. No implicit shrink, clipping or second solver. Percent minima use containing content, independent2D Entries use their visible Viewport; minimum-only auto axes do not invent definite descendant percentage authority. Existing event-driven resolution/branch invalidation and native input/ownership remain authoritative. Native2D allocates a slot without stretching native render/physics bounds; its inherited size/redraw lifecycle preserves shared paint on minimum changes. No new3D/max dimensions, S03/S04/parent policies/wrap/Grid/CI/release changes. Live issue/sole PR and source-qualified two-engine evidence determine implementation/review status.

## ADR-0023 — ordered native GGX attribute spreading

Owner-revised S03 [#173](https://github.com/papercraftgames/Estragon/issues/173), 2026-11-16, supersedes earlier speculative S03 style-resource/theme plans. Implement only `{...expression}` in opening attribute lists. Expressions produce ordinary native Dictionaries, evaluated exactly once left-to-right, shallow-snapshotted at evaluation, then merged with named attributes by last assignment. Explicit named duplicates still reject. No style prop, prescribed structures/factories/utilities/tokens/palettes/themes or JS spread elsewhere.

One Element/reconciler path retains final property/handler origins and validates actual destination writable native/script metadata, special key/bind restrictions and all existing type/length/color/layout/fill/Callable contracts before native commit. Spread-owned omission restores actual mounted pre-write class/_init defaults unless independently edited; existing border/minimum omission remains authoritative. Initially unnamed Node name removal uses its native class label, since native post-attachment empty names reject. No probe/helper Nodes or user metadata. Raw Dictionary mutation is unobserved; ordinary bindable reference reassignment uses existing signals.

The compiler and runtime share writable native metadata. New engines expose ClassDB setters; 4.0.4 uses the small official class-reference getter-only bridge for Node.multiplayer, Timer.time_left, AnimationPlayer current-animation length/position and ShapeCast2D/3D collision_result. This preserves valid older-engine inputs without new introspection infrastructure. Plain named signal handlers use portable native method arity metadata; custom Callables retain native invocation behavior where method metadata is unavailable. Source spans/maps and mandatory transactional actual-path semantic validation remain authoritative. Exact acceptance/review state remains in the live issue/sole PR.

## ADR-0024 — physical-axis Box distribution and cross-axis child overrides

Owner L08 [#161](https://github.com/papercraftgames/Estragon/issues/161), after owner-merged S03 #174 (`81e3c62`), completes ADR0018 physical horizontal_align/vertical_align without new aliases. Main-axis space-between/around/evenly consume only positive leftover after final preferred/requested/minimum/grow/native-fill allocation and base gaps/margins. Zero/single/overflow behavior and the transposed exact300px table are normative in [layout foundation](LAYOUT_FOUNDATION.md#l08--complete-physical-axis-distribution-and-child-overrides). Legacy center=true overrides the main policy; cross stretch remains auto-axis only.

Component2D align_self auto/start/center/end/stretch participates in the same parent slot data. Explicit self wins over old stretch; auto preserves child stretch/fill then parent cross alignment. Omission restores auto. Transparent Gogo roots forward it with existing allocation authority and additive transforms. Ordinary native Controls and public3D APIs receive no new field. One shared StackContract validates native/compiler/description enums and fixed presets; existing atomic direction/policy commit, native Inspector, invalidation and native input/lifetime remain authoritative. No second solver/process, style layer, aliases, Wrap/Grid/absolute/shrink redesign or release/CI change. Live issue/sole PR and exact tests determine review status.

## ADR-0025 — combined responsive Wrap and native Grid slot strategies

Accepted owner scope: [L09-10 #176](https://github.com/papercraftgames/Estragon/issues/176), consolidating former #162/#163 after merged L08 #175. Extend ADR-0018's pure parent-owned slots with Wrap grouping and Grid tracks, through the existing Component2D/coordinator/core. A bounded allocation-dependent remeasurement supplies assigned main dimensions to nested Wrap/Grid without another tree, renderer, per-frame loop or Gogo recomposition. Native2D only; 3D stack behavior remains separate.

GridDefinition is the sole count/Length/fr/area/template/placement normalization. Implicit rows grow; explicit rows are bounded. Desired child placement lives on Elements and external weak framework records, including native Controls/project components, never injected native properties/metadata. Entire-description preflight precedes atomic config/placement commit and repair. [Public contract](RESPONSIVE_LAYOUT.md) specifies floors, span overflow, percent authority, physical gaps/alignment and compact grammar. Actual source/tests and live issue/PR determine delivery status; owner review/merge is required.

## ADR-0026 — native GGX ergonomics, capacity ceilings and opt-in scrolling

**Historical scroll-wrapper decision superseded by ADR-0027/U02 #185.** Other
GGX/Bool/max/capacity decisions remain operative.

Owner-approved UX01 [#183](https://github.com/papercraftgames/Estragon/issues/183)
combines #178/#180/#127/#179/#181 after merged Wrap/Grid PR #177 (`efea57d`).
[Normative contract](UX01.md). Bare Bool and String body syntax are AST-based
shorthands for existing typed native properties, with source spans and complete
description validation. No coercion, implicit text Nodes or new rendering model.
Imported metadata scans authored Code spans rather than lexing body punctuation
as GDScript. Ordered spreads preserve S03 precedence and fail closed on conflicts.

The existing pure core distinguishes available Wrap capacity from independent
percentage authority. Native2D max constraints cap owner border-box extents;
minimum/native floors win, grow redistributes bounded shares, ordinary descendant
paint/input overflow remains visible. This does not change public3D contracts.

ScrollView opts into actual clipping and natural content overflow. The smallest
native bridge uses Control.clip_contents, a local translation Node2D, native
scrollbars and the same layout coordinator/core. Public4.0 APIs suffice. Native
capture requires a scoped weak GUI guard: Control emits gui_input before native
BaseButton processing, and NOTIFICATION_SCROLL_BEGIN cancels its cached press.
[Official4.0 Control API](https://docs.godotengine.org/en/4.0/classes/class_control.html)
and [official4.0.4 BaseButton source](https://github.com/godotengine/godot/blob/4.0.4-stable/scene/gui/base_button.cpp)
explain the tested bridge. Private helper ancestry persists only as necessary for
owned native scene content; generated descriptions remain transient. No second
reactive/layout system, universal overflow property or user-object metadata.

## ADR-0027 — inherited 2D scrolling as an orthogonal native capability

Owner-approved [U02 #185](https://github.com/papercraftgames/Estragon/issues/185),
after merged UX01 PR #184 (`6b1de97`), removes the public ScrollView component
and its one-root/scroll-only strategy. [Normative contract](SCROLLING.md).
Component2D centralizes typed scroll properties and lazy private native mechanics;
ordinary direct children retain Stack/Wrap/Grid slots, style, native ownership
and actual input. Independent core scroll axes separate viewport allocation from
natural content extent without another solver. Private physical ancestry has
logical child/name accessors; no fake Node parent APIs or Control/3D retrofit.
Native bars append after clip content in SceneTree GUI order; Entry explicitly
chains scrolling and pointer routing. Existing native capture guard persists.
Disabled helpers stay attached/inert for stable focus and reuse; never-enabled
components allocate none. Historical UX01 proof stays truthful and superseded.
This is an intentional beta API break, not release/version/publication work.

## ADR-0028 — opt-in native 2D surfaces and shared explicit clipping

Owner-revised [S04 #187](https://github.com/papercraftgames/Estragon/issues/187)
after merged U02 PR #186 (`6a72c59`) excludes shadows and transitions. Earlier
S04 roadmap intent is historical. [Normative contract](STYLING.md#s04--opt-in-native-surfaces).
Direct inherited native properties preserve square/default fractional paint.
Opt-in rounded background/texture/border compose once before native foreground.
Cached bounded polygon/UV/ArrayMesh geometry preserves fractional insets and
masks native Texture2D/GradientTexture2D to the outer contour; native polygon
intersection handles extreme asymmetric borders. Persistent CanvasTexture repeat
state supports tile without changing authored Resources or CanvasItem settings.
No StyleBoxFlat integer width conversion, shader/material subsystem or second
surface renderer. The public Godot4.0 APIs are [CanvasItem](https://docs.godotengine.org/en/4.0/classes/class_canvasitem.html),
[CanvasTexture](https://docs.godotengine.org/en/4.0/classes/class_canvastexture.html)
and [Geometry2D](https://docs.godotengine.org/en/4.0/classes/class_geometry2d.html).
Local min(border-box) percentage radii are a documented visual-only exception
to layout percentage authority. Native Resource and viewport signals invalidate
only relevant drawing caches; no per-frame work or function recomposition.
`clip_content` reuses U02 ancestry/input and remains rectangular: no promise of
rounded descendant masks. Keep scene owners, retained children, native input and
focus; defaults allocate no helpers. Exact two-engine evidence and live PR decide
implementation status; this ADR is no release/publication or platform claim.

## ADR-0029 — D07 import-selected Button and neutral defaults

Accepted owner decision, 2026-11-17, issue #146. Explicit Gogo Script imports
win over native class spelling in that source; without an import native ClassDB
resolution is unchanged. Both supported proof engines reject raw GDScript native
class shadowing, so lexical source-span lowering emits private symbols while
preserving authored maps, types and constructors. No global Button registration
or magic namespace is introduced. Same-file native use follows an explicit
ordinary native Script import or ClassDB constructor. The editor offers distinct
origins and imports Estragon Button only on deliberate selection. Existing
explicit user aliases remain normal imports; prior UiButton/EButton naming
recommendations are historical and superseded. Other widget aliases are unchanged.

Unstyled framework Buttons and unchecked Toggles use neutral charcoal; checked
Toggle and explicit styles remain unchanged. See [D07](BUTTON_IMPORTS.md) for
exact colors and examples. This revises naming/defaults, not layout ownership,
the reconciler, S04 surfaces or Godot's native Button theme.

## ADR-0030 — lexical layout presets over native Grid

Accepted owner implementation directive, 2026-11-17, #192. `layout const/var`
introduces hygienic sequential lexical component presets, not mounted children.
Exact-case GGX-shaped matrices normalize through existing GridDefinition;
repeated areas merge compatible defaults and source-located conflicts reject.
Runtime defaults supply ordinary Elements to the sole reactive manager, with
native Nodes/identity/layout/input and no extra display wrappers or geometry path.
Module default methods use weak Callables; local declarations use normal closures.
Native per-instance exports and typed receiver tags provide cross-file reuse
without pretending GDScript has ES module instance evaluation.

Grid inherits Box policies with explicit grid/row/column direction, retaining
inactive track/matrix configuration. Existing full-content Grid percentage
references remain authoritative; the issue's cell-relative illustration does
not silently change shipped geometry. Track properties remain separate from child
dimensions. [Exact lowering, scope/export rules and bounds](LAYOUT_DECLARATIONS.md).
EL01 #190's responsive/editor design remains separate. This decision authorizes
implementation, not claims of merged acceptance, release certification or publishing.


## ADR-0031 — GGX-implied reactive render functions, automatic memoization/binding, and observable typed data

**Accepted 2026-11-19 by the owner. Target design, NOT a claim of shipped behavior.** Supersedes earlier provisional ADR-0016 suggestions that memoization must first be justified by measurements, that `bind:value` is the intended final authoring syntax, or that zero-argument GGX helpers must be static. Keep the **existing single native Godot composition manager, deferred parent-first scheduler, retained Element reconciliation, layout and typed `@bindable` signals**. No hooks, manual render annotations, separate effects scheduler, manual refresh or per-frame recomposition.

### 1. Function memoization and GGX-aware observation

**Literal GGX authored within a Gogo function is its implicit render annotation.** `build_view()` is the root; any Gogo function containing GGX is also a reactive render function. Cache the function's result by **explicit arguments and its own actually observed bindable getter reads** (including reads in locals/branches before the GGX). A change signal invalidates its result, **even with zero arguments**, and the function reruns to produce a potentially different GGX structure. Drop stale conditional subscriptions after recomputation. When Gogo GGX-render functions call one another, preserve dependencies/invalidation through to affected mounted results.

**Ordinary functions without authored GGX** called from a render function are automatically memoized by **explicit arguments only**, including Gogo methods, ordinary imported `.gd` functions and functions returning manually assembled Elements. A zero-arg ordinary function is static at its call site. No purity analysis or hidden-property inspection: if it needs to react to `self.name`, call it with `self.name` as an argument. Cache hits skip the body and all nested calls; cache misses execute them normally. Event handler references like `pressed={on_press}` are not function invocations during rendering. Direct inline arithmetic may recalculate.

```gogo
@bindable var name: String = "Flynn"

func format_name(value: String) -> String:
    return value.to_upper() # Ordinary function: memoized by argument.

func make_badge() -> Element:
    var current_name := self.name # Observed because this function contains GGX.
    return <HBox>
        {<Other /> if current_name == "other thing" else <Text text={format_name(current_name)} />}
    </HBox>

func build_view() -> Element:
    return <VBox>
        {make_badge()}
        {make_badge()}
    </VBox>
```

The two `make_badge()` occurrences have **distinct call-site caches/observation lifetimes and separate mounted Godot Nodes**. When `name` changes, each subscribed GGX render function invalidates; the existing scheduler coalesces work and reconciles the new structural result (including Text-to-Other replacement). In keyed loops identity follows keys, otherwise position. Reusing one Element description in multiple places must **never** share native Node instances or mutable mount subscriptions. Cache entries/subscriptions are scoped to mounted usage, cleaned up on removal, replacement and unmount. A bounded last-arguments/result entry per logical call site is sufficient initially. Compare primitive arguments by value, reference arguments by identity; **observable arguments additionally invalidate on change events**, even when identity stays the same. Do not add revision counters for this purpose.

**Boundary:** A plain Dictionary shaped like `{"type": "Node", "props": {...}}` is not GGX; an explicitly constructed `Element.new(...)` does not automatically become a GGX render function. The current Element is a typed RefCounted description object, not React-style plain object markup. Ordinary functions that merely call other functions are still argument-memoized unless they themselves contain authored GGX; do not invent hidden dependencies through opaque ordinary `.gd` wrappers. Authors should invoke reactive GGX helpers within a render scope or pass changing values explicitly to wrappers. A render function may execute again on observed changes; side effects remain the developer's responsibility.

### 2. Implicit one-way/two-way GGX binding

`{expression}` is reactive by default. An assignable source path like `<Toggle value={self.show_details} />` becomes **automatically two-way** when the target value is also a writable/observable bindable property with an appropriate change notification. **Do not require final user-facing `bind:value` syntax.** Both source and control changes synchronize, using feedback/equality/origin guards. Programmatic value changes originating in the control notify, whereas reconciliation-originated projection must not write back recursively. Model/event writes are synchronous; recomposition and native commit are deferred/coalesced.

A local `var visible := self.show_details` followed by `<Toggle value={visible} />` is **one-way back to the source**: the enclosing GGX function still observes `self.show_details` on the local assignment, but GGX cannot assign the local path back to the original model field. Noninvertible expressions such as `value={not self.show_details}` or `value={self.x + self.y}` are also one-way. Handler references remain normal events.

### 3. Observable nested data

An **optional, first-class Gogo `ArrayCollection`** supports structural add/remove/replace/move and bindable nested items. Changes **propagate upward** through owning observable collections/models all the way to the root. Interested views and memoized functions receiving such objects are invalidated by signals, **without changing object identity or adding revision numbers**. Disconnect subscriptions when children, models or branches change; avoid duplicated change storms and preserve keyed native identity. Native Arrays/Dictionaries remain valid plain data; their in-place mutations are not automatically observable.

### 4. Automatic typed plain-data conversion and serialization

Typed Gogo `@bindable` classes are **shape declarations and observable data**, not a constructor protocol. When compiled Gogo assigns compatible plain Dictionary/Array data to a statically declared model/`ArrayCollection` destination (declarations, setters, nested fields, collection insertions), the compiler automatically and recursively hydrates the typed values **before native GDScript type checking**. No manual cast, `as`, user-written `from_data`, general union type or special constructor needed. Regular imported `.gd` code is not rewritten; an explicit conversion boundary may be needed there.

Field defaults are **exactly the declared defaults**. Missing keys simply use defaults; there is no inferred required-property framework. Incompatible/malformed values produce ordinary, clear type errors. Generated `to_data()` recursively returns plain nested Dictionaries/Arrays suitable for JSON. No hand-written per-class serializers, RemoteObject/AMF stack or mandatory wrapping of unrelated raw data. The compiler/runtime owns the conversion and initial-notification suppression.

### 5. Scoped implementation and evidence

- [CORE-01 #195](https://github.com/papercraftgames/Estragon/issues/195): render call-site memoization, GGX-implied function observation/invalidation, nested structural changes, multiple usages, retained native Nodes, lifecycle and scheduling.
- [CORE-02 #200](https://github.com/papercraftgames/Estragon/issues/200): `ArrayCollection`, deep upward change propagation and typed plain-data hydration/`to_data()`.
- [UI-02 #198](https://github.com/papercraftgames/Estragon/issues/198), [UI-03 #199](https://github.com/papercraftgames/Estragon/issues/199), [UI-04 #202](https://github.com/papercraftgames/Estragon/issues/202), [UI-05 #203](https://github.com/papercraftgames/Estragon/issues/203): implicit two-way property binding without authored `bind:`.
- The [November 18 baseline](PROJECT_BASELINE_2026-11-18.md), shipped [reactive GGX](REACTIVE_GGX.md), [F05-B Bool binding](TWO_WAY_BINDINGS.md) and original ADR-0016 remain valid **historical/current code evidence**, not proof ADR-0031 has shipped. Use existing issues rather than creating design tickets; keep source maps, official Godot 4.0.4 and pinned 4.7.0 integrated tests, one PR at a time and owner merge.


## ADR-0032 — Retire scene-owned visual authoring

Accepted by the owner in [EDIT-02 #208](https://github.com/papercraftgames/Estragon/issues/208).
After testing the released prototype from PRs #256 and #257, the owner retired
the layout bounds overlay, rectangular click-selection fallback and built-in
widget custom-type fallback. The scene-owned workflow made the scene graph a
parallel visual authoring surface that could not represent Gogo expressions,
render functions, nested composition or automatic binding faithfully.

PackedScene still persists authored native Nodes, Inspector values and
ownership. Gogo controls the transient views produced by GGX during Play and
can explicitly borrow authored scene children. The native layout, shared
component/import catalog, normal global Script classes and project-authored
Gogo registration continue to serve those workflows.

The future visual editor would use Gogo source as the authority for GGX.
Native Godot viewport, Scene dock and Inspector projections would map
intentional edits back to Gogo source. Identity across multiple GGX-containing
functions, repeated instances and imported definitions requires a separate
architecture and feasibility milestone. EDIT-02 delivered the removal. ADR-0033 supersedes the visual editor proposal.


## ADR-0033 — Gogo live preview uses the running game

Accepted by the owner in [HOT-01 #259](https://github.com/papercraftgames/Estragon/issues/259).
The code-first workflow targets saved Gogo edits during a local Godot debug
Play session. Live preview is the running game. It should retain compatible
scene instances, model and navigation state, keyed nodes, and native focus
and caret. This supersedes ADR-0032's proposed visual editor. Normal native
scene editing and borrowing continue after prototype retirement.

Revised HOT-01 uses stable authored source and named render methods as
refresh boundaries. The compiler retains the ordinary native method on the
application Script and emits a dispatch point for local Play. A successful
saved build can supply a fresh, detached native implementation for a GGX
body or preset default method. The replacement uses the same emitted
Element factories and binding closures. It receives the retained native
receiver and arguments. The addon validates it at the local revision path in
the editor and the game. The paired debugger sends a revision and artifact
digests. The game keeps launch Scripts and their Callables resident.

The editor compares each candidate against its launch contract and maps
resolved dependencies back to their retained modules. An incompatible
dependency blocks its consumers. An independent compatible boundary can
advance while another stays on its last acknowledged revision. The
composition manager prepares affected mounted roots before committing their
descriptions. It uses the existing preflight, render cache, reconciliation,
binding and layout machinery.

Warm saves reuse exact successful compiler results outside the affected
closure. Actual-path native validation still runs before publication, since
the tested Script API exposes no reliable validated-generation witness.
Explicit Play compiles and validates the project from a fresh snapshot.
[Usage and limits](EDITOR.md#gogo-live-view) · [Revised evidence](evidence/HOT01_REFRESH_BOUNDARIES.md) · [Original production evidence](evidence/HOT01_PRODUCTION.md) · [Native feasibility](evidence/HOT01_NATIVE_FEASIBILITY.md)

## ADR-0034 — Native presentation attachment for application-positioned 2D content

[LAYOUT-02D #262](https://github.com/papercraftgames/Estragon/issues/262) supersedes the previous rule that application-positioned content retained all intervening Estragon clips. The nearest Entry2D owns the application reference and the maximum escape boundary. A positional `@` on either axis selects whole-subtree escape. The existing per-axis layout reference, intrinsic containment, affine placement and scroll compensation continue to follow authored layout ancestry.

An Entry hosts a bounded native presentation branch outside intervening Estragon clips and within its own retained viewport. A logical slot retains the authored parent frame, sibling order and visibility. The existing external host registry maps the presentation back to the same managed Node and coordinator. Native clip and GUI ancestry agree, and native GUI input can reach both a presented Button and a real LineEdit. Native `top_level` lost the outer clip in both tested engines, including GUI focus beyond that clip. A scoped host preserved it. Scene-authored and borrowed Nodes keep native ownership and topology when relocation would violate their contract.

[Authoring, scope and stacking](ABSOLUTE_POSITIONING.md#application-clip-boundaries--layout-02d-262) · [Native evidence](evidence/LAYOUT02D_CLIP_ESCAPE.md)

## ADR-0035 — Authored Gogo queries for SDK language workers

[SDK-DOGFOOD-01 #292](https://github.com/papercraftgames/Estragon/issues/292)
places authored reference identity and prepare rename in the native
compiler. Use the canonical hybrid parser tokens, lexical scopes and
source-only native resolver against an exact caller-owned source inventory.
Version 1 exposes UTF-32 authored ranges independently of the existing
UTF-16 diagnostic maps. A reference can resolve while dynamic access or an
incomplete inventory prevents exhaustive edits. Godot's public reflection
continues to provide native metadata. Editors own applying workspace edits,
undo, persistence and ordinary build validation.

The same SDK delivery keeps application-space affine preflight under the
native 2D transform contract. Node3D keeps Godot's Vector3 degree and radian
properties, including the shared baseline for tracked spread resets. Each
synchronous preflight can index live foreign sibling names once per parent.
That lookup expires with the preflight and each mount still validates its
desired description in context.

[Source query contract](SOURCE_QUERIES.md) · [Native evidence](evidence/SDK_DOGFOOD_01.md)

## ADR-0036 — Committed native leaf reuse and explicit export selections

[SDK-PRE-RELEASE-02 #294](https://github.com/papercraftgames/Estragon/issues/294)
allows the existing reconciler to reuse its committed normalization and
intrinsic validation of a bounded plain native leaf. Equality covers the
current mutable input and its occurrence slot. Parent constraints, native
names, adapter context, and actual parentage remain live. Authoritative
mount records own the snapshots and the existing commit and disposal
paths own their lifetimes. Reuse across arbitrary branches would require
proof of their wider dependency and native ownership contracts.
[Reactive runtime contract](CORE01_REACTIVITY.md#reuse-of-validated-native-leaves)

A selected Gogo application uses the native Godot **selected resources**
preset with the generated scripts, installed runtime and project assets
in its explicit selection. The tested text-resource preset keeps both
developer tools and unrelated scenes out of the PCK. The application
export follows the normal build/import pipeline and remains independent
of Estragon's addon ZIP and npm publication.
[Native export contract](SELECTED_SCENE_EXPORT.md)

## SDK-DOGFOOD-03 developer query boundaries

[#298](https://github.com/papercraftgames/Estragon/issues/298) uses the
existing compiler and reconciler as the authorities for two independently
versioned developer capabilities. The debug provenance query publishes
compact compiler sites at native commit, independent of native leaf reuse.
Its source digest identifies the text that actually produced a mounted
site, including across Live View revisions. The application rename query
extends the source-only binder with a revisioned managed inventory and a
bounded native-operation proof. Textual or dynamic rename guesses and
partial semantic edits remain separate product decisions. Existing open-world
references, local rename and caller-attested v1 retain their contracts.

## LANG-DIAG-01 live validation boundary

The editor SDK uses an exact source-only compiler frontend for typing
feedback on both supported engine baselines. On the audited pinned Godot
build, the existing emitter and source maps feed native static validation in
a bare private project. Admission covers the complete reachable Script
closure under the documented lexical and resource restrictions. Runtime
construction and actual-path build publication retain their existing entry
points. The capability explicitly reports stages that could not run and
preserves native messages without inventing authored locations.
[Shared live semantic diagnostics](SEMANTIC_DIAGNOSTICS.md)
