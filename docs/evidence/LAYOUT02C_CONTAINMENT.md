# LAYOUT-02C #241 — local intrinsic containment in every 2D policy

Review-ready implementation; owner merge pending. Base main/owner-merged PR240 `58ffaeaa56737878001f01c90f1647f96eb42193`. Frozen core/compiler consumers/fixtures: `c7953cb920e61b8787be6e451b045f8b9dd6102b`. Later delivery commits record documentation/evidence only. Live issue/sole PR owns review head and independent required CI. No merge/publication authorization.

## Exact reproduction

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-edges.ts \
  --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/issue241-reviewed
```

Use a new absolute output directory. Existing edges/geometry/layout/UI fixtures and collector are extended/reused, without a new suite, dependency, workflow or release-time gate. One immutable reproducible development tarball is installed directly using Yarn in node_modules; no addon copying/symlinking/ignoring. Official Linux engines run with isolated self-contained editor settings, Xvfb/software Mesa and no external end-user compiler. Exact source freeze, installed bytes/UIDs, actual authored/generated-map hashes, expected error counts, marker/exit/timeout and fresh restart checks fail closed.

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Contract and implementation

[Current contract](../ABSOLUTE_POSITIONING.md#intrinsic-containment-of-local-geometry--layout-02c-241) supersedes blanket local-positioned exclusion for Box/Entry/HBox/VBox/row/column/Wrap/Grid. Positional @ alone excludes its own axis; scalar @ dimensions/margins retain intrinsic and flow participation. Existing slot/gap/line/track algorithms and dimension budgets are unchanged. Local bounds are merged by maximum with policy flow measure, before own insets; track/unbreakable floors preserve them too.

The shared core captures independently constrained child preference, active start/end lengths and margins before final percentage/paired references. Unavailable pair references leave allocation unavailable during this first measure. Independent Grid cell authority may constrain preferred size/cross measurement without modifying tracks. Transparent hosts expose root preference rather than old forwarded allocation. The final content pass still resolves dependent lengths once and preserves explicit overflow; parent-derived allocation cannot become another intrinsic floor. Existing cache invalidation now includes resolved start/end changes. No new public API, scheduler, solver, polling, transform authority or 3D behavior is added.

The minimal repository Edges gallery Natural has width100% and omitted height, a natural80×30 trailing Button, and a four-edge Box around80×30 Rect content. It measures50 high, then40 when content is removed,20 when only bottom becomes app-positioned, and50 on restoration. Native identities/focus remain retained and settled counters stay idle. Canonical generated GD/map were rebuilt in an isolated canonical-path project with existing UIDs; direct-install generated paths were not copied into source.

## Development evidence and limits

Merged-source4.0.4 baseline failed requested180×80/100×40/110×50 and all-policy240 containment examples. Focused corrected math191 and #233 math69 passed4.0.4. First native development run found stored auto edges (-1) being accidentally counted as negative insets; the bound formula now checks authored edge authority. Corrected native59 and actual game25 passed4.7. Fixed-track and constrained Wrap cases distinguish independent constraints from parent-derived allocation, without changing track sizes. Only intentionally superseded natural-size expectations changed (edges2, geometry3); historical logs/reports remain untouched. Durable checkpoints are on issue241.

Manual interactive Godot smoke: **UNTESTED**. Other platforms/minors, OS IME and assistive technology: **UNTESTED**. Native automated geometry/render/input/editor proof is separate from manual smoke. No physical-keypress requirement.4.0 optional isolated preflight remains unavailable; mandatory actual-path validation and rollback are covered by the native editor tests. Existing hidden highlighter and native class-removal limitations are not claimed fixed. No external GogoDemo, new dependency/workflow, publication/tag/npm release or merge.

## Collected native results

The initial invocation was interrupted by a Docker/host shutdown after4.0.4 editor24 passed. Its stored stage results and isolated project were preserved. The continuation adapter (archived with this evidence) skips only recorded PASS stages, runs the missing4.0.4 restart8 and final source/package/map/UID audits, then runs the complete4.7 acceptance against the same frozen tarball. The first adapter attempt exposed a temporary TypeScript block-scope mistake after restart passed; no native stage failed and no production/fixture changes occurred. A subsequent attempt found the aged host input engine files absent. Restored the approved inputs from container copies with exactly matching manifest SHA256, without launching another version. Final adapter invocation retains all completed stages and unchanged source head; this is a recovered collection, not an uninterrupted invocation or repeated full-suite run.

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types /evidence/issue241-resume.ts \
  --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/issue241-resume-invocation
```

The adapter parses a new invocation directory, then explicitly resumes `/tmp/issue241-reviewed`. Normal fresh reproduction uses the unchanged repository collector and a new output directory as above.

Tarball SHA256 `add251e31d48ec69f22026df2ea4c0c194b89ba558f093e4fd1557c3cfa9cc78`,104 unique canonical addon UIDs. Both engines' installed files, stable Edges/Badge generated UIDs and source/generated-map hashes are checked after actual-path editor repair/restart.

| Acceptance on each approved Linux engine | Assertions |
| --- | ---: |
| Containment/edges pure math, both axes/all policies and bounded references | 191 |
| Compiler literal/invalid edge grammar and mapped diagnostics | 17 |
| Native geometry, intrinsic changes, all policies, pointer/focus/identity and idle | 59 |
| Authored gallery actual rendering/input/resize/scroll plus natural-height reproduction | 25 |
| Atomic reactive description transactions and retained invalid trees | 22 |
| Isolated editor current/main unsaved source, invalid rollback, repair, Inspector/storage and completion | 24 |
| Fresh editor restart and actual main game | 8 |

Relevant regressions: #233 math69/frontend15/native26/game20/transactions42; Wrap/Grid math95, L12 math36/native34, alignment35, LAYOUT01 native59, U04 native44, Select/numeric79/wheel3/geometry8, Radio65, Input52, Checkbox27, focus42. Exact expected errors remain edge native2/transactions11, #233 native3/transactions14, editor4/restart0. No unexpected errors are accepted. The new tests add86 pure,35 native and9 actual-game assertions; the gallery reuses the existing editor game probe.

Final `bun install --frozen-lockfile` and `bun run check` PASS (TypeScript and30 policy tests). All449 tracked GDScript scripts have paired unique UIDs. Canonical Edges generated hash/source map matches authored source. `git diff --check` clean. Independent normal required PR CI and its actual <=60-second routine timing are recorded on the live PR after delivery; no workflow dispatch/rerun or release gate is added.

Final recovered collection: **LAYOUT02B_ACCEPTANCE_OK — PASS28 stages on each engine**. The continuation completed in216.40s, excluding retained prior stages. [4.0.4 summary](../../tests/edges/containment_evidence/4.0.4/summary.json), [4.7 summary](../../tests/edges/containment_evidence/4.7/summary.json), [immutable package manifest](../../tests/edges/containment_evidence/package-manifest.json), [continuation output](../../tests/edges/containment_evidence/continuation.log), [archived TypeScript adapter](../../tests/edges/containment_evidence/resume-collector.ts.txt), [artifact hashes](../../tests/edges/containment_evidence/files-manifest.json). The adapter is archived as text, not an additional supported test runner. To reproduce its recovery path, restore the saved sandbox/results and copy it to the command's temporary `.ts` path; ordinary fresh verification uses `tools/check-edges.ts`.

Inspected actual captures for both versions: [4.0.4 natural containment](../../tests/edges/containment_evidence/4.0.4/edges-containment.png), [wide](../../tests/edges/containment_evidence/4.0.4/edges-wide.png), [resized/scrolled](../../tests/edges/containment_evidence/4.0.4/edges-resized.png); [4.7 natural containment](../../tests/edges/containment_evidence/4.7/edges-containment.png), [wide](../../tests/edges/containment_evidence/4.7/edges-wide.png), [resized/scrolled](../../tests/edges/containment_evidence/4.7/edges-resized.png). The pale green auto-height parent visibly encloses the green intrinsic content and trailing native Button. Focus rings, clipped scrolling content, paired panel and bottom/right application Help remain correct at both window sizes. Numeric geometry and dispatched native pointer/focus checks substantiate these captures.
