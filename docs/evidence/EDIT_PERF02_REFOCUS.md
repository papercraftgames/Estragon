# EDIT-PERF-02 #249 — application refocus and saved-content background checks

Current direction follows owner-merged EDIT-PERF PR #248/main `f54866b59ad57c1c53a0c61493ea25884f58cc78`. The owner reports #245's ordinary editing improvements working on macOS; this effort addresses background work on focus return. **The macOS focus stall is not certified fixed here.** Only official Linux 4.0.4 and pinned 4.7 are exercised.

## Attribution and change

Actual X11 focus transitions between the Godot editor and a separate xmessage application cause native filesystem notifications on unchanged projects. The preserved instrumented baseline executes a full Gogo project build after every measured return, including `sources_changed(false)`, and performs one or two blanket editor invalidations per return. Tab switches and fabricated focus signals are not substituted for this proof. Callback-burst stress is reported separately.

The addon now coalesces those existing background notifications on its existing timer and compares saved bytes before doing expensive work. It discovers the authored source inventory, checks SHA256 for sources, configuration, static transitive Script/resource dependencies (including GGX expression islands), registered global Script metadata, UID mappings/sidecars/import settings, and verifies compiler-expected generated code/map hashes. A timestamp or the sources_changed boolean never suffices. Mixed Gogo dependency imports use compiler Code spans and the existing lexer; no regular-expression source rewriting, second compiler, watcher, worker, LSP or new product process is introduced.

Unchanged checks preserve document caches and skip native compilation, generated preparation/refresh, scene refresh, writes and addon rescans. Changed paths invalidate affected cached declarations/project metadata; inventory/global-name changes invalidate potentially affected documents. The ordinary engine scanner still runs. Warm frame gaps and focus-delivery timing include native engine/rendering costs and are kept separate from addon callback times; neither all native time nor every remaining stall is assigned to Estragon.

A before-build witness records the attempted inputs. Generated expectations come from the actual compiler's staged bytes, not a post-build reread that could bless corruption. An unchanged failed background attempt keeps its diagnostic and is not repeated until an observed input/artifact changes. Concurrent edits are not recorded as if validated. GGX attribute/child/text expression islands and layouts are walked through compiler syntax nodes so literal preloads inside GGX remain observable. Static dependency edges are reused by content and obsolete edges pruned. Missing/resolved/remapped UID references remain observable. Native global-class paths naming generated Gogo are normalized to authored input so successful output writes do not become new input changes.

Source deletion/rename retires only artifacts proven owned by an earlier successful build in the current addon session, within the existing stage/backup/publish/rollback transaction. It does not sweep arbitrary generated directories. Delayed output scans are flushed once when the filesystem is free; their notifications do not trigger another unchanged build. Explicit save/Play always saves/verifies current buffers and performs the original mandatory actual-path native semantic validation/rollback, including unchanged source. The background witness never authorizes Play.

## Procedure and limitations

The opt-in `tools/check-editor-performance.ts --focus` collector uses the existing bounded editor profiler, isolated self-contained settings and direct immutable Yarn installation. The TypeScript test controller uses xdotool/X11 under isolated Openbox and a separate xmessage process; it checks actual focus window ancestry and native root focus signals. No controller runs in normal editing. Official Linux engines only, Xvfb/software Mesa, LP_NUM_THREADS=2, recorded CPU/renderer/binary/package hashes. Same Counter, deterministic 251-line, 240-Text GGX and similarly sized ordinary GDScript fixture are used before/after; Model/Script/resource fixtures supply correctness probes.

The fixture records repeated no-edit focus-out/in on each document, native focus/controller traces, frame-gap samples and addon counters. External changes are written by the TypeScript process. Cases cover same-timestamp Gogo edits, unchanged unsaved consumer completion after Gogo/Script metadata changes, resources/config, unrelated files, source create/delete/rename, expected generated code corruption/missing maps, bursts, invalid source/repair and unconditional explicit validation. #245 key/pair/diagnostic/lifecycle proof and real current/main Play/formatting regressions run separately on both engines.

Static imports/resources/global metadata are observed; arbitrary runtime-computed load paths are not an external watcher contract. Hashing/discovery is proportional to the saved dependency graph and source inventory, and may cost more on larger/slower projects. Native engine filesystem scans/rendering remain outside this optimization. macOS, other platforms/minors, manual interactive smoke, OS IME/assistive technology and publication/release certification are untested. The separate known #247 Script path-loss failure after removing all GGX dependencies is unchanged; lifecycle fixtures retain GGX imports. No extra routine CI/platform/release gate or owner physical-key requirement is added.

## Measured before/after

All cells are **median / p95 / maximum milliseconds**; samples, counts and outliers remain in raw JSON. Three actual focus returns per document per run.

| Focused document | Before 4.7 full-build callback | After 4.7 content gate | After 4.0.4 content gate |
|---|---:|---:|---:|
| Counter.gogo | 4483.042 / 4554.039 / 4554.039 | 15.060 / 15.826 / 15.826 | 15.306 / 19.867 / 19.867 |
| Large.gogo | 4308.307 / 4561.904 / 4561.904 | 14.337 / 15.578 / 15.578 | 14.272 / 14.741 / 14.741 |
| ordinary.gd | 4483.546 / 4499.001 / 4499.001 | 14.018 / 16.245 / 16.245 | 14.322 / 14.490 / 14.490 |

Each final unchanged focus phase asserts zero full builds, zero blanket invalidations and zero addon rescans. The separate 36-callback notification burst is not an application-focus substitute.

| Focused document | Before 4.7 focused frame gap | After 4.7 frame gap | After 4.0.4 frame gap | Disabled 4.7 frame gap |
|---|---:|---:|---:|---:|
| Counter.gogo | 6.988 / 8.302 / 4561.773 | 6.982 / 8.245 / 60.706 | 6.985 / 7.453 / 107.918 | UNAVAILABLE — native Gogo control crash |
| Large.gogo | 6.902 / 8.673 / 4569.014 | 6.971 / 8.310 / 63.444 | 6.989 / 7.483 / 107.353 | UNAVAILABLE — native Gogo control crash |
| ordinary.gd | 6.884 / 8.554 / 4506.398 | 6.926 / 8.398 / 58.862 | 6.979 / 7.406 / 84.132 | 6.992 / 7.894 / 92.536 |

Frame gaps include native editor/filesystem/rendering costs, not just addon work. Away intervals are excluded. Cross-process wall-clock focus timestamps and X11 window-ancestry traces supplement native focus events; their precision is approximate and the controller includes fixed dwell times. The disabled ordinary-GDScript control uses native default settings and does not open Gogo. The attempted disabled Gogo control crashes before focus collection; that comparison is unavailable. Disabled capture was omitted because the unchanged native idle renderer stopped drawing after the probes. The enabled two-version captures remain separate evidence. No native engine or macOS fix is claimed.

## Exact source and verification

The refocus/change acceptance installed clean `2911b45d88d8c1e3adfdde87529e84087282ac0e`; production addon bytes are identical to `fcd784a`. Both official Linux engines passed all 74 assertions. Subsequent changes only repair/extend disabled-control test initialization/capture; the enabled product paths are unchanged. The final reference run installs preserved `03c7383` pre-gate addon bytes through `--reference-package` with the managed-window driver, rather than silently treating newer driver source as old payload. Counter/Large source hashes match exactly. All source/package/engine hashes are retained.

Commands use a new absolute output directory, isolated native settings and a direct immutable Yarn package, with `COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2` under Linux Docker/Xvfb. Test prerequisites are xdotool, xwininfo/xmessage and Openbox; these are contributor tools, never product processes. The engine-child PATH remains empty of contributor tools.

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-editor-performance.ts \
  --focus --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /evidence/issue249-accepted-focus
```

The baseline uses `--focus --baseline --reference-package /evidence/issue249-baseline-focus-fixed/packed/package-manifest.json --engine 4.7=... --output /evidence/issue249-reference-accepted`. Disabled Gogo attempts use `--focus --baseline --disabled`; the supplementary native-default ordinary-GDScript control adds `--control-gd` and uses `/evidence/issue249-disabled-final`. All literal argv arrays, hashes and actual statuses remain in provenance/results. No extra engine versions/platforms or CI dispatches were used.

Separate current-source regression commands in the same environment are `tools/check-editor-performance.ts --engine 4.0.4=... --engine 4.7=... --output /evidence/issue249-regression-interactions` (#245 key/pair/diagnostic/lifecycle proof) and `tools/check-formatting.ts --engine 4.0.4=... --engine 4.7=... --output /evidence/issue249-regression-formatting` (native compiler, actual current/main invalid→repair Play, formatting/undo/caret/maps/UID/restart). Their final results and exact payload qualifications are recorded below and in archived manifests. CI policy is unchanged; remote policy status is not substituted for local native editor proof.

## Failed attempts and limits

Failed/control attempts are retained with their original result status: early window-title target lookup; focus landing on native child windows without PID metadata; unmanaged X11 focus being stolen during dwell (two valid 4.0.4 cycles before controller failure); deferred editor-settings progress-dialog error; native signal11/CowData disabled-control crashes after Gogo settings registration; idle disabled renderer capture waits; the acceptance launch stopped during startup to add missing GGX expression dependencies; and the Docker-unavailable launch after an overnight stop. None is relabeled a passing final acceptance. The final controller verifies actual native window ancestry and root focus signals under Openbox. The successful ordinary disabled control uses native default settings and records focus/frame evidence without optional idle screenshots. Root causes of the disabled native crash and macOS behavior remain unestablished.

The original #245 evidence remains historical. The owner reports its released improvements working on macOS, but there is no fresh macOS engine run here. #247 removing all GGX dependencies remains separately queued and unchanged. Explicit semantic validation, native cache/resource rules, user preferences, Assets and owner-controlled merge/publication remain intact. This PR remains **In review** until the owner merges it.

Final results: refocus/change 74 assertions per engine (editor 415.15s / 126.85s), #245 interaction 72 per engine, formatting frontend 56 / buffer 15 / editor 26 per engine plus native current/main rendered Play, restart and immutable installed-byte checks all PASS. The latter two regression packages identify clean e765a98 source; all 224 addon files match the refocus 2911b45 payload exactly. Later commits only alter the disabled-control fixture. The source audit finds 464 unique paired script UIDs, no missing/duplicates. Final local policy/typecheck and CI/handoff are recorded on the sole PR; no native runtime/Assets/dependency/workflow/release metadata changed.
