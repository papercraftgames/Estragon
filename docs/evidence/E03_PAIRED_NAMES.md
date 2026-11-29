# E03 #238 — bidirectional paired GGX names

Review-ready implementation; owner merge pending. Base main/owner-merged PR239 `105f4187ab3faebe42b795ebfa1cc2efd2ef16fa`. Full acceptance source: `c9cd1188d2bf3164418921872bab78757427a36a`; final implementation/fixtures: `d59b0cf6982915b9b7228dc0ba8b54bb599c4f0c`. Later delivery commits record evidence/documentation only. Live issue/sole PR owns review head/CI. No merge/publication authorization.

## Exact command and provenance

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-layouts.ts \
  --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/issue238-reviewed
```

A new absolute output directory is required. This extends the existing EL02/E03 fixtures and collector, without a new suite, dependency, external compiler or workflow. One identical reproducible development Yarn tarball is installed directly in node_modules; no package copying/symlinking/ignoring. The collector uses isolated native editor settings, Xvfb/software Mesa, exact source identity, installed-byte and canonical-UID audits, repaired actual-source/generated-map hash checks, expected-diagnostic guards and fresh editor restart. Source/fixture mutations fail closed. This is local editor acceptance, separate from publish-only release behavior and bounded routine CI.

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Implementation and proof boundaries

The shared tolerant lexical context supplies structural pairs, including a stack for pending headers containing expression islands. Component names use the compiler's actual name reader/prefix rules. One editor-owned pre-edit pair survives partial/empty names. Precise native span edits preserve all other source bytes and adjust the active caret when its partner precedes it. Synchronous complex operations group paired edits; contiguous typing remains one logical rename. Undo/redo only replays native history. The existing completion transaction uses the final catalog/project import alias on either side of an identifiable pair; #237 preset/import distinctions remain tested.

Only authenticated active editable single-caret Gogo buffers participate. Structural edits, unmatched/preexisting mismatched/self-closing tags, comments/strings/comparisons and ambiguous multicaret operations receive normal native editing. Requests/cancellation, caret movement, programmatic replacement, formatting, save/Play and diagnostics never mirror names. The compiler still rejects genuine mismatches. Ordinary `.gd` tabs remain outside the service.

For context-menu paste/cut the service wraps only the CodeEdit's native `id_pressed` Callable, calls that original native operation inside the same synchronous transaction, and restores its exact Callable/flags on detach. Godot's public Window input signal runs after PopupMenu's own handler, so a later listener cannot safely wrap that operation. The implementation uses public signal/edit APIs and no deferred `text_changed` mirror. Real disable/reenable tests verify owned callbacks/bridge removal and reauthentication. The new script UID was generated with Godot ResourceUID and is committed as that script's canonical identity.

## Development findings

First installed4.7 editor127/restart7 PASS at955065c established native typing/paste/empty-name/alias-completion/undo/caret/current+main Play behavior. A later full attempt at46a4b23 passed frontend104/runtime30 then was deliberately stopped before editor testing to fix a test accessing a service that addon disable immediately frees. Extended4.7 editor160 at8dacb3f passed context-menu/closing completion/nested/layout/expression/multiline/multicaret/non-Gogo/disable/reenable but failed two deletion expectations that globally replaced `Node2D` in the extends header as well as the tags. Actual edits correctly preserved the header. Those expectations now replace only the two tags; that development run remains FAILED, not final evidence. Exact name-prefix validation and the paired-name capture were added before final freezing.4.0.4 native development probes verified parser preloads, structural pairs and the original menu connection identity.

Manual interactive smoke: **UNTESTED**. Other platforms/minors, OS IME composition and assistive technology: **UNTESTED**. Native automated editor/input and graphics proof is separate from manual smoke; no physical-keypress requirement. Existing hidden never-associated-tab highlighter limitation remains accepted.4.0 optional isolated preflight/link introspection remains unavailable/BLOCKED; mandatory actual-path validation/rollback is preserved. Existing E03 native4.0 class-removal identity loss (#123) remains reported, not fixed by this task. No project-wide symbol rename, missing-tag synthesis, compiler/runtime semantics redesign, external GogoDemo edits, dependency/workflow changes, release/tag/publication or merge.

## Final active-tab audit

The full paired run above passed frontend106/runtime30/E03 probe33/editor161/restart7 independently on both engines, all20 recorded stages, in635.67s. Final audit then added an explicit current-authenticated-tab check to completion acceptance plus a negative test invoking a real cached candidate after switching to ordinary `.gd`. Only four production lines in `language_services.gd` and the editor fixture changed after the full run; completion/lexical/tag-span helpers, compiler/runtime and all UIDs remained byte-identical.

A final focused paired editor run validates that final source instead of repeating unchanged frontend/runtime checks:

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-layouts.ts \
  --editor-only \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/issue238-final-editor
```

Final implementation/fixture source: `d59b0cf6982915b9b7228dc0ba8b54bb599c4f0c`. Later delivery commits contain evidence/docs only. This mode still performs real direct-Yarn packaging/build/import, all native editor/current+main Play and rollback/repair assertions, fresh restart, source/map/UID and exact installed-byte checks on each approved engine. Full and final runs have separate exact manifests, logs and provenance; they are not combined into a fictitious single full run of the final source.

## Recorded results

Both approved engines PASS. Full run:20 stages,635.67s. Final focused run:14 stages,575.78s, same final tarball SHA256 `37c31e3aac09d479b175fa9ace01f687d50fc0c74d8bc99dfba6dcedbb03a565`,104 unchanged canonical addon UIDs. [Source qualification](../../tests/layouts/paired_evidence/source-qualification.json) proves all payload files except the four-line language_services guard are byte-identical between runs.

| Check (independently on each engine) | Assertions | Qualified source |
| --- | ---: | --- |
| Frontend including22 #238 structural/name checks and15 #237 regressions | 106 | c9cd118 |
| Native runtime/layout/input | 30 | c9cd118 |
| Existing E03 probe | 33 | c9cd118 |
| Native editor/paired names/imports/lifecycle/current+main Play | 161 | c9cd118 |
| Final editor including actual cached inactive-tab rejection | 163 | d59b0cf |
| Fresh editor restart/main Play | 7 | both sources |

Final editor/restart times:4.0.4 297.11/85.30s;4.7 111.26/26.25s. Exact final expected diagnostics:8 rejected editor build callbacks, typed native return errors2 on4.0.4 /4 on4.7 (with4 mapped on4.7); restart0. The full runtime intentionally emits one bracketed mapped invalid-style rejection. No unexpected final errors. These opt-in local timings do not change routine CI.

`bun install --frozen-lockfile` and `bun run check` PASS (tsc+30 policies).449 tracked GDScript UIDs unique and paired;diff audit clean. Exact installed bytes/UIDs, canonical gallery/Header/Library UIDs and actual source/generated-map hashes pass after repairs/restarts. Inspected final native paired-name capture on [4.7](../../tests/layouts/paired_evidence/final-editor/4.7/issue238-paired-name.png) and final rendered [4.0.4 gallery](../../tests/layouts/paired_evidence/final-editor/4.0.4/layout-game-640.png), as well as full-run4.0 paired-name/wide gallery captures.

[Full4.0.4 results](../../tests/layouts/paired_evidence/full/4.0.4/results.json), [full4.7 results](../../tests/layouts/paired_evidence/full/4.7/results.json), [final4.0.4 results](../../tests/layouts/paired_evidence/final-editor/4.0.4/results.json), [final4.7 results](../../tests/layouts/paired_evidence/final-editor/4.7/results.json), [final package manifest](../../tests/layouts/paired_evidence/final-editor/package-manifest.json), [artifact hashes](../../tests/layouts/paired_evidence/files-manifest.json).
