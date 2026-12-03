# EDIT-02 native authoring usability follow-up

**Historical evidence.** The current [EDIT-02 retirement decision](../DECISIONS.md#adr-0032--retire-scene-owned-visual-authoring) supersedes this prototype and its acceptance. The commands and results below describe the original source revisions.

The installed-addon fixture drives actual 2D canvas input. It checks initial
interior selection, Inspector and outline, parent and sibling selection,
transformed bounds after zoom and pan, Z and sibling order, locked, grouped
and hidden branches, stock Node2D and Control selection, modifier handling,
deselection and drag preservation. Canvas interactions leave the build
count unchanged.

The fixture opens the CanvasItem context dialog and the general Add Child
Node dialog. It checks one row per concrete catalog Node, native Script and
base identity, editable Inspector width, stock create Undo/Redo, scene
persistence and plugin disable, re-enable and restart. The #256 scene,
generated source guard and borrowed-node Play paths still run.

The rectangle hooks are C++ virtuals on both engines. The bridge observes the
existing overlay Control's GUI signal and allows stock input processing to
finish before considering an unclaimed plain click. The original Select
shortcut identifies the existing toolbar control. Ambiguous editor controls,
modified actions, drags, complex masks, grouped branches and complex
CanvasLayer/Y-sort ordering stay under stock handling.
[Godot 4.0.4 CanvasItem](https://github.com/godotengine/godot/blob/4.0.4-stable/scene/main/canvas_item.h) · [Godot 4.7 CanvasItem](https://github.com/godotengine/godot/blob/4.7-stable/scene/main/canvas_item.h)

The direct-Yarn class index contains the relative-extends widget names with
empty bases. The stock dialog follows indexed ancestry to filter Node types.
The installed Script still reports its actual native base. A distinct
` (Estragon)` row uses that Script and avoids the stock priority for indexed
global names. Option keeps a native Node row. Element is excluded.
[Godot 4.0.4 CreateDialog](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/create_dialog.cpp) · [Godot 4.7 CreateDialog](https://github.com/godotengine/godot/blob/4.7-stable/editor/gui/create_dialog.cpp)

## Reproduce

Use Linux x86-64 with Xvfb, Openbox and software OpenGL, a clean tree and
a fresh absolute output directory.

```sh
bun install --frozen-lockfile
bun run check

COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
  xvfb-run -a sh -c 'openbox >/tmp/edit02-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types tools/check-scene-projection.ts --editor-only \
      --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
      --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
      --output /evidence/edit02-usability'
```

Use the same display setup with pinned 4.7 for
`tools/check-editor-performance.ts`. Run the default for #245 interactions,
`--focus` for #249, and `--format --format-saved-only` for the #251 saved-format
sequence. No manual interactive smoke or fresh macOS verification ran.

## Results and provenance

The paired usability runner froze clean source `9424b7c0c7aa2d02d878d2d5e1fd6bfb0a9d94ca`
on main `7dc068561b381474e2274b5abce674b2dcf45a31`. Both engines passed 99
editor and 28 restart assertions. The isolated direct-Yarn consumers retained
all addon bytes and 109 canonical UIDs.

| Identity | SHA-256 |
| --- | --- |
| Godot 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| Godot 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |
| Direct-Yarn tarball on both engines | `b1558802fd503610e5b61e5c70203babcd21c99342ddf3c4177b0e7aab34a050` |

Pinned 4.7 passes the #245 full interactions and #249 native X11 refocus
checks on `c99a93e`, whose addon files match the usability freeze.
The #251 saved formatter/refocus case passes on `9424b7c`. One earlier
format run aborted on an engine progress-dialog duplicate task. The clean
acceptance rerun passed. Tooling passed all 30 policy tests and TypeScript
checking. Pinned 4.7 routine smoke passed.

The original broad E08 runtime probe remains outside this editor-only
regression and has the previously recorded baseline limitations.
[Original EDIT-02 evidence](EDIT02_NATIVE_AUTHORING.md)
