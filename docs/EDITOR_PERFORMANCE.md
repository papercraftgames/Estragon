# Gogo editor interaction work — EDIT-PERF #245

The editor separates source revisions from caret/selection/scroll changes. Ordinary caret hints use the owned highlighter's tolerant lexical cache and only request semantic information for an actual callable or the reserved/native `id` distinction. They do not parse the whole document to decide that there is no hint. Warm hints, repeated completion, tab changes and unchanged idle buffers do not compile or write generated output.

Completion retains declarations, source-only component IDs/diagnostics, Script/native metadata, known disk text, and bounded row-specific layout aliases within the exact document/dependency context. Authenticated live Gogo buffers override saved text, including unsaved imported models. Real source edits/path/filesystem/scene changes invalidate the relevant source context; explicit filesystem invalidation discards borrowed disk and native metadata. Native base dictionaries are copied before adding Script fields, so cached declarations cannot leak into sibling types. Lexical absence of a `layout` declaration skips its parser; actual layouts retain the existing lexical scope and row semantics.

Ordinary keys first consult the shared lexical tag-name/selection span; only a potential paired-name edit scans pairs. Retained empty-name intermediates and native cut/paste remain supported. A burst of text notifications and automatic completion coalesce through the existing short idle timer; explicit completion remains synchronous. Caret notifications during an edit do not synchronously rebuild semantic declarations. Typing diagnostics and completion share the exact revision's source-only component analysis; the compiler's existing index can consume the already parsed Source/module. Hidden changed buffers keep syntax work pending until authenticated activation. Obsolete revisions cannot publish stale diagnostics: only the latest stored text is analyzed synchronously on the native main thread. Diagnostic gutters clear immediately on edit and repair normally. Close/disable disconnect owned callbacks, release document entries/caches and stop the timer; reopening/re-enabling rebuilds fresh state.

Switching native script tabs updates generated-editor protection without scheduling a saved-source build. Actual save/filesystem changes still schedule the existing native build. Explicit save-before-Play remains synchronous and authoritative: it saves/verifies current Gogo buffers and performs transactional actual-path semantic validation/rollback. Editor caches never authorize Play. Formatting, paired tags, component imports, lookup, native highlighting and generated output/UID/maps keep their existing contracts.

## Profiling and reproduction

`addons/estragon/editor/profile.tres` is an opt-in Resource. `set_enabled(true)`, `reset()` and `snapshot()` record bounded timings/counters without product logging. Disabled interaction profiling performs no clock reads or sample allocation. Read enabled state through `is_enabled()` so GDScript does not resolve a const Resource property statically. Counts cover caret hints, declaration/index misses, syntax revisions, layout parsing, native reflection, Script reads, project-item discovery, highlighter rebuild/line work, association refresh, and builds/scans. Profiling is separate from runtime composition profiling.

Run the opt-in collector on a clean committed source checkout with official Linux4.0.4/pinned4.7, isolated self-contained settings, Xvfb/software Mesa and a new absolute output:

```sh
COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 xvfb-run -a \
  corepack yarn@1.22.22 node --experimental-strip-types tools/check-editor-performance.ts \
  --engine 4.0.4=/absolute/official/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/absolute/pinned/Godot_v4.7-stable_linux.x86_64 --output /absolute/new-edit-perf
```

The same direct-Yarn consumer contains the ordinary Counter, a deterministic251-line/240-Text GGX document and a similarly sized ordinary GDScript comment fixture. Source hashes/size and actual engine/CPU/backend are recorded. `--baseline` collects the same phases without optimization work-count expectations; use the recorded pre-fix commit for a before comparison. `--disabled --baseline` exercises an addon-disabled control; its native crash/limitations are separate evidence, not a claimed passing latency baseline. The dependency is indexed at initial import, then its unsaved fields are edited through authenticated native tabs. The large document supplies interaction, real-key, paired-key and diagnostic revision probes; subsequent save/dependency/lifecycle probes retain a smaller one-child GGX with the same imports. No external GogoDemo is required or modified.

Actual native typing records both immediate dispatch and the full processed input frame, plus deterministic no-whole-document-work assertions. Synchronous input-dispatch measurements and addon callback samples are separate: CodeEdit can emit caret callbacks on the next native event/frame, so direct `Input.parse_input_event` duration alone is not the addon latency. Raw samples, medians/p95/max, deterministic work counts and cold/typing/completion/tab phases are retained. Warm samples are not presented as cold-analysis guarantees. Source-only syntax feedback and the first explicit semantic request can still block the main thread on large documents; report those observed maxima and the native Script/reflection constraints rather than hiding them in warm averages. No worker thread touches SceneTree/resources and no external language server or second compiler is introduced.

These local opt-in experiments do not expand routine <=60-second CI, release gates, platform or engine budgets. Linux/Xvfb results do not prove the reported macOS beachball fixed. Actual macOS reproduction, the exact user Godot version/hardware/GogoDemo, physical mouse interaction and other platforms remain UNTESTED. See the issue/PR and [source-qualified evidence](evidence/EDIT_PERF_INTERACTIONS.md) for before/after results, failed native controls and remaining costs.

The separate pre-existing Godot4.0.4 Script-path loss after removing all GGX dependencies is tracked in [#247](https://github.com/papercraftgames/Estragon/issues/247). It reproduces with the pre-fix artifact and is not certified fixed here. See the evidence report for failed/interrupted controls and exact installed-source qualifications.

## EDIT-PERF-02 — background content checks

Filesystem/source notifications and save-external-data callbacks coalesce through the existing timer. On an unchanged return to the application, saved-byte SHA256 witnesses and source/dependency/UID/global-class inventory comparisons preserve caches and skip compilation, scene/generated refresh, writes and addon rescans. Notification flags and modification times never authorize a skip. Static transitive Script/resource preloads, including GGX expression islands, import/UID metadata, configuration and compiler-expected generated code/maps are observed. Dynamic runtime-computed paths are not a watcher contract. Checks scale with source inventory/dependency bytes, so reference timings are not a universal project-size guarantee.

Actual changes invalidate affected cached documents and build normally; global-name/inventory/UID identity changes can affect all contexts. Source deletion/rename retires only artifacts owned by earlier successful builds in the current addon session, within the existing transaction. Deferred output scans flush once; their unchanged notification cascade does not rebuild. Failed attempts remember attempted inputs rather than concurrent post-failure bytes, retain diagnostics, and retry after a relevant change. Saved-project build reports do not swallow current unsaved-buffer typing diagnostics.

Explicit save/Play remains unconditional: save and verify latest buffers, compile and validate actual native paths, preserve transactional rollback and cache identity. Background witnesses never authorize Play or weaken fail-closed behavior. Native cache/resource validation errors retain their normal path. No worker, watcher, second compiler/LSP, per-frame poll or new product scheduler/process is added.

The opt-in collector adds `--focus`; run under isolated Linux Xvfb with xdotool, xwininfo/xmessage and Openbox available to the TypeScript controller. It verifies actual application activation, X11 window ancestry and native focus signals. The engine child still has an empty contributor-tool PATH. `--baseline --reference-package /absolute/packed/package-manifest.json` installs a preserved artifact without conflating driver/payload identities. `--focus --baseline --disabled` is the Gogo disabled control; if it crashes natively, retain failure rather than claim zero cost. `--control-gd` with those flags supplies a native-default ordinary-GDScript-only control, without Gogo extension registration or optional idle-render capture. These controller processes are test tooling only.

See [before/after timings, work counters, exact commands, failed attempts and remaining platform/engine limits](evidence/EDIT_PERF02_REFOCUS.md). Only official Linux4.0.4/pinned4.7 are freshly checked; no macOS fix, manual interactive smoke, extra CI/release gate or owner physical-key requirement is claimed.

## EDIT-PERF-03 — native formatting and post-format refocus

Formatting retains the existing structural parser, suite/refusal rules and leading-whitespace-only contract. The formatter reuses that parse's exact code tokens and indexes physical indentation boundaries once. Native patching maps caret/selection columns by changed row and applies one native line mutation per edited row in one undo operation. Comments, strings, meaningful markup text, physical rows, multiple-carets/refusal, scroll and indentation preferences retain their native formatter contracts.

Each owned Gogo document retains one exact source/path/indentation-settings format report. Exact no-op/refusal hits skip equivalent parsing; successfully applied normalized text seeds the exact idempotent no-op report. New source/settings miss the cache. The formatter never auto-saves, accepts a caret-merge mutation or treats arbitrary whitespace as executable equivalence. A changed action enters the existing logical revision path once; deferred diagnostics/highlighting still operate on the exact current revision. Cold first parses and deferred feedback can exceed50ms on larger files, even when warm repeats are cheap.

The measured necessary saved-change bottleneck was repeated Script dependency tokenization. The existing build service now accepts a plugin-owned bounded exact-text lexical reference cache. It stores only decoded literal/class-name syntax; generated-relative paths, global class names and UID mappings resolve fresh on every call. Diagnostic positions are copied for each consumer. Explicit Play still compiles the full project and requires actual-path validation. The revised HOT-01 warm save path below may reuse compiler output from unchanged inputs. Publication, cache identity and transactional rollback retain their existing guarantees. Repeated settled refocus keeps #249's no-change behavior.

Use `tools/check-editor-performance.ts --format` in the documented isolated approved Linux/Xvfb/Openbox environment for actual menu/Ctrl/Meta actions and format→idle→application-refocus probes. `--format --format-saved-only` isolates the saved-change stage during development. `--baseline --reference-package /absolute/packed/package-manifest.json` compares preserved instrumented bytes with a separately identified driver. Existing #245/#249 and native formatting/current/main Play/rollback/repair suites remain opt-in relevant regressions; routine CI/release gates are unchanged. [Exact before/after distributions, source qualifications, failures and platform limits](evidence/EDIT_PERF03_FORMATTING.md). No fresh macOS or manual interactive smoke claim is made.

## HOT-01 warm builds

The editor retains the last successful compiler results, range-map bytes
and observed metadata inputs. A saved revision reuses results outside the
transitive affected set. Changed source text and recorded metadata reads
and resolved preload edges identify importers. Inventory, project settings,
global-class resolution, external dependencies or generated-output
divergence can force a wider rebuild. Compiler reuse requires current
metadata Script identity and matching native source where the frontend
consulted a native Script.

The background detector still hashes the project inventory and known
dependency bytes for exact change detection. It passes the observed inventory
to the build to avoid repeating discovery within that save. Warm builds
continue to validate each actual native Script path. Source bytes and a
cached Script reference alone cannot establish a valid native compilation
generation. Explicit Play always obtains a fresh source snapshot, compiles
and validates before starting the game.
[Measured costs and remaining limits](evidence/HOT01_REFRESH_BOUNDARIES.md)
