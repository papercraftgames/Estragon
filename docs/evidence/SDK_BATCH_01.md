# SDK-BATCH-01 verification

[Batch #316](https://github.com/papercraftgames/Estragon/issues/316) combines
[UI-BUTTON-01 #314](https://github.com/papercraftgames/Estragon/issues/314) and
[LANG-DIAG-02 #315](https://github.com/papercraftgames/Estragon/issues/315).
The baseline was `4497e587d1780c97a7e1193b7779142d02b914b8`.

| Engine | Linux binary SHA-256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Published beta.68 baseline

The npm tarball for the beta.68 baseline from
[`@papercraftgames/estragon`](https://www.npmjs.com/package/@papercraftgames/estragon)
had SHA-256 `39c171cb23e3f4bcd4cd36994964a9b298e566aff5a1ffcf8663681274dfe663`.
An isolated project used the tarball's `addons/estragon` and the baseline
`tests/native_compiler/CounterMaterial.gogo` at `res://app/CounterMaterial.gogo`.
The only authored change was replacing the mesh's `name="Cube"` with
`id="cube"`. There were no authored listeners on the generated signals.

The published semantic diagnostics API on pinned Godot 4.7 returned
`coverage.native == "checked"`, no mapped records, and these two records
in `native_details`. Ordinary native validation in the same fixture
reported the same generated paths, lines, severity and warning code when
launched with `--debug --ignore-error-breaks --skip-breakpoints`.

| Generated path | Line | Declaration | Severity/code |
| --- | ---: | --- | --- |
| `res://app/generated/CounterMaterial.gd` | 82 | `signal render_complete` | warning / `UNUSED_SIGNAL` |
| `res://app/generated/CounterMaterial.gd` | 84 | `signal cube_changed(previous: MeshInstance3D, value: MeshInstance3D)` | warning / `UNUSED_SIGNAL` |

An external runtime probe connected both signals before mounting the
compiled Counter. It received `cube_changed(null, cube)` followed by
`render_complete()`. A real primary-pointer hold of 0.8 seconds on the
published Button produced no activation until release, which activated
once. The published Button had no down/up signals or repeat property.

## Verification commands

Use a Linux display with Openbox on the same Xvfb server, Mesa llvmpipe,
isolated editor settings and the two engine binaries above. The output paths
were new per run. Node 24.16.0 ran the TypeScript harnesses through Corepack
Yarn 1.22.22.

```sh
bun install --frozen-lockfile
bun run check

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
corepack yarn@1.22.22 node --experimental-strip-types tools/check-focus.ts \
  --engine 4.0.4="$HOME/Godot_v4.0.4-stable_linux.x86_64" \
  --engine 4.7="$HOME/Godot_v4.7-stable_linux.x86_64" --output /tmp/sdk-batch-focus-d

corepack yarn@1.22.22 node --experimental-strip-types tools/check-live-diagnostics.ts \
  --engine 4.0.4="$HOME/Godot_v4.0.4-stable_linux.x86_64" \
  --engine 4.7="$HOME/Godot_v4.7-stable_linux.x86_64" --editor --output /tmp/sdk-batch-diag-d

corepack yarn@1.22.22 node --experimental-strip-types tools/check-compatibility.ts \
  --engine 4.0.4="$HOME/Godot_v4.0.4-stable_linux.x86_64" \
  --engine 4.7="$HOME/Godot_v4.7-stable_linux.x86_64" --output /tmp/sdk-batch-compiler-c

cd website
export ASTRO_TELEMETRY_DISABLED=1
corepack yarn@1.22.22 run check
corepack yarn@1.22.22 run build
corepack yarn@1.22.22 run check:dist
```

The website checks used Node 22.23.5. Astro reported zero diagnostics,
and the artifact check verified 32 pages, 65 public files, 2,022 links
and assets, 52 pinned excerpts and nine native examples.
TypeScript and all 33 repository policy tests passed.

The [first PR tooling run](https://github.com/papercraftgames/Estragon/actions/runs/49142379718/job/151170067278)
rejected a version-specific npm tarball URL in this ledger. The baseline
now identifies the artifact by its release label and digest. The
tracked-file policy suite and `tools/check-routine-smoke.ts` on pinned
Linux 4.7 passed before the documentation follow-up was pushed.

## Runtime and compiler results

The clean package run used `bc66d2e8f12ec12e1ff8d293fbcbd88b9d6eb7ca`.
The last ownership change, `8530a19275d8737ecc778865d401c70535eedc39`, also
passed all 44 graphical hold assertions on both approved engines. That
focused rerun copied `addons/estragon` and the two scripts
`tests/focus/{runtime,holds}.gd` into a fresh project and launched the
pinned binary through Xvfb with
`--audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3 --script res://holds.gd`.

The hold probe checks normal and opt-in clicks, both input owners, keyboard
echoes, pointer departure/reentry, cancellation, Window and focus loss,
pause/resume, clipping, native GUI priority, packing, layout ownership
transfer, and synchronous callbacks that disable, hide, remove or queue a
free. Toggle, Checkbox and Radio each still edit once on release. The
ordinary focus probe checks mixed native/managed controls and verifies
that idle frames perform no focus refresh work.

| Focused hold timing in ms | First pointer / next two | First keyboard / next two |
| --- | --- | --- |
| Linux 4.0.4 | 167 / 100 / 100 | 166 / 100 / 100 |
| Pinned Linux 4.7 | 168 / 99 / 100 | 167 / 100 / 100 |

The probe configured 180 ms initial delay and 90 ms interval and drove
actual native input with `Input.parse_input_event`. Godot's timer samples
are frame-quantized. The Counter probe used the public 400 ms and 80 ms
settings, captured the button while held, and compared the count at up
against the settled count after release. It also checked the unchanged
cube identity and signal connection count.

The compiler harness at
`dc07564384e9f3a3a12fb8d8beedab6e12b97b11` passed 70 frontend assertions
and four actual-path publication stages per engine. Existing
inherited-field live initialization coverage still reports the previously
documented limitation. The minimum engine lacks isolated semantic preflight
and continues to use transactional actual-path validation.

## Rendered Counter captures

The Linux software-GL captures show the focused, held Increment button
at Count 5 with the 3D cube in the same live scene. These are viewport
captures from the Counter runtime probe.

| Capture | SHA-256 |
| --- | --- |
| [Linux 4.0.4](sdk-batch-01/counter-4.0.4.png) | `e7579c475bc1fd90b7141bdc069b4daa2d4a496569c37e15e9197d591f37d1f7` |
| [Pinned Linux 4.7](sdk-batch-01/counter-4.7.png) | `117869c4c165c8f8b158917cf524b5059df30b654a0f054f6fa14ef47befe60e` |

## Editor development runs

The package runner passed both Play entry points and restart on 4.0.4.
The first 4.7 editor start under the same runner hit a native SIGSEGV
before the driver started. Godot's crash handler then reported a
`cowdata.h` bounds failure. Both engines had already passed graphical
runtime, hold, Counter and retained scene probes.

The first 4.0.4 stock-diagnostics launch reached the rendered unknown
attribute check before a native allocator failure. A second, concurrent
run reached dependency switching then timed out. A later standard
launch reached the driver's PASS marker and timed out during shutdown.
The isolated GDB retry completed and exited normally.

Both editors exercised actual current-scene and main-scene Play,
rejected invalid unsaved source while preserving the generated bytes,
map, UID, timestamp and Script object, and ran the repaired scene.
On pinned 4.7, OpenGL editor startup also crashed under GDB with the
software Vulkan ICD selected. The successful retry used the native
editor's headless display and launched each game with its own X11
display and software OpenGL. It kept the installed Yarn package, the
isolated project and the same Play driver.

```sh
<verified-godot> --audio-driver Dummy --path <isolated-project> --headless --editor
```

For the 4.7 retry at `/tmp/sdk-batch-play-47-headless` from
`746e51cf90290324d463e83e7a8a21b1edaa6639`, the staged
`editor/run/main_run_args` added `--display-driver x11` before
`--audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3`.
The editor ran both Play entry points and restart with this setting.
The child logs independently identified X11 and Mesa llvmpipe.
Map and UID checks and the immutable installed-package check passed.

The broader platform scope, physical mouse/keyboard, gamepad and touch,
manual interactive smoke, and release/IDE adoption remain unverified.

## Live diagnostics

The isolated workers from clean source
`30e0d7b15ec7f7efdc514f92d102178d17982ad8` passed 34 requests on 4.0.4
and 39 on pinned 4.7. On 4.7 the valid Counter had empty records and
`native_details` with complete native analysis. The ordinary native
validation logger also had no warnings with the debugger active. An
authored `unused_changed` signal and unused local variable kept their
warning codes and authored locations. The generated data dependency
kept its authored warning. The warning settings, deliberately invalid
attribute and type tests, and deliberately unmapped generated error
all behaved as expected. The 4.0.4 worker reported its usual native
analysis limit and still checked the frontend and typed completion.

Both stock editors passed their real CodeEdit checks and exited normally
under GDB with the regular shell PATH and `--disable-crash-handler`.
The retries used the same addon and editor-driver fixture that the stock
harness stages, including the indexed 16-script dependency inventory.

```sh
ESTRAGON_DIAGNOSTIC_CAPTURE=/tmp/sdk-batch-diag-gdb-editor.png \
  gdb -q -batch -ex 'set print thread-events off' -ex run --args \
  <verified-godot> --disable-crash-handler --path <isolated-project> \
  --editor --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3
```

On 4.7 the driver verified a clean warning set with complete native
coverage and exercised an authored type error. Both runs exercised the
unknown attribute, dependency edits, and byte, map, timestamp and
Script-identity retention. The captures show the real diagnostics in
the gutter and panel.

| Capture | Diagnostic | SHA-256 |
| --- | --- | --- |
| [Linux 4.0.4 stock](sdk-batch-01/diagnostics-4.0.4.png) | Unknown GGX attribute | `ef5cb0ad77e3a694059bf6f515d61de63bf85fef13f6939d47bd84b2e50abcf2` |
| [Pinned Linux 4.7 stock](sdk-batch-01/diagnostics-4.7.png) | Native Material/int mismatch | `a9d5c5ac0d7d878906b6bf2c5a6ce17b97b48e3625facd70e1a32e6de3d0cb43` |
