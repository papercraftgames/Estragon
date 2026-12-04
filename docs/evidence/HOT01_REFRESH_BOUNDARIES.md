# HOT-01 native render refresh

[Revised acceptance](https://github.com/papercraftgames/Estragon/issues/259) · [Editor contract](../EDITOR.md#gogo-live-view) · [Historical production proof](HOT01_PRODUCTION.md)

## Baseline and implementation

The direct-Yarn fixture follows GogoDemo's Home screen. It combines an
imported view, a named layout preset, a local style spread, a percentage
width, a text body, a named handler, keyed siblings and an observable Input
inside the same render method. The fixture also retains an application-owned
captured Callable and writes native input through LineEdit. The baseline
addon from merged PR #261 accepted the literal body save and published the
script, then reported restart required. The actual game still showed
`Body one` on both approved engines. [GogoDemo Home](https://github.com/resistdesign/GogoDemo/blob/main/app/Screens/Home.gogo)

Named render families and resolved importer relationships make it possible
to accept a compatible body without widening the application Script
replacement boundary. Warm compilation reuses results outside the affected
dependency closure. Native validation, data observation and Node identity
stay on Estragon's existing paths. [React Refresh runtime](https://github.com/facebook/react/blob/main/packages/react-refresh/src/ReactFreshRuntime.js) · [Vite HMR API](https://vite.dev/guide/api-hmr) · [TypeScript builder API](https://github.com/microsoft/TypeScript/wiki/Using-the-Compiler-API#writing-an-incremental-program-watcher) · [Flutter hot reload model](https://docs.flutter.dev/tools/hot-reload#how-it-works)

A detached implementation is ordinary GDScript. The compiler captures the
native function and its own emitted factories. Local state inside the
function is evaluated in its original order. The detached entry receives
the retained application receiver and arguments. The original generated
method and factory preserve native semantic checks during the saved build.
Detached bytecode refers to retained script aliases at their use sites.
The editor checks retained
code and dependencies, compiles the revision at its actual project cache
path, and sends the per-Play debugger a digest. The game checks the retained
receiver Script and artifact bytes, loads a fresh Script, and preflights
the full desired descriptions before committing the affected roots. Named
handlers still refer to the original receiver. Rewiring a direct path
relies on the existing binding manager to exchange the endpoint and
connection.

The native feasibility control loaded a new typed static render helper
on each approved engine. A closure from that helper and the untouched
application Callable both returned their expected values after a model
change. On 4.0.4, `Script.has_method()` returned false for the callable
static method. Both engines reported it in `get_script_method_list()`.
The transport uses that shared method inventory. Runtime file and rebuild
checks remain separate from the earlier unsafe live-`Script.reload(true)`
experiment. [Historical native Callable evidence](HOT01_NATIVE_FEASIBILITY.md)

## Reproduction

Use a clean, committed Linux x86-64 source checkout, Xvfb, Openbox,
xdotool, software Mesa and the official approved engine binaries. Choose
fresh absolute evidence directories.

```sh
bun install --frozen-lockfile
bun run check
git diff --check origin/main...HEAD

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine404=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64
engine47=/evidence/engine47/Godot_v4.7-stable_linux.x86_64

native_editor() {
  xvfb-run -a sh -c 'openbox >/tmp/hot01-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"' sh "$@"
}

native_editor tools/check-hot-reload.ts --mode product --revised --unaffected=10 \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-revised
native_editor tools/check-hot-reload.ts --mode product --large --scaling \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-revised-large
native_editor tools/check-hot-reload.ts --mode product --scaling --unaffected=50 \
  --engine "4.7=$engine47" --output /evidence/hot01-revised-scale-50
```

For the baseline reproduction, use the same committed driver and fixture in
an isolated checkout of `4d5f437` without any changes to its addon. Pass
`--baseline` instead of `--revised`. The opt-in test uses actual Main and
Current Play, Godot File > Save and native filesystem notifications. Its
observer reports rendered state and exercises input. The addon supplies all
refresh artifacts and revisions.

The recorded frame milestone is the game’s first `frame_post_draw` signal
after a successful retained commit. Editor receipt includes the return
debugger transport. The separate observer measurement also includes the
test's frame settling and screenshot. Recorded work counts distinguish
Gogo compiler reads and compiles from native actual-path validation, disk
publication and runtime property writes.

## Scope limits

Changes to ordinary program code and class shape, resource dependency
identities, incompatible preset interfaces, and receiver operations the
detached native compiler cannot preserve require restarting Play. The
runtime accepts a replacement receiver only while its launch Script is
resident. A runtime preflight failure keeps the last acknowledged view.
Detected failures after native commit starts retire the session and require
a restart. Application callbacks that cause external side effects remain
outside transactional rollback.

The warm pipeline still observes the project inventory and exact saved
bytes. Both native validation paths still validate every generated Script
on applicable saved builds. The engine offers no reliable validation
generation for retaining that result across saves. Compile reuse therefore
reduces Gogo compilation growth but leaves native validation proportional
to the project. Explicit Play remains a full native build. The known
4.0.4 broad distribution inventory failure, E08 and mapped Card records
remain historical limitations. No fresh macOS, manual interactive smoke
or standalone executable export is included.

## Warm transaction controls

The [warm publication fixture](hot01-refresh/warm-publication.gd.txt) uses
the same build service and saved-byte witness as the editor. It checks no-op
reuse, dependency body and interface changes, cold byte and map equivalence,
stale cached bytecode, generated file divergence, rollback, repair, rename
and config-driven inventory changes.

```sh
probe=$(mktemp -d)
cp -R addons "$probe/addons"
cp docs/evidence/hot01-refresh/warm-publication.gd.txt "$probe/probe.gd"
printf 'config_version=5\n' > "$probe/project.godot"
"$engine404" --headless --path "$probe" --script probe.gd
```

Use a fresh directory for pinned 4.7. Both engines reported 13 successful
assertions at `aa34425`. The deliberately invalid dependent return type
produced the expected native diagnostic and left the old script working.
The existing frontend and native publication suite passed both engines at
the same source. It retained the historical inherited-field initialization
limitation.

## Performance investigation

A six-save merged-main control with ten unrelated sources took
7,504 ms p50 and 8,190 ms p95 on 4.0.4 and 1,560 ms p50 and 1,813 ms p95 on
4.7 from invoking native Save to the test's rendered observation. Those
samples include observer settling and capture, and omit tab navigation.
The baseline addon has no first-draw instrumentation.

A paired native profile isolated 4.0.4 frontend validation as the largest
cost. In three staged runs the validator originally took 4.73–5.41 seconds
per compile. Its fallback signal reflection lexed the same source once for
each queried native signal. Exact-source token reuse reduced the complete
warm frontend to 421–453 ms in the focused two-warm-sample probe. The
probe uses the same imported fixture and an already seeded compiler
snapshot. This is stage timing, independent of saving or game rendering.

Earlier 4.7 scaling measurements at `33bf50f` took six identical imported
text edits per source count. All samples compiled the edited leaf and its
importer. The editor reused the other outputs and wrote two files per save.

| Unrelated sources | Compiled / reused / validated | Save to first draw p50 / p95 |
| --- | --- | --- |
| 10 | 2 / 11 / 13 | 1,223 / 1,340 ms |
| 50 | 2 / 51 / 53 | 1,209 / 1,485 ms |
| 100 | 2 / 101 / 103 | 4,493 / 4,843 ms |

At 100 unrelated sources a representative sample spent 3,398 ms in graph
ordering, 719 ms compiling and 329 ms validating actual paths. Resolved
graph-edge reuse now avoids repeated lexical work for unchanged generated
Scripts. The latency targets remain open. The reported milliseconds
are from an isolated Linux Docker/Xvfb environment with software Mesa.

## Paired editor and game observations

At clean `33a6934d3fe43fdc0b18e266540979343631d96a`, both engines
passed the revised direct-Yarn editor sequence and the resource-pack
runtime. The script was loaded through the game’s local debugger-managed
revision path. The test preserved host, Input, native LineEdit, focus,
caret, navigation, listener count and the captured application Callable.
A native edit after rewiring reached the new model field and recomputed
the body. A deliberately invalid length in one root withheld the other
root's valid edit. Repair applied the pending body without restarting.
Normal Current Play after opt-out opened the latest saved build. The
package contained 110 unchanged canonical addon UIDs.

| Approved Linux engine | Timed saves | Save to first draw p50 / p95 | Save to observer p50 / p95 | Warm Stop/Play to ready |
| --- | ---: | ---: | ---: | ---: |
| 4.0.4 official | 12 | 1,440 / 1,771 ms | 1,584 / 1,932 ms | 5,295 ms |
| 4.7 pinned | 12 | 1,434 / 1,732 ms | 1,633 / 1,957 ms | 2,678 ms |

The 12 saves mix scalar edits, keyed insertion/reorder, repair, preset
defaults, computed text, binding rewiring and reversion. The imported text
control is listed separately in the scaling results because its save
sequence differs. Neither engine met the 500 ms typical or 1 s p95 target
on the representative fixture. Native reconciliation performed one
render for ordinary scalar revisions. Compiler and editor work dominated.

[4.0.4 before](hot01-refresh/404-before.png) · [4.0.4 after](hot01-refresh/404-after.png) · [4.0.4 samples](hot01-refresh/404-samples.json)
[4.7 before](hot01-refresh/47-before.png) · [4.7 after](hot01-refresh/47-after.png) · [4.7 samples](hot01-refresh/47-samples.json)

The fixture exercises the same authoring patterns as GogoDemo's Home
screen. A live run of the complete GogoDemo application, macOS owner
reproduction and UID remapping were outside this fixture. The focused
review below adds paired debugger pause and rapid in-flight coverage.
Native validation scaling and the latency targets remain open.

The same revised editor and resource-pack sequence passed again on both
engines at `ebfd83cad05d788d82cff6edb5f86dfc1599a1e4`, which adds
transitive native-script dependency edges to refresh compatibility. At
that source the existing direct-package suite passed all seven stages on
both engines. The pinned saved-format and actual X11 refocus integration
also passed. The following one-line module-path guard at `b6000f2` passed
native parsing on both engines.

```sh
native_editor tools/check-package.ts --direct-only \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-package
native_editor tools/check-editor-performance.ts --format --format-saved-only \
  --engine "4.7=$engine47" --output /evidence/hot01-format
corepack yarn@1.22.22 node --experimental-strip-types tools/check-compatibility.ts \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot01-compiler
corepack yarn@1.22.22 node --experimental-strip-types tools/check-routine-smoke.ts \
  --engine "4.7=$engine47" --output /evidence/hot01-smoke
```

The repeat run measured 1,669 / 2,069 ms save-to-first-draw p50 / p95
on 4.0.4 and 1,347 / 1,668 ms on 4.7, over the same 12 saved edits. Its
warm Current Play ready times were 5,206 and 2,502 ms, respectively.

The 4.7 fixture observed an additional editor-buffer limitation. The
external save removed keyed row A and the game freed it. Reopening Host
through the native FileSystemDock then returned cached text from before
that external edit. The subsequent editor save contained row A again,
and the renderer created a new native instance for its returned key.
The after capture shows that later save. The focused review correction
below covers the addon path.

A separate six-save run at `33a6934` mounted 121 Text nodes in the
imported view. Save-to-first-draw p50 / p95 was 1,984 / 2,202 ms on
4.0.4 and 1,449 / 1,545 ms on 4.7. Each engine compiled two sources,
reused one source, validated three native paths and wrote the generated
script and its map for each edit.

## PR #263 focused review

The baseline driver at `fac79e4` retains the reviewed addon from
`a39a520`. On pinned Linux 4.7 it reproduced two failures in the running
game. Removing an explicit Text background left the old paint on the
same native Text. Editing Lazy, whose Script was absent from the game's
resource cache, then prevented a compatible edit to mounted Host. In both
cases the native editor had already published the generated GDScript.

The correction records native paint values when declarative writes take
ownership. Omission restores the prior value when the native property
still holds the last authored value. The existing spread fallback remains
available. For refresh delivery the game checks each module against the
receiver and dependency Scripts from launch and reports deferred families
alongside the transaction result. The editor retains the prior acknowledged
fingerprints for those families. The game preflights the eligible roots
together. A deferred module can first load through ordinary game navigation
from validated disk output. A resident Script created from a newer version
keeps that version until released or Play restarts.

On pinned 4.7 a plain stock TextFile reproduced the stale buffer and
overwrote newer bytes on ordinary Save when the external write preserved
the file timestamp. Estragon's Gogo tab guard compares text on association
and on observed source changes. A clean Gogo tab reopens with the current
disk text, and ordinary Save and the Play build use that text. When the
buffer is dirty, the pre-Play guard preserves the unsaved text and newer
disk bytes while reporting the conflict. Godot exposes no cancellable
addon callback before ordinary Save, Save All or native save-before-running.
The native run path invokes autosave before the addon build hook. Copy dirty
edits aside, reopen the newer file and merge before Save or Play after an
external change. [Pinned Godot timestamp detection](https://github.com/godotengine/godot/blob/5b4e0cb0f/editor/script/script_editor_plugin.cpp#L803) · [Pinned Godot Save paths](https://github.com/godotengine/godot/blob/5b4e0cb0f/editor/script/script_editor_plugin.cpp#L2417) · [Pinned Godot Run order](https://github.com/godotengine/godot/blob/5b4e0cb0f/editor/run/editor_run_bar.cpp#L318)

```sh
# With the native_editor function and engine paths from Reproduction.
native_editor tools/check-hot-reload.ts --mode product --review \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot263-review
native_editor tools/check-hot-reload.ts --mode product --scaling --unaffected=100 \
  --engine "4.0.4=$engine404" --engine "4.7=$engine47" --output /evidence/hot263-scale
# At fac79e4, use --review-baseline and pinned 4.7 for the two reproductions.
```

The focused run at `cdb3742` passed 24 checks on official 4.0.4
(`fc0b241c9`) and 26 on pinned 4.7 (`5b4e0cb0f`), including the
pinned-only stock TextFile control. The rendered fixture exercised lazy
first load and revisit, dependent incompatibility and repair, coalesced
in-flight saves, debugger continuation, same-timestamp Gogo reopening,
ordinary Save followed by native Current Play, and the pre-Play conflict
guard. The package SHA-256 was
`fd0034229a9234b0f292c2b6304160bd78689a9675e591bbf535f1ecbae7602c`.
The unchanged `--revised --unaffected=10` sequence passed 42 checks and
the exported resource-pack runtime on each engine at `45d50ac`,
including spread fallback, multi-root preflight and repair, and Current
Play after opting out.

The graph stage previously shared a 128-entry lexical cache between
generated and transitive native scripts. Filling it could invalidate every
entry at once. The revised build keeps separate bounded caches, evicts one
entry at a time, and shares resolved closures inside each transaction.
Resolution against native class and UID identities still runs on current
inputs. Actual-path native validation and explicit Play retain their
existing requirements.

Six warm Leaf saves per engine with 100 unrelated Gogo sources measured
the stages below. Each entry is p50 / p95 in milliseconds. The previous
run used `ebfd83c`, and the correction used `45d50ac` in the same Linux
Docker/Xvfb environment. Each save compiled two sources, reused 101,
validated 103 native paths and wrote two outputs. A six-sample nearest-rank
p95 is the slowest sample. [Previous scaling run](https://github.com/papercraftgames/Estragon/pull/263#issuecomment-7392320949)

| Stage | 4.0.4 previous | 4.0.4 correction | 4.7 previous | 4.7 correction |
| --- | ---: | ---: | ---: | ---: |
| Save to first draw | 1,313 / 4,005 | 1,374 / 1,639 | 1,094 / 2,781 | 1,172 / 1,328 |
| Graph ordering | 29 / 2,634 | 30 / 37 | 19 / 1,833 | 22 / 35 |
| Gogo compile | 721 / 1,081 | 801 / 948 | 448 / 461 | 507 / 537 |
| Actual-path validation | 124 / 148 | 134 / 157 | 228 / 245 | 253 / 348 |
| Event to build | 190 / 225 | 191 / 263 | 201 / 206 | 200 / 204 |
| Background snapshot | 21 / 24 | 24 / 25 | 12 / 13 | 14 / 17 |
| Publication staging | 29 / 35 | 29 / 36 | 25 / 27 | 29 / 35 |

The graph outlier disappeared in this repeat. Compilation, event delivery
and native validation account for most of the remaining measured time.
The subsecond target, full GogoDemo, fresh macOS, UID remapping and manual
interactive visual smoke remain open or unverified. The direct-Yarn
fixture used actual rendered Linux editor and game runs.
