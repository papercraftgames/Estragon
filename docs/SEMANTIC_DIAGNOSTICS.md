# Live semantic diagnostics SDK

LANG-DIAG-01 exposes the compiler's typing diagnostics to both the stock editor
and standalone Godot language workers. The worker loads
`editor/semantic_diagnostics.gd` from the project SDK and negotiates
`capabilities().version == 1`. The capability reports the running engine
version and build hash, coordinate encoding, and native and warning support.
Use one instance per project worker. The API is synchronous on that worker
and may start the same Godot executable for a native analysis turn.

## Snapshot and consumer example

Supply exact text for every authored input, including dirty dependencies and
ordinary GDScript. Use canonical `res://` paths and omit generated copies.
The SDK and resource root must have the same relative placement as in the
project being edited. The compiler resolves native imports from the generated
`<source-directory>/generated/<source-basename>.gd` path. Pass registered
authored global class names as a map to their authored document paths. The
consumer owns this inventory, including additions, removals and renames.
SDK-owned runtime scripts come from the selected installed SDK.

```gdscript
# Run on a project worker using the same Godot and SDK as the editor.
var service_path := sdk_root.path_join("editor/semantic_diagnostics.gd")
var api = load(service_path) if FileAccess.file_exists(service_path) else null
if api == null or api.capabilities().version != 1:
    return {"status": "capability_unavailable"}

# Keep this instance on the worker across requests.
var diagnostics = api.new()
var receipt: Dictionary = diagnostics.update(snapshot_id, {
    "res://app/Counter.gogo": {"text": counter_buffer, "revision": counter_revision},
    "res://app/Panel.gogo": {"text": dirty_panel_buffer, "revision": panel_revision},
    "res://app/PanelBase.gd": {"text": base_source, "revision": base_revision},
}, {
    "sdk_revision": verified_sdk_sha256,
    "project_revision": project_config_sha256,
    "global_classes": authored_global_classes,
    "warning_settings": {"unused_variable": 1},
    "native_profile": bare_native_context,
})
if receipt.status != "ok": return receipt
return diagnostics.analyze(snapshot_id, "res://app/Counter.gogo", is_superseded)
```

Use a fresh snapshot ID for each revision vector. Document revisions are
opaque, nonempty strings. The current snapshot and document revisions reject
conflicting bytes. The response carries the snapshot ID, selected document
revision, conservative dependency revision vector, exact inventory content
digest, engine identity and caller-supplied project and SDK revisions. The
optional warning settings are boolean or integer values keyed by a single
setting name underneath `debug/gdscript/warnings/`.

Coalesce rapid changes and prioritize the active buffer before dispatching.
The optional cancellation callable is polled between dependency steps and
while the native worker runs. Drop replies if the focused document, snapshot
or any document/dependency revision has changed. The compiler caches emitted
results against the exact subject, membership/global index and authored reads.
An identical inventory can also reuse its finished diagnostic result,
including undo back to the same texts. Per-phase timings in microseconds are
available on uncached replies. A cache hit carries the original sample and
`cached: true`. Keep worker instances single-thread-owned.

## Records and coverage

`status: "ok"` means the request produced a response. Every record includes
the authored path and revision, severity, message, origin, source range, and
location precision. Origins are `syntax`, `frontend`, and `native`.
Use zero-based UTF-32 code-point lines, columns and offsets with half-open
ranges. CRLF uses two offsets and one line break. Compiler-authored spans and
mapped native factory arguments have `range` precision. A parser can supply
a `point` for missing input. Godot's reload logger provides a line for
ordinary native errors and warnings, so those records use `line` precision.
Unmappable native messages appear in `native_details` without an authored
location. Native metadata retains the engine message, generated path and
line, severity and warning code where available. Typed GGX argument records
also include structured expected and actual types when Godot supplies them.

The compiler annotates its dynamically emitted `render_complete`, component
ID change and data-graph change declarations with Godot's local
`unused_signal` ignore. Their declarations and runtime emissions are still
ordinary native signals. Bindable setter signals are emitted explicitly.
Authored declarations keep the engine's warning settings, and unmapped
native diagnostics still appear in `native_details` when available.

Read both coverage fields before displaying a clean result. The Gogo frontend
can report a syntax or declaration error before native emission. Plain
`.gd` has `frontend: "not_applicable"`. Native `checked` means the engine
ran for the admitted profile. `not_run`, `unavailable`, `blocked` and
`incomplete` include a reason and the blocking path when known. An empty
record list with one of these states says nothing about the unchecked phase.
The frontend preserves its first authoritative error per document. Godot may
return several analyzer errors and warnings. A fatal native parse error can
prevent later checks. Native diagnostics are deduplicated and bounded.

## Native profile and execution boundary

The source frontend uses the same compiler phases and ClassDB contracts as
build. It uses source-only Script metadata for authored imports and reuses
already trusted SDK Script metadata for built-in controls. It covers
constructible tags and aliases, property and signal names, literal forms,
component IDs, supported bindings, layout and data checks. It can verify the
arity of a directly resolved named handler. Dynamic Callables and runtime
spreads retain their native/runtime contract. Inferred imported property
metadata can leave live coverage incomplete.

The pinned official Godot 4.7 engine can analyze typed emission and ordinary
GDScript in a temporary bare project. Its real analyzer checks `Material`
against `int` and handles Resource inheritance, null, enum and Variant
according to its own rules. A local debugger with break-on-error disabled
delivers genuine engine warnings to the same native logger. The older 4.0.4
API provides source frontend coverage. Other engine builds require a new
native-path audit before enabling the native profile.

Set `native_profile: true` when the actual project fits a bare GDScript
context with the supplied global classes and warning settings. Projects with
autoloads, extensions supplying additional classes, or unsupplied global
Script classes have partial coverage. The native worker uses the same
resource-relative locations and receives the compiled subject and reachable,
admitted Script dependencies. It never opens an application scene or invokes
a user script constructor, handler or initializer. Valid runtime-only calls
such as `load()` can remain in function bodies. The worker cannot analyze
an authored `@tool` script, static initialization, nonliteral or escaped
preload paths, external/UID paths, unmanaged resource preloads, raw strings
or dependencies outside the snapshot. These inputs produce an explicit
coverage limit. A missing dependency can therefore coexist with valid syntax.

Godot's `--check-only` first loads the script, and its analyzer can load
preloaded Resources. An isolated process by itself cannot prevent execution.
The SDK admits the full authored Script closure using the existing lexer
before staging it. Only literal paths into that closure or the bundled
trusted runtime are admitted. The private configuration contains no authored
autoload, extension, plugin or scene. The child main script belongs to the
SDK, captures native diagnostics, and exits. The editor never reloads the
application's live Script cache for typing feedback. [Godot reload and static initialization](https://github.com/godotengine/godot/blob/5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88/modules/gdscript/gdscript.cpp) · [Godot analyzer preload handling](https://github.com/godotengine/godot/blob/5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88/modules/gdscript/gdscript_analyzer.cpp)

Save and Play still use the full build and native actual-path validation
transaction. Runtime resource loads, user execution, runtime type/ownership
checks and scene behavior are verified by their normal paths.
