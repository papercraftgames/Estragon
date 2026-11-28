# LAYOUT-02A #233 — independent geometry and application space

Review-ready implementation, owner merge pending. Base main `1fa4368f4c23e578c400170a2903508dc6251d2e` (owner-merged #204 PR232). Frozen runtime/compiler/fixtures/collector: **`d158268f7e68b8cde78eaa7cbac4db003d06c5e7`**. Later delivery commits contain audited evidence and documentation only. Live issue/sole PR records review head and required independent CI. No release/publication/merge authorization.

## Exact reproduction and provenance

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-geometry.ts \
  --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/layout02a-verified
```

Use a new absolute output directory. Final result: **LAYOUT02A_ACCEPTANCE_OK — both engines PASS, full scope**. The collector rejects a changed Git head/dirty source or fixtures during collection. Both engines install the same reproducible development tarball directly with Yarn into node_modules, without copying/symlinking/gdignoring the installed addon. Native Godot runs with isolated self-contained settings/XDG, empty tool PATH and Xvfb/Mesa graphics. This is optional native acceptance, not publication certification.

Tarball SHA256 **`ae2cac5275660a3966ccb5b50c68614a66658864e9e5daa18c2e9a03aea90ede`**; **103 canonical addon script UIDs**. Exact allowlist/repeated-pack and installed-byte/UID audits pass. Geometry/Badge maps bind authored text, generated hashes and stable committed UIDs after native editor repair/restart. [Package manifest](../../tests/geometry/evidence/package-manifest.json), [4.0.4 summary](../../tests/geometry/evidence/4.0.4/summary.json), [4.7 summary](../../tests/geometry/evidence/4.7/summary.json), [evidence hashes](../../tests/geometry/evidence/files-manifest.json).

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Paired acceptance

Each count below passes independently on both engines.

| Feature proof | Assertions |
| --- | ---: |
| Pure sole grammar/conversions, both-axis Stack/Wrap/Grid/none ownership, zero/auto, final auto-parent and app references, actual partial Grid allocation, cyclic app-zero behavior | 69 |
| Compiler literals/imports/spreads, removed Bool, malformed app values, native/3D/translation/placement rejection with authored spans | 15 |
| Native affine both/mixed axes, parent movement, app scalar/track/fixed-branch resize, nested Entry/SubViewport, asymmetric insets/gutters, both-axis scroll/no feedback/idle, singular recovery, physics geometry, deferred track/radius scope repair and exact storage | 26 |
| Actual Gogo neutral overlap, transparent root, partial VBox/Grid, auto reset/input identity/caret/focus, pointer delivery/clipping, panel/window resize, app HUD, idle and rendered captures | 20 |
| Atomic retained transactions: omission/restoration, cell reservations, invalid syntax/translation/allocation/scope, singular desired transform repair, direction switches, foreign native boundaries, keyed reorder and teardown | 42 |
| Real editor: native fragment persistence and Inspector undo/redo of zero/auto, source undo/completion/highlighting, current/main unsaved invalid rollback (code/map/UID/timestamp/cached Script), repair/actual game and transient ownership | 24 |
| Fresh editor restart, native fragments/Inspector history and actual main game/ownership | 8 |

Exact expected errors: native3 (one nonunique mixed affine constraint and two missing native scopes), transactions14 (mapped rejected descriptions), editor4 build-callback rejections, restart0. Authored compile diagnostics in editor are warnings plus rejected Play, asserted by the fixture. Unexpected errors/leaks, failed counts, missing markers, timeouts, source changes or altered installed files fail closed.

Scoped regressions on both engines: Wrap/Grid math95, L12 math36/native34, alignment35 (including borrowed Control ownership/input), LAYOUT-01 native59, U04 native44, Select/numeric79 plus wheel3/geometry8, Radio65, Input52, Checkbox27, focus42. All pass. `bun install --frozen-lockfile` and `bun run check` pass (TypeScript +30 retained policy tests). Every tracked GDScript has its stable sidecar; all438 tracked UIDs are unique. All32 changed generated maps match authored source and generated hashes; `git diff --check` clean. No dependency/workflow/release-policy changes.

## Rendered evidence and development findings

Inspected actual X11 captures: [4.0.4 wide](../../tests/geometry/evidence/4.0.4/geometry-wide.png), [4.0.4 resized/scrolled](../../tests/geometry/evidence/4.0.4/geometry-resized.png), [4.7 wide](../../tests/geometry/evidence/4.7/geometry-wide.png), [4.7 resized/scrolled](../../tests/geometry/evidence/4.7/geometry-resized.png). They show neutral overlapping children, independently positioned Stack/Wrap/Grid axes, retained native input, app HUD resize and actual scroll clipping. Intentional overlap is part of this geometry gallery. Numeric geometry and native dispatched events substantiate the captures.

Before edits both engines passed the existing math95 baseline. Development attempts exposed native transform dirty-notification consumption, 4.0's missing Transform2D.determinant API (basis-vector cross product used), native scope checks for preattached app radii/tracks, stale additive-offset fixtures and mixed pointer-injection APIs. L12's retained-target regression also caught equal desired geometry overwriting an intervening imperative edit; batching now honors unchanged desired targets, while changed/omitted fields still commit atomically. Final evidence includes those fixes. Earlier failed/aborted/partial attempts are development evidence, not final proof; checkpoints are durable on issue233. One tooling run overlapped a local commit and correctly rejected a moving source overlay; a clean frozen rerun passed30.

Manual interactive Godot smoke: **UNTESTED**. Other platforms/minors, OS-specific IME and assistive technology: **UNTESTED**. Physical keypress proof is not required. The existing hidden never-associated highlighter limit remains accepted. No generic free/physics transform takeover, universal Control/3D geometry API, portal/focus trap, Text#205 word wrapping, external GogoDemo change, release-triggered tests, tag, public release, npm publication or merge.
