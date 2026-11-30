# Gogo editor interaction work — EDIT-PERF #245

The editor separates source revisions from caret/selection/scroll changes. Ordinary caret hints use the owned highlighter's tolerant lexical cache and only request semantic information for an actual callable or the reserved/native `id` distinction. They do not parse the whole document to decide that there is no hint. Warm hints, repeated completion, tab changes and unchanged idle buffers do not compile or write generated output.

Completion retains declarations, source-only component IDs/diagnostics, Script/native metadata, known disk text, and bounded row-specific layout aliases within the exact document/dependency context. Authenticated live Gogo buffers override saved text, including unsaved imported models. Real source edits/path/filesystem/scene changes invalidate the relevant source context; explicit filesystem invalidation discards borrowed disk and native metadata. Native base dictionaries are copied before adding Script fields, so cached declarations cannot leak into sibling types. Lexical absence of a `layout` declaration skips its parser; actual layouts retain the existing lexical scope and row semantics.

A burst of text notifications coalesces through the existing short idle timer. Caret notifications during an edit do not synchronously rebuild semantic declarations. Typing diagnostics and completion share the exact revision's source-only component analysis; the compiler's existing index can consume the already parsed Source/module. Hidden changed buffers keep syntax work pending until authenticated activation. Obsolete revisions cannot publish stale diagnostics: only the latest stored text is analyzed synchronously on the native main thread. Diagnostic gutters clear immediately on edit and repair normally. Close/disable disconnect owned callbacks, release document entries/caches and stop the timer; reopening/re-enabling rebuilds fresh state.

Switching native script tabs updates generated-editor protection without scheduling a saved-source build. Actual save/filesystem changes still schedule the existing native build. Explicit save-before-Play remains synchronous and authoritative: it saves/verifies current Gogo buffers and performs transactional actual-path semantic validation/rollback. Editor caches never authorize Play. Formatting, paired tags, component imports, lookup, native highlighting and generated output/UID/maps keep their existing contracts.

## Profiling and reproduction

`addons/estragon/editor/profile.tres` is an opt-in Resource. `set_enabled(true)`, `reset()` and `snapshot()` record bounded timings/counters without product logging. Disabled profiling performs no clock reads or sample allocation. Read enabled state through `is_enabled()` so GDScript does not resolve a const Resource property statically. Counts cover caret hints, declaration/index misses, syntax revisions, layout parsing, native reflection, Script reads, project-item discovery, highlighter rebuild/line work, association refresh, and builds/scans. Profiling is separate from runtime composition profiling.

Run the opt-in collector on a clean committed source checkout with official Linux4.0.4/pinned4.7, isolated self-contained settings, Xvfb/software Mesa and a new absolute output:

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 xvfb-run -a \
  corepack yarn@1.22.22 node --experimental-strip-types tools/check-editor-performance.ts \
  --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-edit-perf
```

The same direct-Yarn consumer contains the ordinary Counter, a deterministic251-line/240-Text GGX document and a similarly sized ordinary GDScript comment fixture. Source hashes/size and actual engine/CPU/backend are recorded. `--baseline` collects the same phases without optimization work-count expectations; use the recorded pre-fix commit for a before comparison. `--disabled --baseline` exercises an addon-disabled control; its native crash/limitations are separate evidence, not a claimed passing latency baseline. No external GogoDemo is required or modified.

Synchronous input-dispatch measurements and addon callback samples are separate: CodeEdit can emit caret callbacks on the next native event/frame, so direct `Input.parse_input_event` duration alone is not the addon latency. Raw samples, medians/p95/max, deterministic work counts and cold/typing/completion/tab phases are retained. Warm samples are not presented as cold-analysis guarantees. Source-only syntax feedback and the first explicit semantic request can still block the main thread on large documents; report those observed maxima and the native Script/reflection constraints rather than hiding them in warm averages. No worker thread touches SceneTree/resources and no external language server or second compiler is introduced.

These local opt-in experiments do not expand routine <=60-second CI, release gates, platform or engine budgets. Linux/Xvfb results do not prove the reported macOS beachball fixed. Actual macOS reproduction, the exact user Godot version/hardware/GogoDemo, physical mouse interaction and other platforms remain UNTESTED. See the issue/PR and [source-qualified evidence](evidence/EDIT_PERF_INTERACTIONS.md) for before/after results, failed native controls and remaining costs.
