# HOT-01 native reload feasibility

[Issue #259](https://github.com/papercraftgames/Estragon/issues/259) · [ADR-0033](../DECISIONS.md#adr-0033--gogo-live-preview-uses-the-running-game)

**Historical feasibility.** The later [production delivery](HOT01_PRODUCTION.md) uses a shared presentation-data path that preserves the running Scripts. This report records the original native reload trials.

## Finding

Normal Gogo saves publish generated GDScript for subsequent Play. In both
isolated consumers, stock **Synchronize Script Changes** left the running
Gogo helper's old output in place. Typing again updated the model and still
rendered the old helper. Native explicit `reload(true)` updated live method
bodies but left existing composed output cached. A probe-only cache reset
and scheduling through the existing reconciler painted the new revision.

On 4.0.4, the reconciled Input preserved its instance, focus, caret and
one edit connection, yet typing again with the old binding could terminate
the game. Replacing the framework-owned binding restored two-way input and
one button handler effect. A separate application-owned captured Callable
still failed to respond in that session. The single-literal control reproduced the failure after reloading only Host.
The 4.0.4 debugger reported a break with no callback result even with the
Input binding rebuilt. Pinned 4.7 returned the captured
value `43` and preserved the corresponding input and handler behavior.

## Engine boundary

The 4.0.4 stock script-editor command defers reload of all loaded scripts on
the game side. Pinned 4.7 queues Script paths, validates the individual Script
and reloads the targets and inherited dependents. Saving a `.gogo` TextFile
and publishing the addon-generated `.gd` via its own transaction is a
different path. The observed stock saves did not update the game.
[4.0.4 Script Editor](https://github.com/godotengine/godot/blob/4.0.4-stable/editor/plugins/script_editor_plugin.cpp) · [Pinned Script Editor](https://github.com/godotengine/godot/blob/5b4e0cb0f/editor/script/script_editor_plugin.cpp) · [Pinned remote debugger](https://github.com/godotengine/godot/blob/5b4e0cb0f/core/debugger/remote_debugger.cpp)

`EditorDebuggerPlugin` and `EngineDebugger` can transport a bounded request
to the local debug game on both engines. The fixture accepts fixed phase
names and reads a fixed list of already-published generated Scripts. The
public `reload(true)` call mutates each live Script individually. An
editor-side transaction supplies validated files but cannot roll back a live
game's native Callable references, and three successful reload return codes
did not establish safe continuation on 4.0.4.
[Godot 4.0 debugger session](https://docs.godotengine.org/en/4.0/classes/class_editordebuggersession.html) · [Godot 4.0 EngineDebugger](https://docs.godotengine.org/en/4.0/classes/class_enginedebugger.html) · [4.0.4 native reload](https://github.com/godotengine/godot/blob/4.0.4-stable/modules/gdscript/gdscript.cpp)

The 4.0.4 lambda Callable stores a native function pointer, and the native
function destructor frees its nested lambdas. The pinned compiler collects
replacement information and updates function references where it can match
them. That matches the engine-specific difference observed in this probe.
It does not establish safety for arbitrary structural, schema, coroutine or
ordinary body edits on pinned 4.7.
[4.0.4 lambda Callable](https://github.com/godotengine/godot/blob/4.0.4-stable/modules/gdscript/gdscript_lambda_callable.cpp) · [4.0.4 function lifetime](https://github.com/godotengine/godot/blob/4.0.4-stable/modules/gdscript/gdscript_function.cpp) · [Pinned compiler](https://github.com/godotengine/godot/blob/5b4e0cb0f/modules/gdscript/gdscript_compiler.cpp)

## Owner decision

Choose whether HOT-01 may make running-game reload a capability-gated feature
on pinned 4.7 while retaining ordinary build and Play on 4.0.4, or keep
the two-engine hot-reload requirement and approve a separate feasibility
slice that swaps render bodies without replacing Scripts that own live
application Callables. Even the 4.7 option needs a session-scoped commit
protocol, explicit rejection rules and the remaining stateful acceptance.
The public API offers no way to enumerate and safely replace every Callable
retained by application objects or by other Scripts.

The fixture and runner are contributor-only. The release addon, runtime,
compiler and ordinary Play paths are byte-for-byte the base source.
Until a production path is accepted, run the game again to see a saved Gogo
edit. Stock synchronization is insufficient for the observed Gogo workflow.

## Reproduce

Run from a clean Linux x86-64 checkout with Xvfb, Openbox and a fresh
absolute output path. The runner checks the approved engines by version
and binary SHA, installs via Yarn directly under `node_modules`, isolates
editor settings, and hashes package files before and after use.

```sh
export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine404=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64
engine47=/evidence/engine47/Godot_v4.7-stable_linux.x86_64

hot_probe() {
  xvfb-run -a sh -c 'openbox >/tmp/hot01-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types tools/check-hot-reload.ts "$@"' sh "$@"
}

hot_probe --mode literal --engine "4.0.4=$engine404" --engine "4.7=$engine47" \
  --output /evidence/hot01-literal
```

Use `--mode stock`, `--mode retained` or `--mode fresh` for the other paths.
Without a mode, the runner executes all four cases. It retains observations
and captures under each engine and mode, uses a nonzero exit for native
errors, and does not treat a fixture completion marker as product success.
An editor run with a failed child may still write the after-reload
observation. Inspect `editor.json`, `editor.log` and `observations.json`.

## Recorded results

The stock, retained and fresh controls ran from clean source
`7966f03f3e72a6874025924c99aabe203c4dc50a`. The single-literal comparison ran
from clean `0d68506a52def5a60422ec80f2b76f965abaf12d`, based on main
`9d2886af57670129b7459a06040d5ad52cda3861`. Both literal runs installed tarball
`c55224de2a0a3278c4de8419133d155af350313786a3f1ee564ceded26652f6d`.

| Probe | Official 4.0.4 | Pinned 4.7 |
| --- | --- | --- |
| Stock sync after real Gogo save | Old code and view. Existing input works. | Old code and view. Existing input works. |
| Reload Base, Leaf, Host and keep mounted binding | All three reloads return OK, new view renders, next input terminates the game. | All three reloads return OK, new view renders, input updates the model and handler fires once. |
| Same revision with rebuilt Input binding | Input works, application-owned Callable does not reply. | Input works, application-owned Callable returns 43. |
| Only change a GGX text literal in Host and rebuild the binding | Host reload returns OK, updated view renders, input works, the application-owned Callable breaks in the debugger. | Host reload returns OK, updated view renders, input works and the application-owned Callable returns 43. |

All completed post-refresh frames retain the game PID, host, keyed Input,
native LineEdit, button and imported child IDs. Before the second typed
character, navigation remains on page 3 and `Typxed` is focused at caret 4.
The fresh binding uses a new binding record and still has one edit listener.
The 4.0.4 retained trial reports a fatal native bounds error and signal 4.
The 4.0.4 stock control also reports baseline editor coroutine resume and
disconnect diagnostics at Play startup, so its runner stage stays failed
despite the stock control completing normally. Those startup messages alone
are separate from the runtime reload failure.

| Approved Linux binary | SHA-256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

Single-literal save initiation to observed updated rendered frame was 4,343 ms
on 4.0.4 and 2,043 ms on 4.7. The existing publication was observed at
4,042 ms and 1,543 ms respectively. These are individual test observations
including test settling, editor compilation and local debugger round trips.
They do not isolate runtime work or establish interactive latency for larger views.

[4.0.4 before](hot01/404-before.png) · [4.0.4 after typing into the rebuilt Input](hot01/404-after.png) ·
[4.7 before](hot01/47-before.png) · [4.7 after typing into the rebuilt Input](hot01/47-after.png)

`bun install --frozen-lockfile`, `bun run check` (TypeScript and 30 policy
checks), `git diff --check`, and `tools/check-routine-smoke.ts --engine
4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output
/evidence/hot01-smoke` through Yarn and Node type stripping passed.
The probe changes no compiler/runtime, shipped files, or routine checks.
Production auto-delivery, repeat/no-op/invalid repair, keyed structural
changes, schema gating, external edits, restart recovery, export and
representative larger-view performance remain unverified for HOT-01.
Fresh macOS and manual interactive smoke were untested. The existing E08
and mapped Card failure records remain in place.
