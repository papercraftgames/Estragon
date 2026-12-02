# EDITOR-247 — Element Script identity after complete GGX removal

[#247](https://github.com/papercraftgames/Estragon/issues/247) corrects shipped compiler/editor lifecycle. Base: owner-merged PR253/main `d22c728132b58557e2d7bd5cbd1ba683f3358a78`. Only `compiler/emitter.gd` changes in production. No new compiler/runtime, native cache takeover, path repair, alias relaxation or scheduler.

## Reproduction and cause

The baseline real direct-Yarn Linux 4.0.4 editor at `5121c6d` reproduces the issue. A small sibling GGX document becomes plain Node2D with **all imports removed**. Its later build succeeds while the compiler's retained Element Script becomes pathless. Loading the canonical path returns a different native Script; re-enabling the addon rejects unchanged Counter. Counter authored bytes and Element source hash remain intact. Baseline native object equality checks, rather than JSON's numeric instance-ID precision, establish the identity failure.

A tiny Godot-only control isolates the cause: root import removal alone retains identity on both engines; removing an inner factory class that owns a Script-valued preload constant evicts the library from the 4.0.4 GDScript cache. A later preload replaces it and empties the old Script's resource_path. The same nested control retains identity on 4.7. Moving the library constant onto the root Script retains path/cache identity on both.

Godot 4.0.4's [`_save_orphaned_subclasses` / `clear`](https://github.com/godotengine/godot/blob/4.0.4-stable/modules/gdscript/gdscript.cpp) includes Script-valued constants from removed subclasses in the clear-data set and removes them from its Script cache. [`get_shallow_script`](https://github.com/godotengine/godot/blob/4.0.4-stable/modules/gdscript/gdscript_cache.cpp) subsequently creates a replacement Script and takes the native path. The controls reproduce this without the Estragon addon, editor, authored Nodes or a custom cache.

## Correction

The emitter declares its shared private Element preload on the surviving generated root Script. Inner factory functions resolve it lexically and own no Script-valued Element constant. Removing every GGX expression therefore removes the factory without evicting shared Element. The private name uses the same source-name hash convention as existing generated metadata, plus authored-identifier collision avoidance; base and derived GGX scripts can coexist without an inherited-constant collision.

71 checked-in GGX script/map pairs were refreshed through the native compiler in an isolated clone, with each gallery's source scope. No authored source, existing UID or supplied Assets changed. Regeneration also brings the selected artifacts' previously stale metadata up to current merged compilation; no unrelated model-only artifacts were copied. 71 generatedHash/sourceContent pairs and all 467 tracked script UID pairs are audited. The native source audit covers 454 non-ignored scripts.

`composition.gd`, native resolution/alias checks, runtime and transactional build/validation remain unchanged. Wrong/missing explicit Element return aliases still fail; renamed valid lexical aliases succeed. Save and both native Play commands still validate actual paths, including no-op builds;4.0.4 still reports isolated preflight unavailable and uses mandatory transactional actual-path validation. Already detached native resources are not repaired by resource-path reassignment; restart an already corrupted editor session with freshly generated output.

## Exact verification

Isolated Docker Linux, Xvfb/software Mesa (`LIBGL_ALWAYS_SOFTWARE=1`, `LP_NUM_THREADS=2`), self-contained editor/XDG settings and child engine PATH without contributor tools. Direct Yarn install under node_modules, no copying/symlinking/.gdignore over the installed addon. Official engine version/binary hashes and exact immutable file hashes are retained in provenance. User checkout editor settings untouched.

```
corepack yarn@1.22.22 node --experimental-strip-types tools/check-editor-performance.ts --element-path \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /evidence/issue247-review
```

Final frozen source: `dc25a69df35d733d705fc3ff8275258f0da1726e`. Both approved engines PASS: 70 compiler assertions, 63 editor assertions and 12 restart assertions each; final paired collection 209.97 s. Each summary attests installed addon bytes unchanged,107 canonical addon UIDs, exact clean source and direct-Yarn payload identity. Native editor/game PNGs were inspected: Counter renders Count: 1 after native click, with retained Nodes. Expected rejection diagnostics are exactly two build-callback errors per first editor session, zero at restart.

The Counter fixture starts from the authoritative example with installed-path imports and a test-only deferred input/proof callback; its bytes stay constant throughout the lifecycle. The repository example itself is unchanged.

The editor profile covers the original plain-save/dependency-completion sequence; repeated GGX restore/removal; native cached Element identity/source/path and unchanged Counter source/code/maps/UID/cache; base/derived root-import ownership; explicit alias rejection/acceptance; invalid unsaved sibling blocking current/main Play and preserving artifacts/timestamp/cache; repaired actual Counter input updating retained native Nodes; disable/re-enable; actual native editor/game captures and restart/main Play. Exact two expected build-callback errors are bracketed and counted; any other native error fails the collector.

`bun install --frozen-lockfile`, `bun run check`: typecheck and 30 policy tests pass. `auditNativeSource()`:454 canonical active scripts/UIDs. Full tracked audit: 467 unique UID pairs; 71 regenerated maps match source and generated code hashes; unchanged existing UIDs/Assets. `git diff d22c728 --check -- . ':!tests/element_path/evidence'` passes for source/docs. Raw stock-engine logs are preserved byte-for-byte, including engine-emitted whitespace that a whole-diff whitespace check reports. Audit/static evidence is source-qualified separately from final runtime where applicable.

## Evidence and limits

Raw logs, interactions, manifests, captures, native-control source variants and regeneration driver: [archived evidence](../../tests/element_path/evidence/), including [4.0.4 final summary](../../tests/element_path/evidence/issue247-review/4.0.4/summary.json) and [4.7 final summary](../../tests/element_path/evidence/issue247-review/4.7/summary.json). Initial uncast native control fixture parse failures, unindexed standalone frontend controls and an interrupted development run are diagnostic attempts, not acceptance. The first expanded paired attempt at `04f03fa` passes its assertions but fails the collector on the fixture's unnamed packed-scene root; `dc25a69` names the root. Keep the failed evidence. No test failure is converted to PASS or hidden by a broad diagnostic allowlist.

Automated native graphics/editor/game proof is distinct from a manual interactive smoke session, which was not run. macOS, other platforms/minors, physical keypresses, full 73-stage suite, release/publication and an already-corrupted session's in-place repair are untested/out of scope. The native4.0.4 engine bug is not claimed fixed globally. No new routine CI or release gate. One review-ready PR, owner merges.
