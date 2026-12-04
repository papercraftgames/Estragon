# HOT-01 focused performance pass

This follow-up to [#259](https://github.com/papercraftgames/Estragon/issues/259) starts after owner-merged #263 and #264 at `2b736f769942dc1b62b7e634a47cc7348aad9817`. The matched baseline adds opt-in instrumentation and the sample driver at `2580db6`. The separate six-save repeat on merged main still compiled two Gogo files and validated 103 native paths per save. This comparison independently adds eight importing sources so it measures importer fan-out as well as unrelated inventory.

## Compiler and native boundaries

The build service retains exact authored input and output witnesses. For a narrow class of import reads it also records a conservative projection from the ordinary parser. Component metadata, typed-data shape detection and return-signature analysis consume declarations and code ranges. Single-line GGX text and selected quoted presentation and geometry values can vary without changing those reads. The projection retains every other source slice, including types, imports, IDs, code expressions, layout structure and line boundaries. Exported layout readers and unclassified dependencies retain whole-source invalidation. A changed source still runs the frontend, emitter and source-map writer. Successful warm reuse carries forward the observed source hash only for supported reads.

Project configuration, native and UID environment, source inventory, generated artifacts and ordinary cache identity checks still gate reuse. The existing dependency order, isolated validation where available, actual-path Script reload on both engines, transactional rollback, and running-game compatibility checks all apply. The design borrows equality-based propagation from [the Rust compiler](https://rustc-dev-guide.rust-lang.org/queries/incremental-compilation.html) and tracked input discipline from [Bazel Skyframe](https://bazel.build/reference/skyframe#incrementality). Godot distinguishes [source text from executable implementation](https://docs.godotengine.org/en/4.0/classes/class_script.html#class-script-property-source-code), which the warm/cold test reproduces.

The compiler also shares the source index between frontend and emitter and builds one native property/signal contract per native class and Script per frontend invocation. Caller-specific authored metadata is merged into separate overlays. The profile showed that repeated frontend passes dominate fan-out, while per-occurrence reflection accounts for a smaller slice of a single source. Reflection reuse lasts only for the frontend invocation.

## Matched warm comparison

Official Linux Godot `4.0.4.stable.official.fc0b241c9` (SHA-256 `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9`) and pinned `4.7.stable.official.5b4e0cb0f` (SHA-256 `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75`) ran under Docker, Xvfb, Openbox and llvmpipe. Each pair used the same fixture, renderer, editor/game instrumentation, native frame witness and direct Yarn install. Frame-cap and user preferences followed the existing isolated harness.

Twenty saves per engine include the first save after Play. Each changes a leaf label through native File > Save. The first-draw timestamp uses the existing debugger witness. Process CPU is Linux user+system CPU from `/proc`, measured from Save to the editor acknowledgement and including engine rendering. Idle is an indicative one-second window. Wall time varied, especially in the 4.0.4 baseline. Stage quantiles are independent.

| Imported leaf with 8 extra consumers and 100 unrelated sources | 4.0.4 baseline → candidate | 4.7 baseline → candidate |
| --- | ---: | ---: |
| Save to first draw p50 / p95 (ms) | 3145 / 5863 → 768 / 870 | 2216 / 3148 → 985 / 1433 |
| Save to first draw range (ms) | 2120–6019 → 725–1053 | 1921–5321 → 818–1500 |
| Gogo compilation p50 / p95 (ms) | 2309 / 4561 → 118 / 159 | 1318 / 2001 → 87 / 176 |
| Native validation p50 / p95 (ms) | 316 / 576 → 243 / 302 | 427 / 743 → 439 / 718 |
| Event to build p50 / p95 (ms) | 176 / 228 → 192 / 212 | 200 / 207 → 199 / 203 |
| Editor CPU to ACK p50 / p95 (ms) | 3280 / 6250 → 820 / 1080 | 2300 / 3350 → 1060 / 1710 |
| Game CPU to ACK p50 / p95 (ms) | 4190 / 7370 → 1050 / 1170 | 3220 / 4390 → 1410 / 1970 |
| Idle CPU editor / game (ms) | 680 / 1460 → 870 / 1440 | 380 / 1530 → 200 / 1450 |

Each sample went from ten compiles, 11 source reads and 101 reused outputs to one compile, one source read and 110 reused outputs. Both validated 111 paths and wrote two files. The candidate cut nine classified consumer edges per save. The game rendered one retained host with one write per sample. Idle CPU varied across the measurements. The game CPU improvement measures accumulated CPU over a shorter wait. RSS, peak memory, macOS and laptop thermal behavior were unmeasured.

### Wide render method

The separate eight-save workload adds 72 authored GGX rows to the edited leaf and uses ten unrelated sources. With eight samples, p95 is the maximum. The layout and frame load are the same across matching runs. Part of the older 4.7 and 4.0.4 wide runs overlapped the opt-in headless differential. CPU and native call counts help distinguish reduced compiler work from relative machine load.

| Wide render | 4.0.4 baseline → candidate | 4.7 baseline → candidate |
| --- | ---: | ---: |
| Save to first draw p50 / p95 (ms) | 3482 / 4470 → 2206 / 2297 | 3490 / 4951 → 1702 / 1749 |
| Save to first draw range (ms) | 3389–4470 → 2112–2297 | 3309–4951 → 1665–1749 |
| Gogo compilation p50 / p95 (ms) | 1969 / 2571 → 824 / 850 | 1845 / 2897 → 604 / 628 |
| Native validation p50 / p95 (ms) | 134 / 183 → 120 / 133 | 232 / 416 → 152 / 167 |
| Editor CPU to ACK p50 / p95 (ms) | 3690 / 4640 → 2300 / 2450 | 3750 / 5430 → 1840 / 1910 |
| Game CPU to ACK p50 / p95 (ms) | 4790 / 5950 → 3020 / 3160 | 4900 / 6880 → 2470 / 2550 |
| Idle CPU editor / game (ms) | 390 / 1530 → 410 / 1560 | 610 / 1600 → 470 / 1590 |

Compiles dropped from two to one, with 13 native paths validated and two files written per save. Native reflection requests fell from 89 to two. On the candidate, the frontend still spent about 395 / 294 ms per save at p50 in Live View signatures on 4.0.4 / 4.7. Graph ordering was 211 / 150 ms and mandatory validation took 120 / 152 ms at p50. [Per-save timings, work counts and package identities](hot01-focused/measurements.json)

## Verification and reproduction

Use a new absolute output directory per invocation. The collectors pack once per invocation, install through Yarn and audit installed bytes. Run the matched workload at the profiled baseline and candidate. The GogoDemo option copies the app tree into a disposable consumer.

```sh
export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
e404=/absolute/Godot_v4.0.4-stable_linux.x86_64
e47=/absolute/Godot_v4.7-stable_linux.x86_64
native() {
  xvfb-run -a sh -c 'openbox >/tmp/hot01-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types tools/check-hot-reload.ts "$@"' sh \
    --mode product --engine "4.0.4=$e404" --engine "4.7=$e47" "$@"
}
native --scaling --unaffected=100 --fanout=8 --samples=20 --output /absolute/fan
native --scaling --unaffected=10 --wide-method=72 --samples=8 --output /absolute/wide
native --differential --output /absolute/differential
native --demo=/absolute/pinned-GogoDemo --output /absolute/demo
native --revised --unaffected=10 --output /absolute/revised
native --review --output /absolute/review
bun install --frozen-lockfile
bun run check
```

- The paired warm/cold differential passed 57 assertions on each engine. It compares diagnostic text and locations, the output inventory, exact code/map digests and Live View descriptors. Its covered transitions include Unicode visual and geometry changes, repeated saves, transitive inheritance, changed bindable declarations and repair, moved source lines, exported preset defaults, import removal, config and inventory changes, missing tags, ambiguous aliases, rename, native UID remaps, memo loss, and generated-map mutation. The native stale-bytecode control retains Script identity and restores the correct executable after proving that equal source bytes can describe stale compiled state.
- The pinned 4.7 editor refocus collector passed native focus, external edits, unsaved Play rejection/repair and self-output quiescence. The pinned routine smoke and all 30 contributor policy tests passed.
- The paired revised run passed 42 checks and exported resource-pack execution on each engine. The paired review run passed 24 checks on 4.0.4 and 26 on 4.7, including ordinary Current Play, lazy receiver handling and external buffer protection.

### Original GogoDemo

The probe copied the app at [f448f1e](https://github.com/resistdesign/GogoDemo/tree/f448f1e3e03b2db2c54fcc5c592ff01b5ef4f455) into an isolated direct-Yarn project. On both engines, a stock Home save and an external edit to NamedComponents rendered in the running game. The process, Home, headings, Input and Button 2 retained identity. Model text, caret and focus survived the changes, and native input activated Button 2 once. The initial 4.0.4 probe reached the live app but exceeded its 12-second observation window. The successful rerun used the same addon bytes with an extended test-only window.

| Original app, one save per cell | 4.0.4 baseline → candidate | 4.7 baseline → candidate |
| --- | ---: | ---: |
| Home first draw (ms) | 7915 → 10748 | 5635 → 6834 |
| Home editor CPU to ACK (ms) | 7960 → 11040 | 5930 → 7330 |
| External imported-view first draw (ms) | 6963 → 4073 | 4808 → 3049 |
| External imported-view editor CPU to ACK (ms) | 7070 → 4300 | 4960 → 3220 |

Home compiled two sources in both runs, with higher observed editor CPU and first-draw time on the candidate. These are single observations, with overlapping verification load, and do not establish a repeatable Home regression or improvement. The external imported edit compiled one source instead of two while both retained ten native validations. The baseline probe used `123b756` and the candidate probe used `25bbc43`; their exact package and engine identities accompany the results. [4.7 before](hot01-focused/gogodemo-before.png) · [4.7 after](hot01-focused/gogodemo-after.png) · [GogoDemo observations](hot01-focused/gogodemo.json)

Subsecond warm median was demonstrated for the importing fan-out workload on both engines. The 4.7 p95 and 500 ms typical targets remain outside the measured result. Native validation and editor event delivery are now substantial costs. Stop this pass at the measured change. Any future native validation shortcut needs independent freshness evidence and owner approval.

## Large-file analysis reuse on the merged performance baseline

This phase starts at owner-merged #265, `5c2d4b8c53bb221c54e54ffb17526d4a210f2a5b`. The verified compiler and test source is `c174e555d126babe1cd6c1565ed19d8a637445ee`. The measurements in this section use a fresh serial run. The earlier comparisons above are historical.

The frontend shares successful native lexer results by exact offset while it processes one authored source. The layout scope index comes from the successful, original parse. Typed-data lowering reuses that index after other frontend passes have replaced parts of the tree. The cache is dropped at the end of the frontend. Each resolver still resolves aliases and paths in its own context and records its own dependency reads.

The compiler uses the emitted token stream for method fingerprints when the body and appended factory ranges have valid lexical boundaries and diagnostic masking preserves the coordinates of subsequent tokens. It rebases indentation on the first line of an inline method and keeps lambda and delimiter depth across ranges. Other ranges use the existing masked-text lexer. The compatibility shell is built and signed from its separate masked source. Native validation, transactional rollback, debugger transport and explicit Play use the existing paths.

### Isolated compiler comparison

`tests/native_compiler/analysis_reuse.gd` emits two files, one with artifacts and one with opt-in timings. The artifact file includes generated GDScript, serialized maps, live method descriptors and contracts, diagnostics with line/column and UTF-16 offsets, and import projections. The same script produced 11 byte-identical records for baseline and candidate on each engine, including CRLF and moved lines, an astral character in the authored path, inline and multiline methods, nested lambdas, escaped aliases, malformed inputs and repair, typed data and shadowing, and original Estragon layout and data examples. All four artifact files had SHA-256 `a4118812a2ff2af7b99b3bc933c4cae2f6cda41637cbdf5dc8d977d2f641cb52`.

In the headless wide probe, four compiles per engine processed 15,535 generated code points and 2,539 significant generated tokens per compile. These probe medians are from a separate headless run and use the same definitions of the timed stages. Baseline-only instrumentation measured the second parse and original scope indexing as one unit. The candidate used the generated token stream for all four wide fingerprints per engine. The astral-path mixed fixture exercised the masked-text fallback.

| Headless wide compiler substage p50 (ms) | 4.0.4 baseline → candidate | 4.7 baseline → candidate |
| --- | ---: | ---: |
| Initial authored parse | 39 → 42 | 28 → 27 |
| Duplicate authored parse and scope indexing | 45 → eliminated | 28 → eliminated |
| Typed-data pass total | 55 → 2 | 33 → 2 |
| Layout pass including retained scope index | <1 → 1 | <1 → 1 |
| Generated lexical scan and location checks | 134 → 133 | 95 → 100 |
| Live method construction and fingerprints | 160 → 16 | 119 → 13 |
| Masked compatibility shell | 5 → 5 | 3 → 3 |

Run the artifact probe against both revisions in separate clean checkouts. Put the candidate's `analysis_reuse.gd` at the same test path in the baseline checkout for this comparison. Use the same approved engine in both invocations, then repeat with the other engine.

```sh
"$engine" --headless --path /absolute/baseline --script res://tests/native_compiler/analysis_reuse.gd -- /absolute/before.json
"$engine" --headless --path /absolute/candidate --script res://tests/native_compiler/analysis_reuse.gd -- /absolute/after.json
cmp /absolute/before.json /absolute/after.json
```

### Matched wide-file editor measurements

Eight real Script File > Save edits per engine used 72 extra rows and ten unrelated sources. Baseline and candidate ran serially with the same direct-Yarn fixture, Xvfb, llvmpipe, native first-draw witness, and opt-in profiling. Reported p50 and p95 use nearest ranks, so p95 is the maximum with eight samples. CPU samples are user plus system time for each process from Save to the editor ACK. The same idle sampling interval serves as a control.

| Wide-file measurement (ms) | 4.0.4 baseline → candidate | 4.7 baseline → candidate |
| --- | ---: | ---: |
| Save to first draw p50 / p95 | 1921 / 2279 → 1648 / 1750 | 1556 / 1719 → 1404 / 1585 |
| Save to first draw range | 1788–2279 → 1530–1750 | 1513–1719 → 1286–1585 |
| Gogo compilation p50 / p95 | 693 / 842 → 447 / 510 | 525 / 600 → 347 / 423 |
| Gogo compilation range | 673–842 → 437–510 | 510–600 → 342–423 |
| Editor CPU to ACK p50 / p95 | 2020 / 2500 → 1730 / 1860 | 1640 / 1880 → 1440 / 1650 |
| Editor CPU to ACK range | 1910–2500 → 1650–1860 | 1570–1880 → 1400–1650 |
| Game CPU to ACK p50 / p95 | 2530 / 3010 → 2250 / 2430 | 2270 / 2510 → 2080 / 2320 |
| Game CPU to ACK range | 2510–3010 → 2150–2430 | 2140–2510 → 1860–2320 |
| Idle CPU editor / game | 390 / 1410 → 310 / 1450 | 340 / 1660 → 370 / 1660 |

Median compiler time fell by about 35% on 4.0.4 and 34% on 4.7. Each save compiled one Gogo source, cut one import edge, read one source, reused twelve outputs, validated thirteen paths and wrote two files. Native property and signal reflection remained at two contracts per save.

| Median phase time (ms) | 4.0.4 baseline → candidate | 4.7 baseline → candidate |
| --- | ---: | ---: |
| Initial authored parse | 40 → 39 | 27 → 27 |
| Typed-data pass | 59 → 2 | 42 → 2 |
| GGX validation | 157 → 151 | 129 → 122 |
| Emit | 24 → 22 | 17 → 16 |
| Live metadata and signatures | 346 → 196 | 256 → 149 |
| Dependency graph | 179 → 175 | 131 → 132 |
| Native validation including isolated preflight where available | 102 → 100 | 134 → 131 |
| Save event to build | 85 → 86 | 86 → 143 |
| Background source snapshot | 62 → 64 | 42 → 43 |
| Staging | 12 → 11 | 9 → 9 |

Candidate wide saves indexed 75 native authored tokens and processed 15,770 generated code points and 2,633 significant generated tokens. Each signed one method from existing tokens. The generated lex and location checks took 140 / 108 ms p50, method construction and signing 17 / 15 ms, and the separately masked shell 8 / 5 ms. These are nested observations. Their medians and the remaining editor and game timing cannot be added to reconstruct save-to-first-draw. The CPU samples describe work until the editor acknowledges the update. Steady-state game CPU was outside this workload.

The two warm workloads used the engine binaries and SHA-256 digests listed above. The reproducible development tarballs were `8e99c49f5c831e4d1fd0bf6716c0986c97e50927f26a8470e897fef8267b250f` at baseline and `7d25d274903d4ae3155cce9b07aa9a06ecfd72c31961243193d020e56bdac9df` at candidate. Both installations used exact package bytes and isolated editor settings.

A separate three-save fan-out spot check per engine used eight extra importers and ten unrelated sources. Each save compiled one source, cut nine classified edges, reused 20 outputs, validated all 21 native paths and wrote two files. First-draw p50/p95 was 623/685 ms on 4.0.4 and 607/626 ms on 4.7. This smaller workload checks the prior cutoff and is separate from the historical 100-unrelated-source timing series.

Use the runner and engine environment above with `--mode product`. Run each pair serially and give each invocation its own absolute `--output` directory.

| Workload | Additional arguments |
| --- | --- |
| Matched baseline and candidate wide | `--scaling --unaffected=10 --wide-method=72 --samples=8` |
| Candidate fan-out spot check | `--scaling --unaffected=10 --fanout=8 --samples=3` |
| Candidate editor, retained game and pack | `--revised --unaffected=10` |
| Candidate review regressions | `--review` |
| Candidate warm/cold and rollback | `--differential` |

### Native regression evidence and limits

- The revised editor sequence passed 42 assertions on each engine. It exercised native save and Play, retained input and keyed node identities, presets, computed expressions and bound endpoints, invalid-source rollback and recovery. The exported game pack launched and passed on both. Automated native captures from the wide fixture showed the updated label and the retained focused input.
- The review sequence passed 24 assertions on 4.0.4 and 26 on 4.7. It covered the application-owned Callable, paused debugger and queued refresh, incompatible import and recovery, and native external-buffer conflict behavior.
- The final differential at `3923c51f8b2e533a1455e61f6b657cbd620a2be2` passed 66 assertions per engine. It checks warm versus cold artifacts and diagnostics, all-path validation of stale executable code with identical source bytes, exported preset invalidation, native UID remapping and escaped preload resolution. Its imported typed-data test checks that a valid assignment's emitted hydration disappears and returns as the imported shape changes. The initial 4.0.4 differential at `5743b58` stopped at the fixture's hard native type diagnostic for assigning a Dictionary to an ordinary typed field. The final fixture observes both valid forms without changing compiler or build behavior. The final differential tarball was `8007be46f3d824f38ae2ea480f63e2ffb36280028252ca4e4ee934b7e3b77dfe`. All 237 packaged file hashes match the measured candidate, including 111 script UID sidecars.
- `bun install --frozen-lockfile` and `bun run check` passed, including TypeScript checking and all 30 repository policy tests.

These measurements cover official Linux 4.0.4 and pinned Linux 4.7 only. The user’s Intel Mac, manual interactive smoke, and current GogoDemo are outside this round. Stock Godot thermal behavior was outside these measurements. Remaining costs include dependency ordering, native validation, and the first generated lexical pass. The measured gains warrant stopping this compiler pass and deferring changes to those stages until a new profile identifies comparable redundant work.
