# E03 regression #237 — preset names and component imports

Review-ready fix; owner merge pending. Base owner-merged PR236/main `93055c21a7150a49a819df360b8c3ee4d25b95a1`. Frozen production, fixtures and collector: `b4cac0a5daa98f6e4088843b115eb123a9cdce7e`. Later commits record documentation/evidence only. Live issue/sole PR records review head and required CI. No merge/publication authorization.

## Exact reproduction

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-layouts.ts \
  --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/issue237-accepted
```

New absolute output directory required. Existing EL02 collector/fixtures and E03 probe; no new suite, dependency, workflow or release test. Both consumers use a single reproducible development tarball, installed directly using Yarn in node_modules without copying/symlinking/ignoring the package. Native Godot runs under Xvfb/software Mesa with isolated settings and no external Gogo compiler. Frozen-source, installed-byte, generated-map and canonical-UID checks fail closed. Exact logs, provenance, hashes and native captures are under [import evidence](../../tests/layouts/import_evidence/).

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Regression coverage

Catalog and project choices reuse only genuine unshadowed lexical imports and reserve visible preset names. Combined preset type/property lookup remains intact. Cached acceptance and Add Missing Imports rebuild the clean import context; declaration tags and visible preset uses are skipped. Existing Imports.plan performs bounded edits, preserving native Button choice and generated-directory-relative paths.

Pure completion cases cover Top/Content, real Box alias reuse, preset Box collision, local/preset shadowing, Grid-backed root, project component imports, cached/fresh Add Missing, preset tags/properties. Real associated native CodeEdit requests and selects actual candidates, checks exact inserted tags/preloads, cancels without edits, preserves each authored preset AST span, undoes tag+import together, redoes exact bytes and compiles accepted source. The actual Tools action runs before/after prior completion on the same buffer; real gallery source repaired by Box acceptance proceeds through current/main Play and fresh editor restart, including retained nodes/native input and rendered captures at two sizes.

## Final paired results

Both approved engines PASS all10 recorded stages each (20 total), one clean frozen source and identical tarball SHA256 `2f735959ae2867a5e3c39b52a67756a40e97fcc669ae2dece1e7219d5891eba9`,103 unchanged canonical addon UIDs. Whole paired local command:522.33 seconds.

| Checks, independently on each engine | Assertions |
| --- | ---: |
| EL02 frontend including15 import regressions | 84 |
| Native EL02 runtime/input/layout | 30 |
| Existing E03 probe | 33 |
| Actual associated CodeEdit/editor/Tools/current+main Play | 98 |
| Fresh native editor restart/main Play | 7 |

Editor/restart times:4.0.4 223.02/85.46s;4.7 71.06/25.83s. The opt-in local native proof is separate from routine CI. Exact expected diagnostics per engine: one mapped invalid-style runtime rejection;8 editor build-callback rejections with typed return-error checks (4.0.4:2 native;4.7:4 native+4 mapped); restart0. No unexpected final errors.4.0.4 optional isolated preflight/link introspection remains unavailable/BLOCKED; mandatory actual-path validation and rollback pass. Existing E03 native class-removal probe still reports4.0.4 identity loss (#123), preserved as a known limitation, not a new passing claim.

`bun install --frozen-lockfile` and `bun run check` PASS (tsc+30 policies);448 tracked GDScript UIDs unique and paired;diff audit clean. Installed payload hashes/maps/UIDs remain exact through repair/restart. Inspected actual Box popup captures on [4.0.4](../../tests/layouts/import_evidence/4.0.4/issue237-box-popup.png) and [4.7](../../tests/layouts/import_evidence/4.7/issue237-box-popup.png), and rendered gallery captures on4.0.4 wide/4.7 narrow. [4.0.4 results](../../tests/layouts/import_evidence/4.0.4/results.json), [4.7 results](../../tests/layouts/import_evidence/4.7/results.json), [package manifest](../../tests/layouts/import_evidence/package-manifest.json), [file hashes](../../tests/layouts/import_evidence/files-manifest.json).

## Development findings and limits

Baseline4.0.4 offered `Box (as Top)` with insert/import alias Top. The fixed repro offers actual Box/alias Box. The first installed4.7 attempt failed one project fixture while passing the Box/Grid/editor/Play checks: addon-derived Header was absent from source-only candidate discovery. That partial run is not counted as acceptance. A minimal temporary authored Node2D `ImportCard.gogo` now exercises the same generic project-candidate/preset collision through actual CodeEdit; no resolver/compiler behavior or external demo was changed. Focused corrected4.7 editor97/restart7 passed before the final paired run (final fixture also records a popup capture).

The first paired attempt stopped after frontend84 passed on4.0.4 because the preexisting EL02 synchronous pointer helper missed the controlled Toggle. That run remains FAILED. The existing runtime/game helpers now use native Input motion/press/release with frames between events, matching current native UI fixtures; no product input change or assertion weakening. Focused4.0.4 frontend84/runtime30/E03 probe33 then passed before final paired acceptance.

Further4.0.4 development attempts hit the old15s readiness/filesystem/game observation windows. The real Box, alias/collision, project, Tools, undo/redo and compile assertions all passed, but those runs remain FAILED. Aligned existing EL02 observation bounds with current native fixtures:120s addon startup,60s other observations and480s opt-in editor stage. Routine CI and all assertions/error checks are unchanged.

Manual interactive Godot smoke: **UNTESTED**. Other platforms/minors: **UNTESTED**. Actual native automated editor/game/graphics proof is distinct from manual smoke. No physical keypress requirement. Existing hidden never-associated-tab highlighter limitation remains accepted. No compiler/runtime/layout redesign, background rewriting, new import grammar, external GogoDemo edit, release/tag/publication or merge.
