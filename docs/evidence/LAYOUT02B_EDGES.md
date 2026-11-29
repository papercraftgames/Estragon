# LAYOUT-02B #235 — independent edge anchors

Review-ready implementation, owner merge pending. Base main **`8f0f68ffa1f6785dcb2b31b0be06fbd280f32a45`** (owner-merged #233 PR234). Frozen runtime/compiler/fixtures/collector: **`698d7b15f18a5d63dc9aa7ce7186b194251a81fe`**. Later delivery commits contain audited evidence and documentation only. Live issue/sole PR records review head and independent required CI; no merge/publication authorization.

## Reproduction and provenance

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 \
  -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-edges.ts \
  --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /tmp/layout02b-reviewed
```

Use a new absolute output directory. Final result **LAYOUT02B_ACCEPTANCE_OK — both engines PASS, all28 stages**. Both approved Linux engines use one identical reproducible development tarball, installed directly with Yarn into node_modules (no addon copying/symlinking/gdignore). Godot runs with isolated self-contained settings/XDG, empty tool PATH, Xvfb and software Mesa graphics. The collector rejects source/fixture changes during collection, unexpected errors/leaks/counts, missing markers, timeouts and installed/map/UID mismatches. This focused proof is separate from the publish-only release workflow.

Tarball SHA256 **`6a241f209f594219f99d5d31b04fd66642ef51e8d75cf4b971ed19ae90365f12`**, **103 canonical addon script UIDs**. Repeated packs, curated payload and exact installed bytes/UIDs pass. Edges/Badge source maps bind actual authored text/generated hashes and stable committed UIDs after editor repair/restart. [Package manifest](../../tests/edges/evidence/package-manifest.json), [4.0.4 summary](../../tests/edges/evidence/4.0.4/summary.json), [4.7 summary](../../tests/edges/evidence/4.7/summary.json), [evidence hashes](../../tests/edges/evidence/files-manifest.json).

| Approved Linux engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Paired results

Each count below passes independently on both engines.

| Edge acceptance | Assertions |
| --- | ---: |
| Pure transposed formulas270/230 and40/310, auto/zero/negative/minmax, Stack/Wrap/Grid/none ownership, partial Grid allocations, pair→descendant percentages/dependent Wrap, fractional asymmetric margins/insets/dual gutters, allocation conflicts and sole edge unit grammar | 105 |
| Compiler literals, signed/application grammar and mapped duplicate-start, explicit size/pair, mixed-space, invalid value, native/3D/Entry/placement contexts | 17 |
| Native intrinsic/minimum changes, actual constrained positions/sizes, scale2 exact80 example, both mixed affine axes/projected rotated logical corners, paired positive basis and invalid/reversed/app-resize recovery, nested Entry/SubViewport, local/app scroll/no feedback/idle, borrowed parent/owner and exact scene storage | 24 |
| Actual Gogo input/render: dynamic intrinsic edge, native Input caret/focus/identity, paired descendant content, transparent root forwarding once, actual local/app hits, auto reset, two-axis panel/window resize, scroll and quiet settled frames | 16 |
| Atomic desired aliases/size omission/pair/app/auto switches, invalid full-view retention with spans, Grid reservation restore and cleanup | 22 |
| Isolated real editor: fragment native storage/pack/reopen, Inspector zero/auto undo/redo, native edge completion/highlighting/source undo, current/main unsaved invalid rollback of code/maps/UID/timestamp/cached Script, repair/actual game and transient ownership | 24 |
| Fresh editor restart: fragment/Inspector proof, actual main game and ownership | 8 |

Exact expected diagnostics: edge native2 (unsupported paired affine and exact singular constraints), edge transactions11 (mapped rejected descriptions); #233 native3/transactions14; editor4 build-callback rejections, restart0. Authored editor compile errors appear as Godot warnings plus rejected Play and are asserted by the fixture. No unexpected final errors.

Regressions on both engines: complete #233 feature math69/frontend15/native26/game20/transactions42; Wrap/Grid math95, L12 math36/native34, alignment35 (including borrowed native Control input/ownership), LAYOUT01 native59, U04 native44, Select/numeric79/wheel3/geometry8, Radio65, Input52, Checkbox27, focus42. All pass. `bun install --frozen-lockfile` and `bun run check` pass (TypeScript +30 policy tests). All448 tracked GDScript UIDs are unique and paired. Both new generated maps verify against authored sources and generated hashes. `git diff --check` clean. No dependencies, workflows, engine versions or release policy changes.

## Captures, boundaries and development findings

Inspected actual X11 captures: [4.0.4 wide](../../tests/edges/evidence/4.0.4/edges-wide.png), [4.0.4 resized/scrolled](../../tests/edges/evidence/4.0.4/edges-resized.png), [4.7 wide](../../tests/edges/evidence/4.7/edges-wide.png), [4.7 resized/scrolled](../../tests/edges/evidence/4.7/edges-resized.png). The gallery demonstrates dynamic intrinsic top/right, left/bottom, paired fill with native Input, transparent bottom/right, mixed scrolling and app right/bottom. Numeric actual geometry and dispatched native events substantiate screenshots.

Current [contract](../ABSOLUTE_POSITIONING.md#independent-edge-anchors--layout-02b) specifies logical layout-box anchors, not painted bounds. Single app ends use projected trailing corners through the existing affine solver. Paired app edges require positive axis-aligned containing bases on each paired axis; rotated/sheared/reversed/singular constraints retain prior usable native geometry and recover on valid native events. Min/max wins over impossible paired distances while retaining start. No general rotated AABB solver, extra scheduler, public geometry cache or implicit transform ownership is introduced.

Focused development caught 4.0's constant-array-expression limitation, a test alias shadowing native Button, an incorrect weak-order fixture representation, and an overly broad allocation conflict check. Added same-valid-basis recovery after app resize during a rejected pair transform. The first paired attempt passed4.0 pure/compiler/native suites but timed out at the game: its temporary RefCounted async probe was freed at yield on4.0. Retaining the probe locally fixes the harness; no production/render/gallery workaround was needed. The next paired run caught a single-axis app-recovery invalidation loop in the #233 regression. Recovery invalidation is now restricted to valid paired app allocations, preserving the existing single-axis position-only path. Added a truly singular Transform2D probe because native scale setters clamp zero. Focused edge24 and #233 native26 verified the repair before the final run. Initial rendering/transparent-subtree suspicion was disproven; diagnostic mutations stayed in a disposable sandbox and were restored. A feature-only direct-Yarn4.7 editor24/restart8 passed earlier at c53358d; the final immutable proof above includes the completed fixes. Earlier partial/failed attempts are development evidence, never combined into a final pass. Durable checkpoints are on issue235.

Manual interactive Godot smoke: **UNTESTED**. Other platforms/minors, actual OS IME and assistive technology: **UNTESTED**. No physical-keypress requirement. Preserve the accepted hidden never-associated highlighter limitation. Scope excludes independent Entry-root edges, free/physics transform takeover, arbitrary native Control/3D edges, portals/popups, Text205, external GogoDemo, release-time certification, tag/release/npm publication and merge.
