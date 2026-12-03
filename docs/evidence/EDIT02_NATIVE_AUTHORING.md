# EDIT-02 — Native 2D scene authoring evidence

**Historical evidence.** The current [EDIT-02 retirement decision](../DECISIONS.md#adr-0032--retire-scene-owned-visual-authoring) supersedes this prototype and its acceptance. The commands and results below describe the original source revisions.

The real editor opens a native PackedScene with an Estragon entry, two arranged
Rects and a plain Node2D. It edits width through the stock Inspector, checks the
sibling slot, undoes and redoes the edit, verifies that the overlay overlaps
the rendered card pixels, writes the scene using stock Save As, and verifies the saved PackedScene.
The restarted editor reopens the saved file and recovers the native properties,
owners and layout bounds.
The separate hybrid scene uses the stock editor history and the existing
Gogo picker. It verifies imported Settings and Sprite ownership, exported
state, generated Script edit protection, unchanged Gogo/generated artifacts
before authored source edits, and real rendered layout and pointer input in
both Play paths. It also exercises invalid-source rollback and recovery.

The paired source freeze was `06badf5cbc860fd2721b5bb8d4a73eb74c7bef79` on
main `0b948c3a09431a9cd75d4761cf7c00414bde21fc`. Both consumers installed the
same immutable direct-Yarn tarball and checked 108 canonical UIDs.

## Reproduction

Use exact approved Linux engines and a new absolute output directory.
Xvfb/Openbox and software OpenGL provide an isolated native editor/game display.

```sh
bun install --frozen-lockfile
bun run check

COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
  xvfb-run -a sh -c 'openbox >/tmp/issue208-review-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types tools/check-scene-projection.ts --editor-only \
      --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
      --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
      --output /evidence/issue208-repro'

COREPACK_ENABLE_PROJECT_SPEC=0 corepack yarn@1.22.22 node --experimental-strip-types \
  tools/check-routine-smoke.ts --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /evidence/issue208-final-smoke
```

## Legacy E08 regression

The broader `tools/check-scene-projection.ts` run on pinned 4.7 reaches the
runtime harness and fails the same eight assertions on unchanged main
`0b948c3` and the initial EDIT-02 branch `88a70e0`, including dynamic borrowed
child inclusion, release, reorder and nested scope checks. Both runs report the
same unexpected borrowed-child diagnostic in the legacy `OtherHome` scenario.
The generated Home Script and map hashes match. The implementation in this
PR is editor-only. The focused proof exercises the explicit authored child
workflow, file and owner persistence, actual rendered borrow placement and
input after save/reopen and restart.

## Results

| Check | Linux 4.0.4 | Pinned Linux 4.7 |
| --- | --- | --- |
| Direct Yarn install, build and clean native editor index | PASS | PASS |
| First editor session | 34 passed | 34 passed |
| Editor restart and saved scene reopen | 4 passed | 4 passed |
| Overlay pixels coincident with the rendered native card | 314 | 318 |

The runtime Play proof activates the borrowed button once, preserves the
native parent and scene owner, and retains the authored exported value. Both
editors reject invalid unsaved Gogo, preserve compiled bytes, source map,
timestamp, UID and cached Script, then Play repaired source. Godot 4.0.4 uses
mandatory actual-path validation when isolated preflight is unavailable.

| Identity | SHA-256 |
| --- | --- |
| Godot 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| Godot 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |
| Installed addon tarball on both engines | `762522d8b827aa81a9cc7fb63043a3c20b2fa9af21ec61e275d363393c3cf96f` |

Tooling passed TypeScript checking and 30 policy assertions. The local
pinned 4.7 routine smoke passed. The 2D viewport captures were visually
inspected on both engines. [4.0.4 viewport](edit02/viewport-404.png) ·
[4.7 viewport](edit02/viewport-47.png)

No manual interactive smoke session ran. Inline GGX execution, generation
and round-trip editing are outside this prototype.
