# LAYOUT-02D native clipping evidence

Issue [#262](https://github.com/papercraftgames/Estragon/issues/262) follows HOT-01 owner merge `ab3f53c`. The direct-Yarn reproduction and matrix baseline is `7d4d515` with the addon from the merged base. The paired feature evidence uses `2e1c1cb82c9ddcdc0bc0d87cf704ac39d96c98b1`. The focused layout regression uses the same addon bytes. Its 4.0.4 run was at `88653a87d4d30a9d32359a0e2ccae6df21e7546c`, before the final wheel-event fixture adjustment.

| Official Linux engine | Binary SHA-256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Original GogoDemo

A separate direct-Yarn consumer used the original [Home.gogo at `ed80c44`](https://github.com/resistdesign/GogoDemo/blob/ed80c44e0e751465b684da8fe46145f64300ef30/app/Screens/Home.gogo) and rebuilt its generated scripts from the unchanged app sources. A native probe opened a 960 × 720 X11 window, captured a rendered frame and used `xdotool` against that window. Both engines measured Button 2 at (789, 20) with extent (151, 44), and Button 1 at (757, 68). The click at Button 2's center made zero native activations on the merged addon and one on the candidate. The normalized sample at that point changed from approximately (0.302, 0.302, 0.302) to (0.220, 0.220, 0.220).

| Engine | Before | After |
| --- | --- | --- |
| 4.0.4 | [frame](layout02d/gogodemo-404-before.png) | [frame](layout02d/gogodemo-404-after.png) |
| 4.7 | [frame](layout02d/gogodemo-47-before.png) | [frame](layout02d/gogodemo-47-after.png) |

To reproduce, start with a disposable archive of the pinned GogoDemo commit. Replace its package manifest with a private Yarn 1.22.22 fixture manifest, remove the archive's lockfile, and use `corepack yarn@1.22.22 add --offline --exact --ignore-scripts file:/absolute/development-addon.tgz`. Set `gogo.config.json` to `{"version":1,"source_roots":["app"]}`. Copy [the build driver](../../tests/clip_escape/build.gd) with the `res://node_modules/@papercraftgames/estragon/addons/estragon` preload, and [the desktop probe](layout02d/desktop-probe.gd.txt) as `probe.gd`. Use a private XDG settings directory. The commands below run in that consumer, first with the baseline archive and flag, then with the candidate archive and no flag.

```sh
"$godot" --headless --path "$consumer" --script res://build.gd
xvfb-run -a "$godot" --path "$consumer" --audio-driver Dummy \
  --rendering-method gl_compatibility --script res://probe.gd -- --baseline
```

## Paired native matrix

The probe uses a scaled containing frame, an intervening rectangular clip and an outer native Control clip. Results match across both Linux engines.

| Presentation | Button paint | Button click | LineEdit focus | Outer clip paint / input |
| --- | --- | --- | --- | --- |
| Normal hierarchy | clipped | no | no | retained |
| CanvasItem top-level | visible | no | yes | escaped |
| Host under outer Control | visible | yes | yes | retained |

The scoped host retained the same branch origin (222, 70) and basis (1.2, 1.2). Matrix captures show [original ancestry](layout02d/matrix-ancestry.png), [top-level](layout02d/matrix-top-level.png) and [bounded host](layout02d/matrix-host.png). The host keeps native input and native clip ancestry aligned. The existing coordinator still calculates the per-axis geometry from the logical parent. Each relocated root keeps its logical frame and order slot, with no per-frame polling.

## Reproducing the automated checks

Use clean committed source, the two official binaries above, software Mesa and a fresh absolute output directory per command. The collector packs once and installs the same Yarn archive independently for each engine, then verifies every installed file hash and UID.

```sh
export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
e404=/absolute/Godot_v4.0.4-stable_linux.x86_64
e47=/absolute/Godot_v4.7-stable_linux.x86_64

paired() {
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types "$@" \
    --engine "4.0.4=$e404" --engine "4.7=$e47"
}

paired tools/check-clip-escape.ts --output /absolute/layout262-feature
paired tools/check-edges.ts --output /absolute/layout262-edges
xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-edges.ts \
  --engine "4.7=$e47" --output /absolute/layout262-edges47
paired tools/check-core-reactivity.ts --output /absolute/layout262-core
xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-ux01.ts \
  --scroll-only --engine "4.7=$e47" --output /absolute/layout262-scroll47
bun install --frozen-lockfile
bun run check
```

On the baseline checkpoint add `--baseline` to the clip collector with a different output directory. The equivalent issue fixture starts at (508, 20), with a 112 × 44 Button 2 and 714px of Body vertical scroll. Both baseline engines capture the Entry background under Button 2 and record zero activations. The candidate fixture captures the Button and records one click. It additionally checks local scrolling, mix-and-match coordinate authority, scalar lengths, paired edges, negative offsets, nested clips and Entries, SubViewport scope, affine and singular placement, native keyboard and pointer focus, selection of overlapping keyed peers, wheel ownership, capture cancellation, responsive Grid omission and native owner pack/reload. [Candidate frame](layout02d/fixture.png) · [Resized fixture](layout02d/fixture-resized.png)

## Result summary

- The clip collector passed all four stages on each engine, including 47 native scene assertions each. One reproducible direct-Yarn development archive had SHA-256 `e583de971d09bd4ba3493bcfe0476021bcdd8e2119335ffa8684009672daa9bc` and 111 canonical script UIDs. All installed hashes were unchanged. [4.0.4 results](layout02d/4.0.4-results.json) · [4.7 results](layout02d/4.7-results.json)
- Each engine recorded 11 presentation moves and 31 transform writes across the exercised authority, viewport, visibility and clipping changes. The idle checkpoint held at six moves, 21 transform writes and 12 view executions through four more frames. Entry measure, arrange and flush stayed at 14 each on 4.0.4 and 13 each on 4.7.
- Both engines passed the edge and geometry compiler, math, native placement, rendered gallery and transaction stages. Alignment, shared layout, percentages, scrollbars and native value geometry/wheel stages passed. The 4.7 scroll-only collector also passed its native clipping, nested scroll, removal and inherited gallery stages.
- The paired CORE-01 collector passed frontend, runtime, integration, component IDs and direct-install integrity on both engines.
- `bun install --frozen-lockfile` and `bun run check` passed TypeScript and all 30 policy tests.

## Baseline failures and scope limits

- The historical F01 `tools/check-composition.ts` collector fails before its runtime stages on the unchanged main checkout due to ambiguous Gogo `Header` resolution. The focused core reactivity suite exercises the current composition path.
- The E08 `tools/check-scene-projection.ts` runtime assertions fail on the unchanged main checkout. The paired clip fixture separately verifies that authored native application geometry, owners and viewport ancestry survive pack/reload.
- The older inherited scroll gallery on 4.0.4 hits the generated `pressed` receiver error on unchanged main. Native scrolling, nested wheel and native scrollbar checks earlier in that collector pass. The 4.7 scroll-only run passes the inherited gallery too.
- The broad edge collector stops on both engines at the UI-03 owned background reset assertion after the scoped layout and scrolling stages pass. The same assertion fails in `tools/check-input.ts` on unchanged main with 4.0.4. The focused escaped LineEdit key, focus and caret assertions pass on both engines.
- 4.0.4 uses the required actual-path validation. Its optional isolated preflight remains unavailable. The bounded native owner diagnostic and the expected singular geometry rejection are exercised by the focused fixture. Manual interactive smoke, macOS, other platforms or minors, OS IME and standalone export are untested.
