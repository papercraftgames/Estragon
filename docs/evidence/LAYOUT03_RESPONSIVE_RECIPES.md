# LAYOUT-03 — Responsive named-area recipes

[Issue #207](https://github.com/papercraftgames/Estragon/issues/207) · [Grid recipe contract](../RESPONSIVE_LAYOUT.md#container-responsive-named-areas)

Production source freeze `594041f7130a73ce213a5390a5b471dd119053c9` and paired recipe fixture freeze `a0d852748f7215a932bfe38ff09d0cb941b0d4e1`, based on main `959f396ae868305d03ac64392b9b7d211f60380e`. The renderer fixture uses a Grid preset with a grow allocation, two inclusive breakpoints, a nested independent Grid and a keyed native Control. It checks 250, 399, 400 and 600 logical pixels of **content** width. A six-resize burst keeps both Gogo render and subsequent idle layout counters steady. The negative case rejects a duplicate breakpoint at the authored attribute and verifies whole-tree repair.

## Reproduction

Use the checked-in engine identities, isolated editor settings, direct Yarn install, Xvfb and software OpenGL on Linux. Replace the engine paths with the equivalent local paths and use fresh output directories.

```sh
bun install --frozen-lockfile
bun run check

COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-responsive.ts --recipes-only --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /evidence/issue207-recipes-review

COREPACK_ENABLE_PROJECT_SPEC=0 corepack yarn@1.22.22 node --experimental-strip-types \
  tools/check-routine-smoke.ts --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /evidence/issue207-final-smoke
```

## Legacy gallery regression

At the production freeze, the broader `tools/check-responsive.ts --editor`
run on pinned Linux 4.7 passed frontend 21, math 95, runtime 44, native
graphics/PackedScene, editor 20 and restart 12 assertions.
On official Linux 4.0.4, the same legacy gallery runner passed frontend 21,
math 95 and the native Grid/Wrap portion of runtime. It then reported
`Invalid get index 'pressed' (on base: 'Nil')` in the generated
`ResponsiveGallery.gd` Card callback and timed out waiting for the missing Cards.
A clean checkout of main `959f396` reproduces the same callback and missing
child with the same generated script/map hashes and approved engine. The
dedicated recipe editor fixture runs the actual Recipes scene on both engines
and uses the same guarded Play, rollback, repair and restart assertions.

To reproduce the baseline issue, run `tools/check-responsive.ts` from the main
base at `959f396` with just the approved Linux 4.0.4 engine and a new output
directory. The original failed run is recorded as a failure.

## Paired acceptance

| Stage | Linux 4.0.4 | Pinned Linux 4.7 |
| --- | --- | --- |
| Build and clean editor index | PASS | PASS |
| Native rendering, retained IDs, native hit/focus, invalid config repair and PackedScene reload | 27 passed | 27 passed |
| Grid and Wrap math | 95 passed | 95 passed |
| Native Inspector and Current/Main Play including invalid unsaved source rollback and repair | 21 passed | 21 passed |
| Native editor restart and repaired Main Play | 13 passed | 13 passed |
| Repaired game in each successful Play | 16 passed | 16 passed |

The installed addon stayed byte-identical throughout both runs, including
107 canonical UIDs. Both consumers installed the same tarball with SHA256
`d9f9220196b9823f12e3bb1895f4a1a25c6cbadbdc3f34d802cf1ccc2aedce3c`.
The 4.0.4 binary was
`e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` and the
4.7 binary was
`f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75`.
On 4.0.4 the build used transactional actual-path validation, as isolated
preflight is unavailable. Type checking and all 30 tooling assertions passed.
The local pinned 4.7 routine smoke passed in 1.03 seconds.

The Xvfb captures were visually inspected on both engines. The 4.0.4 images
show the [restored base at 250px](layout03/recipe-base.png), the
[moved Action and spanning Details at 400px](layout03/recipe-medium.png)
and the [spanning Action and omitted Details at 600px](layout03/recipe-wide.png).
No manual interactive smoke session was run.
