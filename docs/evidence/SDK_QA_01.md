# SDK-QA-01 verification

[#304](https://github.com/papercraftgames/Estragon/issues/304) delivers
[#303](https://github.com/papercraftgames/Estragon/issues/303) and
[#302](https://github.com/papercraftgames/Estragon/issues/302). The baseline
is main `976cb0ce`, also tagged `v0.1.0-beta.65`.

## Reproduction and correction

The published beta.65 addon ZIP passed its attached SHA-256 check
(`c52158d467dd0d479ec568314b8c572d4d41dba263fca89cd9941003ff1f224b`).
The released IDE beta.7 `build-worker.gd.txt` ran under Linux Godot
`4.7.stable.official.5b4e0cb0f` with that addon and the full owner source.
It rejected the original both with an empty generated directory and after
building the no-override variant. The no-override and local
`BoxMesh.material` comparison built. A two-expression MeshInstance3D
reproduction with an explicitly typed local failed with three expected
arguments and two supplied.

The original generated caller supplied all 26 expressions. Its final
signature entry was `_gogo_value_25: BaseMaterial3D,ShaderMaterial`.
The comma originated in ClassDB's `class_name` metadata, which in this case
carries the Inspector's list of Resource choices. The native parser read
`ShaderMaterial` as another parameter. Both approved engines reflect
`Material` on `set_material_override`. The fixed emitter receives a
single `Material` type through the validator. Native parameter validation
still rejects incompatible values.

The same IDE worker accepted the candidate's original clean and incremental
builds, the no-override and local-mesh variants, and the reduced reproduction.
For a Vector3 in the material slot it rejected Build, printed the authored
diagnostic in its normal stdout, and wrote the existing `source_diagnostics`
entry for `src/Counter.gogo`, line 40, columns 39–53. The message identified
`material_override`, expected `Material` and actual `Vector3`. The optional
`native` fields retained the original message and generated path and line 68.
IDE beta.7's receipt handler passes `source_diagnostics` to Problems and
collects the worker transcript for Output. No diagnostic protocol change is
required. The packaged IDE UI itself was not operated for this replay.

The cause reproduces with a fresh ordinary SDK build. A separate SDK
`LiveWorkspace` check on the candidate also built the no-override baseline,
built and staged the edited original as a four-entry Live View revision, and
passed a normal build after closing that workspace. This checks the build and
staging transition. It does not certify a live game applying the revision.

## Native checks

Engines were official Linux x86-64 `4.0.4.stable.official.fc0b241c9`
(`e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9`)
and pinned `4.7.stable.official.5b4e0cb0f`
(`f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75`).
The Linux environment used Xvfb and Mesa llvmpipe for graphical runs.

- `tests/native_compiler/publication.gd -- sdk_qa`, clean implementation
  `f3337a2a`. 50 and 53 assertions passed respectively. The five ordinary
  build transitions compare the published bytes, source maps and cached
  Script. The fixture executes the exact owner tree, checks native material
  assignment, emits the mounted Increment button's native signal, verifies
  retained mesh identity and rotation, and tests rejected Build/rollback and
  repair. Its reduced case checks exact local Resource identity. Both rendered
  captures were inspected and show the red cube and Count: 1. The type error
  is intentional. The injected arity error asserts the internal-error and
  raw-diagnostic receipt on 4.7. Godot 4.0.4 has no Logger capture and verified
  its fail-closed location-unavailable receipt and raw engine output.
- `tests/editor_ux/chain_probe.gd` and
  `tests/editor_ux/resolved_completion_probe.gd`, clean `05eb8ea9`. 89
  chain and 53 resolved completion assertions passed per engine. Cold known
  targets took zero project inventory/classification passes at either
  inventory size. The warm inferred query reused its declaration index.
  Changed initializer and exact dependency snapshots picked up changed types.
- `bun install --frozen-lockfile`, `bun run check` and
  `git diff origin/main --check`. The contributor suite passed typechecking
  and all 33 policy tests.

To replay the publication fixture, create an isolated project with
`config_version=5` and set `renderer/rendering_method="gl_compatibility"`
under `[rendering]`. Copy `addons`
and `tests/native_compiler` there. Run the following with each approved engine
and isolated XDG settings.

```sh
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "$engine" --audio-driver Dummy \
  --path "$isolated_project" \
  --script res://tests/native_compiler/publication.gd -- sdk_qa
```

The source-completion probes use an isolated project with the addon and
`tests/editor_ux` copied in. Run both with
`"$engine" --headless --path "$isolated_project" --script <res-path>`.
The existing direct Yarn variants use
`tools/check-editor-ux.ts --chains` and `--resolved-completion`, with the
approved `--engine` arguments and a fresh absolute `--output`.

The `--chains` editor replay at clean `9673cac6` used Xvfb/Openbox and
identical development tarballs
(`ed3a7025d99a917c50615144a56ae0fd1c56ca5f4a4fb881a664c0fb39a375c1`).
Both editors offered the inferred material property at the trailing dot.
Native Return inserted `albedo_color`, and the fixture verified caret
restoration, undo and redo. The 4.7.0 editor passed all 52 assertions,
including both Play paths. The broader 4.7.0 restart stage recorded all four
assertions passing and an engine shutdown error, `Capture not registered:
'estragon_live_view'`, so the runner classified restart as FAIL. The
broader 4.0.4 editor stage failed its existing Exit button Play checks
after the completion checks passed, and its restart did not run. The
initial runs also exposed a call-hint fixture timing assumption. Waiting
for the existing source analysis completed the hint assertion on both
engines. The full editor regression suites and manual interactive smoke
are not certified by these runs.

## IDE follow-up

The beta.7 language worker returned zero options for the valid inferred
receiver on beta.65. With the candidate SDK, the inferred and explicit
declarations both returned 180 worker options at a bare dot, including
`albedo_color`. Both lists were cut to the worker's first 180 entries.
The same worker returned `roughness` after `rough`, and `metallic` after
`metal`. All three are present in the unrestricted shared SDK result.

After the owner publishes the corrected SDK, the IDE can adopt it using the
existing Build and completion contracts. For an unfiltered bare-dot popup
that includes later alphabetic matches, adjust the beta.7 worker's
`options.slice(0, 180)` to rank or page the result within the reply budget.
The SDK PR leaves that transport and the IDE pin to the downstream batch.
