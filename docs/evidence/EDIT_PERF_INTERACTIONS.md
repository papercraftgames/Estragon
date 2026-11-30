# EDIT-PERF #245 — real editor interaction evidence

Base: owner-merged TEXT-01 PR246/main `1ec088c275a8a8691d22def882103e0a17248073`. [Editor contract and reproduction](../EDITOR_PERFORMANCE.md). [Raw evidence archive](../../tests/editor_performance/evidence/README.md). Owner review/merge remains pending.

The reported macOS beachball is **not certified fixed on macOS**. These results use only the approved official Linux4.0.4 and pinned4.7 engines.

## Measured cause and change

Baseline opt-in profiling found whole-document declarations and Script reads on caret hints, repeated layout parsing even without layouts, duplicate semantic work after edits, and saved-project compilation on tab changes. Actual native keys exposed another full paired-tag scan and automatic completion per ordinary key. The fix shares exact revision/dependency and lexical results, gates semantic hints and paired-tag work on relevant lexical context, caches metadata/layout scopes, coalesces edit feedback and automatic completion with the existing timer, and removes tab-triggered compilation. Explicit completion and save/Play remain authoritative. No separate compiler, LSP, worker, scheduler or feature removal.

## Measurements

All table timing cells are **median / p95 / maximum in milliseconds**, not averages. Warm phases have24 interactions; repeated completion has3 requests; native typing has5 processed input frames. Full per-phase distributions, counts, source hashes and cold/open results are in the linked JSON.

| Operation | Before4.7 | After4.7 | After4.0.4 |
|---|---:|---:|---:|
| Large click — addon hint | 7.976 / 9.121 / 332.279 | 0.236 / 0.295 / 0.547 | 0.295 / 0.373 / 0.373 |
| Large caret — addon hint | 7.284 / 10.059 / 10.294 | 0.255 / 0.368 / 0.404 | 0.291 / 0.384 / 0.387 |
| Large selection — addon hint | 0.427 / 7.804 / 8.628 | 0.231 / 0.288 / 0.292 | 0.270 / 0.350 / 0.356 |
| Explicit completion — addon callback | 181.849 / 196.056 / 196.056 | 0.808 / 21.530 / 21.530 | 1.064 / 79.574 / 79.574 |
| Burst feedback — addon analysis | 423.254 / 423.254 / 423.254 | 245.918 / 245.918 / 245.918 | 306.255 / 306.255 / 306.255 |
| Ordinary native keys — whole processed frame | 748.969 / 757.471 / 757.471 | 105.442 / 136.687 / 136.687 | 77.700 / 120.497 / 120.497 |

Processed-frame latency includes engine/event/rendering costs and must not be read as addon callback time. Earlier direct dispatch-only measurements missed deferred work; their raw values are retained but are not substituted for these native-key frame samples. Warm scrolling produces no semantic callbacks in the reference phases; ordinary GDScript has no Estragon service work.

Deterministic large-document counts:

| Work | Before | After4.7 | After4.0.4 |
|---|---:|---:|---:|
| Whole declarations during5 ordinary native keys | 5 | 0 | 0 |
| Whole paired-tag scans during5 ordinary native keys | not instrumented | 0 | 0 |
| Lexical lines scanned during5 ordinary native keys | 2525 | 5 | 5 |
| Saved Script reads during24 warm caret moves | 56 | 0 | 0 |
| Layout parses for3 unchanged completions | 3 | 0 | 0 |
| Builds on warm tab sequence | 1 | 0 | 0 |

The original profiler did not instrument paired-tag scans (that before count is unavailable, not zero); the baseline did record5 full declarations,5 layout parses and2525 scanned lexical lines for5 native keys. Baseline tab compilation took4541.303ms; the final warm tab sequence has zero builds. Baseline unchanged idle already had no repeated compilation. Both final runs pass all 72 recorded assertions, including deterministic freshness/lifecycle checks and immutable installed-byte verification.

Cold and changed-source costs remain visible. Final4.7 cold Large addon analysis maximum: 250.819ms; changed-source feedback maxima are in the table and native-typing-feedback records. The first explicit completion is included in the3-sample table, rather than discarded as warm-up. Initial cold4.0.4 generated-source validation is much slower than warm interaction; the complete editor-stage duration in results includes startup, all probes and lifecycle proof and is not a per-click latency. No guarantee is made for every large-document edit or all native frames below50ms. The target is met for warm addon-attributable interaction work in these fixtures; deferred/cold source analysis still exceeds50ms.

## Reproduction and exact evidence

Environment: Docker Linux on Intel Core i7-9750H2.60GHz,12 logical processors, X11/Xvfb, OpenGL compatibility llvmpipe LLVM15/Mesa22.3.6, `LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2`. Self-contained isolated editor/XDG settings; direct Yarn-installed addon, immutable package/file hashes and no-tools engine-child PATH. No user settings or supplied Assets changed.

The source-authored Counter and deterministic251-line,240-Text,13394-byte GGX fixture have matching before/after hashes: Counter `514f8f37ec64edfbc49c0d7a46d38b781189ce7a5f851e29618142a5c68d6caf`, Large `bd9ebe663b14fa49f95945c849269d04d3bc0d8014177c5f78862963e6d32bda`. Similarly sized ordinary `.gd` comments provide the native comparison. No GogoDemo was provided. The final project also pre-indexes a small Dep.gogo for the later unsaved-dependency proof; the before/after Counter and Large interaction source bytes are identical.

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-editor-performance.ts \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /evidence/issue245-ready-interactions
```

Baseline full interactions: same environment at82a96e7, `--baseline --engine 4.7=… --output /evidence/issue245-baseline-instrumented`. Native-frame reference: `--baseline --keys-only --reference-package /evidence/issue245-baseline-instrumented/packed/package-manifest.json --engine 4.7=… --output /evidence/issue245-native-frame-baseline`. Disabled attempts add `--baseline --disabled`. Full literal arguments/engine SHA256 are in provenance.

Relevant separate regressions used the same environment: `tools/check-core-reactivity.ts --ids-only --editor --engine 4.0.4=… --engine 4.7=… --output /evidence/issue245-core03-regression`; `tools/check-formatting.ts --engine 4.0.4=… --engine 4.7=… --output /evidence/issue245-final-formatting`. Both passed; final `bun install --frozen-lockfile` unchanged and `bun run check` passed typecheck and30 policy tests. UID audit:462 scripts/unique paired sidecars; no missing/duplicate UID. Raw archived logs preserve their engine whitespace.

## Source qualification and regression coverage

The final interaction collector installs exact committed `7ea774c` bytes; the production addon is identical to `b7f0c4a`. The baseline instrumented addon is `82a96e7`. The later native-frame baseline deliberately installs that preserved artifact through `--reference-package`; its newer driver identity and older payload identity are recorded separately, and every installed file is hashed. Counter and Large source hashes match across these before/after measurements. Evidence-only commits do not change the addon.

The existing CORE03 native/compiler/editor suite passed on both engines with immutable `60c821e` payload: frontend56, IDs49, real editor34, restart3 assertions per engine; native completion/imports/lookup/highlighting, paired edits/undo, native input/keyed/focus games, both Play gates including invalid-source rejection/rollback/repair, maps/UIDs and installed-byte checks. The formatting suite passed both engines with immutable `89bc8a4` payload: structural formatting, native menu/shortcuts/caret/selection/undo, indentation, ordinary/generated/multiple tabs, both Play gates, diagnostics/maps/UID/cache identity and restart. Package manifests, rather than later ambient gitHead metadata, identify the installed source. These regression payloads predate the final ordinary-key predicate/automatic-completion scheduling change; final exact interaction proof explicitly covers real ordinary keys, a real tag-name key, paired counterpart/one undo/redo, current completion, and diagnostic/dependency/lifecycle freshness. The initialized-empty-line lexical fix is covered by its final native assertion.

The performance fixture saves a smaller one-child GGX revision after all large-document interaction measurements, real paired-key edits and diagnostic revision checks, before dependency/lifecycle validation. It retains the same GGX imports and native composition dependencies. This checks the actual save boundary without treating cold compilation of240 GGX nodes as a UI-interaction measurement. Full current/main Play transactions and rollback are covered by the independent suites above. No runtime/widget/layout/Assets/release/workflow or dependency changes.

## Limitations and failed experiments

Linux/Xvfb is not a macOS reproduction. The user's exact Godot/hardware/document and macOS beachball remain unverified; no platform-specific fix is claimed. The similarly sized ordinary `.gd` fixture is a native-editor comparison. Addon-disabled4.7 control attempts crash with signal11/CowData index1/size0 after opening Counter, including with synthetic clicks removed and symbol lookup disabled. Their latency comparison is unavailable; no root cause is assigned from these failed controls.

Cold source-only syntax feedback and first semantic completion still run on the native main thread. They can exceed50ms after actual edits. Native reflection/resources/SceneTree work remains on the appropriate thread; no new worker/process/LSP/compiler/scheduler or feature removal. The report distinguishes this remaining cost, addon callbacks, immediate input dispatch and whole processed-frame latency. Warm latency is not a universal document-size guarantee.

Failed/interrupted attempts remain in the archive with their actual status: initial const-Resource profiler/rectangle fixture errors, an empty-counter invalid baseline, the synthetic Ctrl-W close fixture failure, disabled native crashes, timing launches stopped to isolate concurrent renderer load, the original120s formatting timeout, and the `b7f0c4a`4.0.4 run stopped after544.67s during the redundant large-document save stage (all earlier recorded checks passed). Its native stack samples do not establish a root cause. The `eca4ea3` attempt was also stopped during repeated large-document native validation after its interaction/key/diagnostic probes passed. A subsequent smaller lifecycle attempt exposed a fixture navigation race: its non-null-editor check returned Large instead of the new Dep tab. A focused captured reproduction proved `dep` and Large were the same buffer; standalone unsaved-dependency completion passed. The helper now retries and authenticates the full native resource/tab path, and the final dependency is indexed at initial import. These attempts remain failed/incomplete evidence, not cache-correctness passes. A subsequent focused lifecycle sequence saving GGX to plain Node2D exposed a separate Element Script path-loss failure on4.0.4. The exact failure reproduces with preserved pre-fix82a96e7 payload; Counter source stays intact while the preloaded Element Script path becomes empty. This is queued as [#247](https://github.com/papercraftgames/Estragon/issues/247), with native cache cause unresolved. The final lifecycle fixture retains a one-child GGX composition and its imports; it does not certify removing all GGX dependencies. The final collector separates those measurements from subsequent small-source dependency/lifecycle/save checks; it does not bypass production validation. The formatting editor bound alone was aligned to existing360s opt-in editor collectors; the corrected formatting run passed independently. No routine CI or diagnostic guards were weakened.

Manual interactive smoke, macOS, other platforms/minors, OS IME/assistive technology, external GogoDemo, physical-key acceptance and full release certification/publication were not run. The owner-accepted never-associated hidden-tab limitation remains unchanged. PR status is **In review** until the owner merges.
