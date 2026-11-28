# LAYOUT-02 #204 — local absolute positioning

Review-ready implementation; owner merge pending. Base main: `2e55ade2476bb0b3457a2d32bf4fbc0cab0f033c`. Final runtime/compiler/fixtures/collector: **`c088cb7e84ff56eb7660eb74b6f1f6e797675559`**. Subsequent delivery changes contain documentation and audited evidence only. Live issue/sole PR records the final review head and independent required CI; nothing is merged or published by this task.

## Reproduce and provenance

The final clean run used this exact command in the existing Linux container:

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-absolute.ts \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/layout02-reviewed --editor
```

Use a new absolute output directory when repeating. Result: **LAYOUT02_ACCEPTANCE_OK**, both engines PASS, full scope. Each engine uses an isolated self-contained binary/settings/XDG directory, empty tool PATH during Godot execution, real Xvfb/Mesa software graphics and direct Yarn installation from one immutable development tarball. No copied/symlinked/gdignored installed addon. Source and fixtures stayed clean at the same commit for the entire collection; the collector rejects a changed head or working tree.

Both engines tested tarball SHA256 **`56d15a9e1808cc2aae3fec333c70ef26b2734ba0c3a57d52e6529341cb0a08d9`**, with **103 canonical script UIDs**. Reproducible pack, exact allowlist and installed bytes/UIDs unchanged PASS. Absolute/Badge emitted maps bind exact authored text/generated hashes and stable committed UIDs after editor repair/restart. [Package manifest](../../tests/absolute/evidence/package-manifest.json), [4.0.4 summary](../../tests/absolute/evidence/4.0.4/summary.json), [4.7 summary](../../tests/absolute/evidence/4.7/summary.json), [all evidence hashes](../../tests/absolute/evidence/files-manifest.json).

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Paired results

Each count below passed independently on both engines.

| New acceptance | Assertions |
| --- | ---: |
| Pure placement: both axes, Stack/Wrap/Grid, flow-slot mapping, mode/reorder, auto/empty content, fractional/asymmetric insets/gutters, min/max, viewport units, nested/named tracks, transparent margins | 54 |
| Compiler: lexical imports, valueless/dynamic Bool, final spread override, mapped invalid types/participants/allocations/transforms | 14 |
| Native: positions/sizes, rotation/scale/z, mode/identity/order/idle, both scroll axes, Native2D physics geometry, native pack/reload/show/hide | 25 |
| Native setter/context rejection and outside-tree construction | 6 |
| Actual Gogo interaction, GUI first refusal, focus retention/release, clipping/scroll, omitted prop, both-axis panel/window resize, quiet equal values and rendered captures | 35 |
| Atomic desired transactions, Grid reservations, plain/Control/physics/3D boundaries, keyed identity, transparent Grid and host authority, coherent native transform removal/restoration and automatic repair | 41 |
| Real editor: fragment storage/pack/reopen, associated source/highlighter/undo/redo, both current/main invalid-source rollback of actual code/map/UID/timestamp/cached Script, repair/actual Play, transient ownership | 20 |
| Fresh editor restart: fragment proof, actual main game and transient ownership | 5 |

The runner verifies exact expected diagnostic families and counts: native rejection7, Gogo game7, transactions14, editor4 build-callback rejections plus14 game rejections, restart7 game rejections. Unexpected errors, leaks, missing markers, bad exit codes, timeouts or changed source fail closed; none occurred in the final run.

Scoped regressions on both engines: Wrap/Grid math95; L12 percentage math36/native34 (including borrowed adapters/teardown); LAYOUT-01 native59; U04 scrollbar placement/native44; Select/numeric game79, wheel3 and geometry8; Radio65; Input52; Checkbox27; native focus42. All PASS. `bun install --frozen-lockfile` PASS; `bun run check` PASS (TypeScript and30 retained policy tests). No CI workflow or dependency changes.

## Rendered evidence and development findings

Actual X11 captures were inspected on both engines: [4.0.4 wider/taller panel](../../tests/absolute/evidence/4.0.4/layout02-wide.png), [4.0.4 smaller window/scrolled control](../../tests/absolute/evidence/4.0.4/layout02-resized.png), [4.7 wider/taller panel](../../tests/absolute/evidence/4.7/layout02-wide.png), [4.7 smaller window/scrolled control](../../tests/absolute/evidence/4.7/layout02-resized.png). These show native flow/absolute overlap in scene order, an independent Grid overlay, local Entry HUD, both-axis resizing and clipped native scrolling. Assertions also dispatch actual native mouse/keyboard events; this is not headless parsing offered as visual proof.

Before production edits, both engines passed the existing95 math assertions and a probe confirmed ordinary flow/retained children with expected missing absolute. Superseded local development attempts exposed fixture import/path mistakes and then real transparent/root issues. Fixes include fresh transparent Grid participation before cell reservation, rejecting host translation authority before edits, repair through the existing queue, numeric zero equality, trailing margins counted once (reproduced `(93,76)` versus correct `(88,69)`), and preserving native scene fragments while their runtime containing Entry is unknown in the editor. The final clean run above includes all fixes and all current fixtures. Earlier partial/mixed-source attempts are not delivery evidence and do not replace any final result.

Manual interactive Godot smoke: **UNTESTED**. Other platforms/minors, OS-specific IME and assistive technology: **UNTESTED**. Physical keypress tests are not acceptance requirements. Scope remains local 2D participant placement; no free/physics-owned transform takeover, generic Control/3D absolute API, popup layer, word wrapping (#205), external GogoDemo changes, release-time certification, tag, public release, publication or merge.
