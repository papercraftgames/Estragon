# HOT-01 production verification

[Issue #259](https://github.com/papercraftgames/Estragon/issues/259) · [Usage and supported edits](../EDITOR.md#gogo-live-view)

## Delivery boundary

The addon pairs one local editor launch with the game through Godot’s native
debugger. The editor retains the accepted launch baseline and compares new
validated compiler output against it. Changed files qualify only if the
compiler identified all changes as supported presentation literals or a
bounded keyed Text group. The transport carries those values and an ordered
revision. It carries no executable code or paths to read. The runtime
decorates existing Element construction and uses the current scheduler and
reconciler. Compatible Nodes, ordinary methods, and application Callables keep
the Scripts loaded at Play. A running view that rejects the revision restores
the previous decoration through the same scheduler and reports the rejection.

Only the editor-run debug game can register the runtime capture, gated by a
per-Play launch token for the same project. The shipped addon pauses the
stock Script synchronization command during pairing. Ordinary editor-built
artifacts, source maps and rollback stay on the existing transaction. Native
engine live Script reload is outside the production implementation on both
approved engines. Both engines share the same compiler and composition path.
[Historical native feasibility](HOT01_NATIVE_FEASIBILITY.md)

## Reproduction

Use a clean Linux x86-64 source checkout, the two approved official engine
binaries, Xvfb, Openbox, xdotool and fresh absolute output directories.

```sh
bun install --frozen-lockfile
bun run check
git diff --check

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine404=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64
engine47=/evidence/engine47/Godot_v4.7-stable_linux.x86_64

native_editor() {
  xvfb-run -a sh -c 'openbox >/tmp/hot01-production-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"' sh "$@"
}

native_editor tools/check-hot-reload.ts --mode product \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-production
native_editor tools/check-hot-reload.ts --mode product --large \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-large
native_editor tools/check-package.ts --direct-only \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-package
native_editor tools/check-distribution.ts \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-distribution
native_editor tools/check-scene-projection.ts --editor-only \
  --engine "4.7=$engine47" --output /evidence/hot01-scene-editor
native_editor tools/check-editor-performance.ts \
  --engine "4.7=$engine47" --output /evidence/hot01-editor-interactions
native_editor tools/check-editor-performance.ts --format --format-saved-only \
  --engine "4.7=$engine47" --output /evidence/hot01-editor-format
corepack yarn@1.22.22 node --experimental-strip-types tools/check-routine-smoke.ts \
  --engine "4.7=$engine47" --output /evidence/hot01-routine-smoke
```

The opt-in product fixture starts Main and Current Play through automated
F5/F6 on 4.0.4 and the corresponding public editor APIs on 4.7. It opens the
real Script Editor, invokes Save, and observes frames and state in the debug game. Its debugger
messages only observe the game, type input and exercise the retained Callable.
The fixture does not transport production changes or perform a reload.

## Results

The small direct-Yarn consumer passed on both engines at clean
`09c007564da8445a3bd05cb01142990e279d07dc`. Each engine passed 29
affirmative editor assertions, exported a native resource pack, and ran
the pack in a fresh directory with the Live View capture absent.
The larger run used the package and fixture frozen at
`71f72c0c431494c511a6c43a0e72de916bce98c4`. It passed 29 assertions on
each engine with 121 mounted Text nodes in the imported view.
The addon files match across both source freezes. The installed package
audits verified the contents and 110 canonical UIDs in each consumer.

The editor fixture applies a single literal change in the Host that owns
the captured Callable. It edits imported text, width and fill, then adds,
removes and reorders sibling Text rows. PID, Host, Input, native LineEdit,
button and compatible keyed IDs survive. The Input retains model value,
focus, caret and a single edit listener. A second input and named button
handler work, and the captured Callable returns its original value `43`.
The tests also cover no-op saves, invalid build rollback of GDScript and
maps, repair, restart-required status for an ordinary body edit, external
saved removal, connection teardown, stock synchronization restoration and
opt-out on Current Play.

| Approved engine | Small save to observed frame | 121-row save to observed frame |
| --- | --- | --- |
| Linux 4.0.4 | 5,217–8,000 ms | 5,779–7,037 ms |
| Pinned Linux 4.7 | 1,405–2,059 ms | 1,668–2,221 ms |

Each column represents six saved revisions. The timings include editor
navigation and settling, saved-build work, the debugger response and the
next captured observation. These are observations of isolated software-GL
games under Docker. Each measured revision queued one computation and
committed one render. Scalar revisions recorded one property write and
the insertion/reorder revision recorded two. Those counters measure
existing reconciliation work.

| Identity | SHA-256 |
| --- | --- |
| Official Godot 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| Pinned Godot 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |
| Small direct-Yarn tarball on 4.0.4 | `48b6fabcefe5cfeff2c489ad055c71aa08395fa49490bea7f9f7a11a3d84ac42` |
| Small direct-Yarn tarball on 4.7 | `65d2a9bbd121134d19d3398eea267620c1b65cfc4db6a699ac1dd11218503100` |

[4.0.4 larger view before](hot01-production/404-before.png) · [4.0.4 larger view after](hot01-production/404-after.png) ·
[4.7 larger view before](hot01-production/47-before.png) · [4.7 larger view after](hot01-production/47-after.png)

The 4.7 captures come from the equivalent 121-static-row fixture at
`c137324676d6c26af79902547af4fe0f18a0d1fd`. The timings use the 121-row
fixture with repeated authored rows generated by a loop on both engines.

The existing direct package suite passed all seven stages on both engines,
including ordinary Play, native runtime and graphics. Pinned 4.7 editor
interaction and format/refocus probes, pinned routine smoke, diff checks,
TypeScript and 30 policy tests passed. The pinned scene-borrowing editor
probe passed 66 checks, 15 restart checks and saved-scene rendering. Those
regressions ran with addon files matching the production acceptance. The broad 4.0.4 distribution run
stops at `examples/inventory/Row.gogo:7:5: type is not a Gogo plain-data shape`
on the candidate and unchanged main `b7cfed6724aa79353081afd15d11404c34ad0d2c`.
The focused resource-pack proof above runs independently of that fixture.
The existing broader E08 and mapped Card failure records were preserved.

Fresh macOS and manual interactive smoke were untested. Remote debug,
general native script replacement and a standalone executable export were
outside the verification scope. The packed-game check used Godot resource
packs and no export-template executable.
