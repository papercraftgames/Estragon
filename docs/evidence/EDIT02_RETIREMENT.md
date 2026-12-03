# EDIT-02 retirement verification

[Issue #208](https://github.com/papercraftgames/Estragon/issues/208) · [ADR-0032](../DECISIONS.md#adr-0032--retire-scene-owned-visual-authoring)

## Source audit

The addon removes the two editor modules and their `.gd.uid` files, the
canvas forwarding path and the built-in custom-type lifecycle. The plugin
still invalidates scene-context services and disconnects that callback at
teardown. The remaining custom-type calls act on compiled project Gogo
sources. The shared catalog retains Toggle, Native2D and Native3D.

```sh
git diff --check 1de5b18...HEAD
git diff --exit-code 1de5b18...HEAD -- addons/estragon/compiler addons/estragon/runtime addons/estragon/editor/components.gd .github
git grep -nE 'layout_overlay|layout_selection|refresh_native_types|_native_types|_indexed_node_base|_forward_canvas|set_force_draw_over_forwarding_enabled|update_overlays|celvku5apw8xg|de7m35xn5m2jb' HEAD -- addons tests tools
git grep -nE 'add_custom_type|remove_custom_type' HEAD -- addons/estragon/editor/scene_components.gd
```

The retired-symbol and UID search returned zero matches. The registration
search returned the existing project Gogo handlers. No checked-in scenes or
Assets changed.

## Reproduction

Use a clean checkout and fresh absolute output paths on Linux x86-64.
The graphical runs use Xvfb, Openbox and software OpenGL. Each consumer
installs the development tarball directly through Yarn and uses isolated
editor settings.

```sh
bun install --frozen-lockfile
bun run check

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine404=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64
engine47=/evidence/engine47/Godot_v4.7-stable_linux.x86_64

native_editor() {
  xvfb-run -a sh -c 'openbox >/tmp/edit02-retire-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"' sh "$@"
}

native_editor tools/check-scene-projection.ts --editor-only \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" \
  --output /evidence/issue208-retire-paired
native_editor tools/check-editor-performance.ts \
  --engine "4.7=$engine47" --output /evidence/issue208-retire-interactions-final
native_editor tools/check-editor-performance.ts --focus \
  --engine "4.7=$engine47" --output /evidence/issue208-retire-focus
native_editor tools/check-editor-performance.ts --format --format-saved-only \
  --engine "4.7=$engine47" --output /evidence/issue208-retire-format

corepack yarn@1.22.22 node --experimental-strip-types tools/check-routine-smoke.ts \
  --engine "4.7=$engine47" --output /evidence/issue208-retire-smoke

native_editor tools/check-scene-projection.ts \
  --engine "4.7=$engine47" --output /evidence/issue208-retire-broad
```

## Results

Both Linux consumers froze clean source `d46aa2abb4f3774233ef82e340f0bbfd2a06adc2`
on main `1de5b18363ebb7a56411ac1f2425e71720714ce8`.

| Check | Official 4.0.4 | Pinned 4.7 |
| --- | --- | --- |
| Direct-Yarn install, native build and clean native index | PASS | PASS |
| First editor session | 66 passed | 66 passed |
| Restart on the saved native scene | 15 passed | 15 passed |
| Saved scene rendered in the standalone game | PASS | PASS |
| Installed package files and canonical UIDs | Identical bytes, 107 UIDs | Identical bytes, 107 UIDs |

Both stock dialogs lack the plugin-added widget rows across enable, disable,
re-enable and restart. The general dialog retains indexed `EstragonOption`.
Project Gogo entries continue to follow the existing plugin lifecycle.
Actual editor input leaves a plain Card-interior click to stock selection
and still selects a plain Node2D at its origin. The selected Card renders
with zero retired outline pixels in each lifecycle state. The restarted
editor and the standalone game show the saved 165 × 62 Card with its sibling.

The renderer and Inspector captures were inspected on both engines. The
editor checks also verify Gogo add/attach with UndoRedo, exported values,
generated read-only protection, actual Current and Main Play with borrowed
layout and pointer input, invalid-source rollback and repaired Play. All eight
initial generated Script/map hashes match the prior EDIT-02 consumer build
on each engine. The smoke and all three editor performance probes passed on
pinned 4.7. Tooling passed TypeScript checking and 30 policy tests.

| Identity | SHA-256 |
| --- | --- |
| Godot 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| Godot 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |
| Direct-Yarn tarball on both engines | `53a9232bec01613634589a94f2c532cf35a7981ae22aa4b7f3daeb32b3ffe780` |
| 4.0.4 `native-authoring-restart.png` | `cb2d33a6e7ee4744400f4e49e988684b0e28f37b36426ec253e2ca31ad1f05ae` |
| 4.7 `native-authoring-restart.png` | `e9927b5a05775256a5906b29326dac4001ccc5724f2897de20a73a6614397a57` |
| `saved-authoring-game.png` on both engines | `3827e3c4a4ae3a291c4cec417b3ee9e78ae9963a34173554a1b576b9601f3fbb` |

## Broader E08 baseline

The broader pinned 4.7 E08 run exits with failure at the runtime stage.
The eight failed assertion messages match the recorded unchanged-main run
at `0b948c3` line for line. Both runs report a persistent direct-child
violation in `OtherHome` and retain the previous composition tree. The
authored line moves from 40 to 45 because of existing fixture code added
in #256. The separate focused editor, saved scene and borrowed-child Play
checks above passed. [Original baseline](EDIT02_NATIVE_AUTHORING.md#legacy-e08-regression)

No manual interactive smoke or fresh macOS verification ran. All graphical
evidence here comes from automated isolated Linux editor and game sessions.
