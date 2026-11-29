# CORE-03 #243 — typed native component IDs and render_complete

Review-ready implementation, owner merge pending. Production addon freeze `21a8978`; final paired consumer/gallery/fixtures freeze `7c5bdc2991d3c6eabab2755b58ce7a31084385af`. Later delivery commits contain evidence/documentation only. Base owner-merged PR242/main `7423b5d3f226b6cf028dd3f2f1efaaae0dca8cb6`. The live issue/sole PR records final review head, source qualification and required CI. No merge/publication authorization.

## Contract

[Named native component contract](../COMPONENT_IDS.md). A quoted literal GGX ID declares non-exported/non-bindable nullable storage of the actual resolved native class, Script/preset or Gogo component type. It never becomes a native property, name, key or metadata entry. The existing descriptor carries weak lexical provenance; normalized/preflight ownership/type validation precedes edits. Actual Mounted preorder selects the last currently live occurrence even on keyed retained reorders without allocation. Publication follows the whole native commit/projection/layout registration and precedes the native zero-argument render_complete signal. Cached/discarded evaluation, failure, idle and teardown do not signal or publish successful output. Native exit/free/suspend/reentry uses event-driven cleanup; no polling, ref API, wrapper, second tree or scheduler.

The shared source-only declaration analysis feeds the bounded existing editor index. Unqualified/self typed members, method/property/signal assistance, authored lookup and render_complete work before save/build. Reserved id completion and an actual native id property's spread escape have distinct visible labels/hints, actual insertion/caret selection and one-operation undo/redo. Native spreads retain normal validation/order/reset semantics. Parent IDs identify child hosts; each child's own ID publication/signal is an independent barrier. Foreign-owner ID descriptions reject before edits.

## Exact reproduction

Approved Linux engines only, isolated self-contained settings/XDG, Xvfb/software Mesa. No changes to user preferences or enabled plugins in the checkout. New absolute output directories required. Existing collectors are extended/reused; no dependency/workflow/CI/release gate changes.

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-core-reactivity.ts --ids-only --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /tmp/issue243-ready-feature

docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-data.ts \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /tmp/issue243-data-regression

docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-edges.ts \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /tmp/issue243-layout-regression
```

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Development findings

The strict installed disk/cache guard caught ResourceSaver rewriting an in-memory inheritance test Script. The fixture writes exact compiler output; the production guard remains intact. Real CodeEdit acceptance caught a malformed duplicate probe and its timing; the fixture now uses a valid parent container and waits for analysis. Existing bounded game/editor timeouts were aligned with the current edges harness (60-second game readiness/360-second editor); failure still rejects on marker/exit/error/timeout.

The required initial completion handler's direct get_focus_control().grab_focus() exposed native focus acquisition reentrancy: an endpoint synchronously released inside focus_entered before layout, repeatedly reentering Godot focus until a segfault. Input/button/value endpoints now request the existing Focus.refresh validation instead of synchronously releasing during that transition. The existing registry still checks clipping/disabled geometry and releases invalid focus after the transition. No authored deferred-call workaround, added scheduler or geometry/frame guarantee. The actual graphics probe subsequently passed initial native initialization and later native focus/keyed/reorder/removal/two-way/conditional/idle behavior; both-version native focus/input/value regressions qualify the change.

Baseline 4.0 lacks type_string(), so the portable existing type-name map is reused. Dictionary reserved-key and dictionary-ternary syntax were corrected for 4.0. String.is_valid_identifier() rejects Unicode names native GDScript accepts on 4.0; ID grammar now uses the existing shared Unicode lexer, with native reload proof on both engines. Initial partial/failed development runs remain explicit, never counted as completed final acceptance.

Canonical generated composition outputs/maps were rebuilt natively in a copied canonical-path project, using bounded gallery roots plus explicit dependency sources to avoid existing cross-gallery Header ambiguities. Only composition consumers and the new Named gallery were copied back, preserving canonical UIDs. Historical evidence/maps outside the changed slice are not claimed freshly regenerated. All 453 tracked GDScript UIDs are paired and unique; all 62 changed canonical maps match actual authored and generated bytes.

## Limits

Manual interactive Godot smoke: **UNTESTED**. Other platforms/minors, actual OS IME and assistive technology: **UNTESTED**. Automated actual native input/render/editor proof is separate from manual smoke; no physical-keypress requirement. 4.0 optional isolated preflight/symlink introspection is BLOCKED; mandatory transactional actual-path validation/rollback remains tested. Existing hidden never-associated highlighter and older-engine native-class removal limitations are not claimed fixed. No external GogoDemo, release tag/publish/npm action or merge.

## Final paired feature result

Final fresh paired feature run **PASS**, exit0, 600.55 s. Each engine passes compiler/source-editor 56, native IDs 49, editor 34 and fresh restart 3. Result sets include PASS install/build/import and final immutable package audits, not just assertion markers. Editor/restart times: 4.0.4 279.77/89.61 s; 4.7 92.12/38.04 s. These are opt-in local acceptance durations, separate from the unchanged <=60-second routine CI budget.

One immutable direct-Yarn tarball for both engines: SHA256 `a6ae493e6919e7190090cc4dc59acc6f5b29b156194069a74c93d9d541f9c457`, 105 canonical addon UIDs. All 219 production files match their frozen Git blobs; package file hashes also match those blobs. After both Play repairs/restart, exact installed bytes/UIDs remain unchanged, Core and imported Leaf/Model/Base/Derived/Named authored text/generated hashes and canonical generated UIDs agree. [Package manifest](../../tests/core_reactivity/id_evidence/package-manifest.json), [4.0.4 results](../../tests/core_reactivity/id_evidence/feature-4.0.4/results.json), [4.7 results](../../tests/core_reactivity/id_evidence/feature-4.7/results.json), [paired output](../../tests/core_reactivity/id_evidence/paired-feature.log), [artifact hashes](../../tests/core_reactivity/id_evidence/files-manifest.json).

The 56-case compiler/source-editor slice includes helpers/closures/unused declarations and forward uses, actual nullable native/Script/preset/project-Gogo types and hygienic imports, mapped declarations, malformed literals/expressions/shorthand/duplicates, owned/import/inherited/native constant/generated metadata/static-scope collisions, no-ID signal generation, actual native id spread independence, code-only data preservation, source-only typed lookup/completion, immediate collision hints, Unicode grammar/completion and prior CORE01 native semantic checks.

Native49 covers pre-mount/outside/discarded/cache behavior, repeated keyed/unkeyed preorder winners, reorder/removal/addition without redundant allocation, retained successful completion even unchanged, owned-slot restoration, actual native id values/names/metadata/scene owner separation, transactional rejection/repair, conservative foreign-owner rejection, conditional clearing/restoration, handler state coalescing, native free repair, suspend/reentry/instance isolation/disposal, inherited effective view and native signal, pack/reload, nested independent commit barriers, no-ID commits/idle and protected generated storage versus a real writable native id property. Exactly two authored runtime rejections are bracketed/count-checked; no unexpected errors.

Real CodeEdit34 proves typed unsaved IDs, actual native symbol_lookup dispatch to the authored attribute, visible reserved/native-property alternatives and supported hint, selected spread insertion/editable value/one undo+redo, generated signal completion, malformed declaration diagnostics, paired tag rename/undo+redo preserving IDs, actual preset versus component import/noncolliding alias and atomic undo+redo. Both current/main Play paths reject invalid unsaved native property and native argument types, retain prior code/maps/UID/timestamps/cached Script, then save repaired source and run the actual native game. Each launch strictly checks Core edits2/value 2/identity/observed/static behavior plus all nine named gallery checks: first committed native initialization, keyed reorder, last-item focus, input focus, two-way native edit, empty list null, restoration, conditional removal/restoration and idle. Restart3 repeats real scene import/main game/transient ownership.

Expected frontend diagnostics: exactly two bracketed native argument-type errors. Expected editor diagnostics: four build callback rejections; precisely bounded/mapped native argument errors from actual-path validation; restart has none. 4.0's native argument fallback may report authored1:1 when exact native column metadata is unavailable. The exact filters, source diagnostics, marker/exit/timeout results and raw logs are preserved.

## Qualified regressions and source boundaries

| Proof | Source and result |
| --- | --- |
| CORE01 full 4.7 | `21a89781cc3819985019238bd15f59bbaf59481d`: frontend 56/runtime 11/integration 65/IDs 49 PASS, full direct-Yarn installed-byte audits. Production addon bytes equal final feature package; later 7c5bdc2 changes only gallery/fixtures/docs. [Results](../../tests/core_reactivity/id_evidence/core-4.7/results.json), [manifest](../../tests/core_reactivity/id_evidence/core47-package-manifest.json). |
| CORE01 full 4.0 prefix | `434337878efb6099503328643d8f359e3f46e866`: frontend 55/runtime 11/integration 65/IDs 45/import PASS. That invocation subsequently **FAILS editor readiness at its old15 s bound**; it is not presented as an overall pass. Final paired feature proof above covers later compiler/ID/editor guards with 120 s readiness. Later production changes add native-id ownership protection and Unicode/editor assistance; the cache/scheduler/key reconciliation algorithm is unchanged. [Raw prefix/failure](../../tests/core_reactivity/id_evidence/core-prefix-4.0.4/results.json), [manifest](../../tests/core_reactivity/id_evidence/core404-package-manifest.json). |
| CORE02 both engines | `c4fd448f695f6d045bf9838e1fb174712218d2de`:5 stages each PASS, frontend 23/runtime 40/native 6; direct native edits, upward notifications/hydration, keyed identity/focus and installed maps/bytes. [4.0.4](../../tests/core_reactivity/id_evidence/data-4.0.4/results.json), [4.7](../../tests/core_reactivity/id_evidence/data-4.7/results.json). |
| Geometry/layout/control both engines | Samec4fd448:25 stages each PASS, edges math 191/frontend 17/native 59/game 25/transactions 22; #233 math 69/frontend 15/native 26/game 20/transactions 42; Wrap/Grid 95, L12 math 36/native 34, alignment 35, allocated-layout59, scrollbar 44, value 79/wheel3/geometry8, radio 65/input 52/checkbox 27/focus 42. [4.0.4](../../tests/core_reactivity/id_evidence/layout-4.0.4/summary.json), [4.7](../../tests/core_reactivity/id_evidence/layout-4.7/summary.json). |

The two regression collectors qualify the unchanged native focus-transition correction and existing data/layout/input behavior before the final scoped ID guards; they are not claimed rerun at final gallery-only 7c5bdc2. Their individual immutable package manifests record distinct tar digests/source heads. Both versions within each collector use its one exact tarball. No old failure or stale evidence is relabeled. Later final feature and full 4.7 runs cover current ID-specific production deltas.

Exact additional full 4.7 command: same Linux/Xvfb/Yarn environment, `tools/check-core-reactivity.ts --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /tmp/issue243-final-core47`. Earlier full 4.0 prefix command: same environment, `tools/check-core-reactivity.ts --editor --engine 4.0.4=... --engine 4.7=... --output /tmp/issue243-review-proof`; it stops at the explicitly recorded4.0 editor readiness failure. Complete command arrays/engine hashes are in the linked provenance/results files.

Development also found a synthetic event assumption: simultaneous Viewport.push_input press/release missed three4.0 pointer assertions. Using the current input/edges fixtures' native Input.parse_input_event with separate settled frames preserves actual event assertions and passes full 65. Native focus depends on visibility/geometry, so a prior resize/hide can release the initial early focus attempt despite correct members/commit. The issue expressly excludes settled geometry: first completion now strictly proves immediate native Control initialization, while later actual focus actions remain mandatory. Individual nine-step game diagnostics preserve that distinction. The preset/import probe now checks the selected noncolliding alias (including the correct free canonical EstragonBox), rather than assuming a particular numeric suffix. [Development records](../../tests/core_reactivity/id_evidence/development/).

## Captures and final audits

Inspected final native gallery [4.0.4](../../tests/core_reactivity/id_evidence/feature-4.0.4/core03-named-components.png) and [4.7](../../tests/core_reactivity/id_evidence/feature-4.7/core03-named-components.png): readable title/detail text, actual edited input, restored keyed items and native focus ring. Inspected real CodeEdit popup/hint captures [4.0.4](../../tests/core_reactivity/id_evidence/feature-4.0.4/core03-id-completion.png) and [4.7](../../tests/core_reactivity/id_evidence/feature-4.7/core03-id-completion.png): both distinct completion choices and the ordinary spread explanation are immediately visible. Native CodeEdit retains its own viewport clipping/scroll; no invented hover API or postprocessed screenshot is used. Numeric/asserted native interactions substantiate the images.

`bun install --frozen-lockfile` and `bun run check` PASS (TypeScript+30 policy tests). All 453 tracked scripts have unique paired UIDs; all 62 changed canonical maps match authored/generated bytes. All 219 production files and the final package hashes match frozen Git blobs. `git diff --check` clean. The live PR records independent required CI and measured routine execution/queue separately; no dispatch, rerun, label-based expansion, workflow or publish-only release change.
