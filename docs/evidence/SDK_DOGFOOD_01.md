# SDK-DOGFOOD-01 verification

[Narrow upstream assignment #292](https://github.com/papercraftgames/Estragon/issues/292)
started from `a3279f9bd2d8578939830414bacdae31e9eeca56`. The approved
verification ran in Debian 12 Linux x86-64 under Docker Desktop, Xvfb and
Mesa 22.3.6 llvmpipe with `LIBGL_ALWAYS_SOFTWARE=1` and `LP_NUM_THREADS=2`.
Openbox was used for stock editor regressions. Contributor tools used Node
24.22.2 and Yarn 1.22.22.

| Approved engine | Executable SHA-256 |
| --- | --- |
| `4.0.4.stable.official.fc0b241c9` | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| `4.7.stable.official.5b4e0cb0f` | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Commands

Use the approved executables and fresh absolute output paths. Each driver
uses an isolated project and settings. The SDK proof packs the committed
addon, installs the archive directly through Yarn for the language worker,
checks all installed bytes and UIDs, and uses the same packed bytes in a
separate normal Godot project for native rendering.

```sh
bun install --frozen-lockfile
bun run check
git diff --check

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine4=/proof/engines/Godot_v4.0.4-stable_linux.x86_64
engine7=/engine-cache/Godot_v4.7-stable_linux.x86_64
native() {
  xvfb-run -a -s '-screen 0 1280x1024x24' sh -c '
    openbox >/tmp/sdk292-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"
  ' sh "$@"
}

native tools/check-sdk-dogfood.ts \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/sdk292-release-proof
native tools/check-geometry.ts --focused \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/sdk292-geometry
native tools/check-core-reactivity.ts --editor \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/sdk292-core
native tools/check-native-addon.ts --lists-only \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/sdk292-lists
```

## #291 — Semantic references and rename

**PASS** on both engines with 59 assertions each. The cold three-document
index plus first query took 39.6 ms on 4.0.4 and 36.1 ms on 4.7. The dirty
update plus first query took 27.8 ms and 27.7 ms respectively and reused
the other two authored parses. These are one-shot fixture observations.
The dirty query refreshes project links, so these timings do not establish
large-workspace latency. The development tarball from
`24829ab1276305cecbb508ce4afca5b0fed1a159` has SHA-256
`17f6dd4f37e344bedb187bad3402bc8d146bcd91b2544bfa8d6d5211754b93b7`.
All 116 package UIDs and installed bytes matched the manifest on both engines.

The [source query contract](../SOURCE_QUERIES.md) documents the versioned
protocol, the persistent worker example and the compiler's support limits.
The fixture checks distinct same-named declarations, shadowed parameter and
member references, a typed receiver in a dirty file, read-only authored
and native declarations, an inherited reference, opening and closing tag
aliases, GGX signal/handler expressions, class scope, revision conflicts,
reflection and collision rejection. The exact ranges include CRLF, a
supplementary character before the caret and a Unicode identifier. It
reverse-applies expected-text edits to the captured revisions and uses the
existing generated-to-authored mapping for a copied native use. An on-disk
Script with a side-effecting static initializer is available to the test,
and the source-only query leaves its sentinel absent.

The installed worker compiles the renamed cross-file fixture and runs the
actual Counter under native composition. Pressed handlers update a retained
counter label and the disabled state; reset clears the renamed bindable.
The Counter fixture preserves a shadowed name, a comment and a string.
The minimum engine required a non-keyword dictionary member spelling and
uses the public Script constant map for version discovery.

IDE PR #93 can map its existing overlay, caret and project context onto
the new worker API after adopting a separately published and reviewed SDK.
It should keep the existing completion and definition paths for old pins,
advertise semantic operations only for negotiated v1, and apply edits
through the existing workspace transaction. The project catalog can
advertise the capability on a verified release entry without changing
the engine pin. The IDE UI, catalog entry and workspace-edit replay await
that separately assigned adoption. [IDE Batch 2 review](https://github.com/papercraftgames/estragon-ide/pull/93)

## #289 — Native 3D rotation

**PASS** on both engines with 25 assertions each. The real
[rendered cube](sdk-dogfood-01/cube.png) matched across the two tested
Compatibility renderer runs. Its PNG SHA-256 is
`1ce06e5012643464369a671e11fd6e0026399b3d0fe8d9b58fdb8653502b3206`.

On the unchanged runtime at the start, Linux 4.7 emitted the reported
`deg_to_rad(Vector3)` script error after successful compilation for both
pure 3D and the exact mixed owner document. Both trees failed to mount.
The matched replay used the candidate fixtures and the
`computation.gd` from the recorded main base. Its SHA-256 was
`02450eca4fdcbfb84734a4d8601695c92c270613063614495b4d7931895236c9`.
It ran `xvfb-run -a -s '-screen 0 1280x1024x24' "$engine7" --path /proof/sdk292-rotation-baseline --audio-driver Dummy --script res://rotations.gd`
and exited 1 with the two expected errors. [Before trace](sdk-dogfood-01/rotation-4.7-baseline.log)

The corrected preflight derives a 2D linear transform only for native
Node2D and Control classes and their script subclasses. Node3D properties
reach the native Vector3 setters. Both descriptions now mount and the
pure 3D viewport contains lit cube pixels. The mixed host retains its native
Counter and named Cube through a Count update. Alternating native degrees,
radians and omission reveals and now restores the shared captured baseline
on a script-derived MeshInstance3D. One deliberately malformed scalar
spread is rejected, retains the prior tree and repairs through the same
reactive path. The scalar Node2D and Control fixtures exercise native
degree/radian rotation, scale and skew.

The exact owner fixture is [Owner.gogo](../../tests/sdk_dogfood/fixtures/Owner.gogo),
SHA-256 `1a5014cb1b0818bfe78c0803f8438ea335a5262309ed8e67a46f87afe08c6cb2`.
For later owner acceptance on the approved IDE/SDK pin, use that source
unchanged with the fixture's addon-relative generated paths, and compare
ordinary Run with the pure Node3D case. Verify that the tree mounts, the
Cube and Light retain their degree values, and the SDK logs contain no
rotation conversion or invalid-tree error for valid source. The IDE Batch 3
check independently compares actual Designer mode, orbit controls and native
viewport behavior for mixed and pure documents. Mixed-camera Designer
behavior and the owner's Intel Retina setup are untested upstream.
[Owner runtime report](https://github.com/papercraftgames/Estragon/issues/289) ·
[IDE Designer acceptance](https://github.com/papercraftgames/estragon-ide/issues/63)

## #290 — Same-host reactivity

**PASS** for the bounded preflight optimization on both engines. The matched
4.7 comparison used the same scenes, instrumentation and warm-up. Values are
medians across the 30 same-host updates unless a count or a single native
sort observation is shown.

| Stage or work | 4.7 baseline | 4.7 candidate | 4.0.4 candidate |
| --- | ---: | ---: | ---: |
| Render-call hits / misses | 30 / 60 | 30 / 60 | 30 / 60 |
| View evaluation, ms | 0.285 | 0.256 | 0.277 |
| Normalization, ms | 4.161 | 4.170 | 4.449 |
| Validation, ms | 1.379 | 1.405 | 1.510 |
| Preflight, ms | 103.662 | 17.996 | 20.757 |
| Native sibling-name visits | 1,728,300 | 7,320 | 7,320 |
| Foreign rescue planning, ms | 4.018 | 4.301 | 4.422 |
| Reconciliation, ms | 17.616 | 17.696 | 20.649 |
| Native property writes | 30 | 30 | 30 |
| Projection, ms | 1.276 | 1.278 | 1.563 |
| Observed native sort, µs | 8 | 9 | 8 |
| Host computation, ms | 132.618 | 47.078 | 54.381 |
| Mutation to drawn frame, ms | 139.557 | 53.869 | 60.590 |

Each same-host run made 30 host commits, preserved all 240 row identities
and the status Label, resumed after reentry and performed zero additional
framework work during the idle check. On 4.7 the independent child and
direct native control modes had median mutation-to-draw times of 8.037 ms
and 5.529 ms after the change, versus 6.747 ms and 5.886 ms in the baseline.
These fixture results qualify the work reduction on the tested engines.
The 4.0.4 run measures the candidate only. The raw traces retain individual
timings and lifecycle outcomes. [4.7 baseline](sdk-dogfood-01/reactivity-4.7-baseline.log) ·
[4.7 candidate](sdk-dogfood-01/reactivity-4.7.log) ·
[4.0.4 candidate](sdk-dogfood-01/reactivity-4.0.4.log)

The two authored files are byte-for-byte from the linked IDE fixture.
`Fixture.gogo` is `e424c9f70c035c35a39203b75a1d1582cbd35bf53b1c3786ca81e02075faa136`
and `FixtureStatus.gogo` is `588710b077582180640667a8e8a842e3327c3436aa7fdcb971fcb570175c0db0`.
Warm each variant through first mount and four frames, then measure the
same 30 label updates through actual frame draw. Run through five idle
frames, suspend/reentry and an extra sequence of eight changes. The
unchanged independent child and direct native modes are controls.
[Original fixture revision](https://github.com/papercraftgames/estragon-ide/tree/d7ed5aecd8237d9e089d2a7cfb6c9ea94246bf3f/docs/evidence/ide-batch-01/reactivity)

The baseline keeps the dimensional fix and stage instrumentation and
restores the original retained-mount sibling logic. In `_preflight`, use
an Array for the known managed children and visit the parent's logical
children inside each effective-name check, incrementing
`preflight_sibling_checks` for each visit. The complete baseline computation
file hashes to `0f1bfe8aed793bb537193af0e7e36592e4f5026bd4c66d4ae649ca07df946806`.
The candidate hashes to
`84a999a3bbaa5000c9137d38765a9139a30dbff713871a022bd16daa5c83ac04`.
For the matched baseline prepare a scratch project with the addon and the
`tests/sdk_dogfood/reactivity` directory at `res://reactivity`, replace
that one runtime file, use the Compatibility renderer, and run these commands.

```sh
"$engine7" --path /proof/sdk292-baseline --headless --audio-driver Dummy \
  --script res://reactivity/build.gd
xvfb-run -a -s '-screen 0 1280x1024x24' "$engine7" \
  --path /proof/sdk292-baseline --audio-driver Dummy \
  --script res://reactivity/fixture_probe.gd
```

The optimization indexes current foreign names once per retained parent
during preflight. It uses each mount's logical child view, retaining
duplicate desired-name detection, foreign conflict rejection and subtree
rescue. A focused native fixture shows that an independently added
foreign child blocks a pending name/text update and can be renamed to
repair the next commit without losing the managed nodes.

`projection` times the framework's synchronous projection/layout-host
publication. Native Container sort observations bracket Godot's sort
signals; mutation-to-sort additionally includes deferred scheduling and
composition. Those measurements do not represent the GPU or total native
layout time. The optimization reduces sibling-name checks and leaves the
7,350 normalization, validation, preflight and reconciliation visits in
the same-host scenario. Reusing normalized subtrees across commits would
need a per-mount validation dependency model for mutable spreads, owner
sequences, borrowed nodes and changing native context. That work remains
outside this bounded speedup.

## Stock regressions and remaining verification

The paired geometry and CORE runs used clean
`479ee00231238616e0ba4ff1277ed4c30cce7a89`, with the same native runtime
bytes as the packed SDK candidate. Geometry passed 69 math, 15 frontend,
26 native, 20 rendered game and 42 transaction assertions per engine.
CORE passed 56 frontend, 11 runtime, 65 integration, 49 native ID, 34
editor and 3 restart assertions per engine. This includes the existing
completion/definition consumers, native identity and shared descriptions,
keyed reorder, two-way binding and edits, actual-path compile/rollback,
source-map and installed UID checks. Final `bun run check` passed typecheck
and all 33 policy tests. The native source audit found 484 active scripts
with unique canonical UIDs.

The optional broad F03 runner failed during its build stage on 4.0.4.
The same build from the unchanged main base reproduced the ambiguity
between `examples/constraint_layout/Header.gogo` and
`examples/layouts/Header.gogo` for `examples/proportions/Layout.gogo`.
The focused F03 regression on clean `24829ab` passed on both engines.
Its disposable project held `addons/estragon`, `examples/inventory` and
`tests/lists` with `{"version":1,"source_roots":["examples/inventory"]}`
as its source configuration. It used the existing scripts and passed
build, runtime and all 13 expected rejection diagnostics including
keyed foreign rescue and repair.

```sh
for stage in build runtime rejection; do
  "$engine" --headless --audio-driver Dummy --path "$fixture" \
    --script "res://tests/lists/$stage.gd"
done
```

Manual interactive smoke, the unchanged broad F03 editor/visual
stage, other engine minors and other platforms are untested here.
GitHub CI is tracked by the sole review PR. SDK publication and IDE
adoption require separate owner approval.
