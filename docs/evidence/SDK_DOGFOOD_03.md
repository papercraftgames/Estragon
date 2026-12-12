# SDK-DOGFOOD-03 verification

[Assignment #298](https://github.com/papercraftgames/Estragon/issues/298)
started at upstream main `5011045b3bd197407b20f333604a9d3c6ffd356b`.
The code candidate for the final packaged SDK proof is
`835ae4baecb5ed998db75a9bb600afaa25a76967`. The tests used Debian 12 Linux
x86-64 under Docker Desktop, Xvfb, Openbox for stock editor/standalone
runs, and Mesa 22.3.6 llvmpipe. Godot used the Compatibility renderer.

| Engine | Official executable SHA-256 |
| --- | --- |
| `4.0.4.stable.official.fc0b241c9` | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| `4.7.stable.official.5b4e0cb0f` | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Commands

```sh
bun install --frozen-lockfile
bun run check
git diff 5011045b --check

export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine4=/e4/Godot_v4.0.4-stable_linux.x86_64
engine7=/e7/Godot_v4.7-stable_linux.x86_64
native() {
  xvfb-run -a -s '-screen 0 1280x1024x24' bash -c '
    openbox >/tmp/sdk298-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"
  ' bash "$@" --engine "4.0.4=$engine4" --engine "4.7=$engine7"
}
native tools/check-sdk-dogfood.ts --output /proof/final-packed
native tools/check-standalone-live.ts --output /proof/standalone
native tools/check-hot-reload.ts --mode product --output /proof/stock
```

Use fresh absolute output directories and the verified engine paths. Each
driver owns an isolated project and Godot settings. The standalone, stock
and matched timing runs used frozen `69f566780e7d29922f5f0cbc7311bd51c4c3a3e2`.
Later changes tightened rename qualification and extended the native fixtures.
The compiler emitter, provenance runtime, reconciler and Live View paths
used by the stock and standalone runs match the review code.

## Baselines

Both engines ran the stock scene on unmodified main. Mounted Increment and
Reset had empty `component_id` and a null leaf descriptor. The authored
source and supplied assets were preserved.

Both engines also ran the exact [linked Animation caller](https://github.com/papercraftgames/estragon-ide/blob/c926cb1a4cadf40769038a9cc308d082db6c6bfd/docs/evidence/ide-batch-02/focused-review/animation-caller.gogo.txt)
with the shipped IDE Counter, substituting only relative SDK paths for the
isolated project. The driver used the normal compiler to produce two
generated scripts and ran each in a fresh engine. v1 open-world returned
`incomplete`, and the deliberately invalid closed-world attestation
returned five edits. The original native `AnimationPlayer` set `count`
to 7. The renamed application left `counter_value` at 0 because the
track still targeted `:count`. Godot 4.0.4 logged native missing-property
diagnostics in the renamed app. The repository Counter variant produced
six edits under the same test, because it has an additional authored read.

## Results

| Scenario | Linux 4.0.4 | Linux 4.7.0 |
| --- | --- | --- |
| Packed unchanged Counter, nested/borrowed/private/keyed/shared/native 3D provenance, replacement and suspend/reentry | PASS | PASS |
| v1 source-query and native rotation regressions | PASS | PASS |
| Managed application qualification and exact UTF-32 edits, positive native original/renamed preview | PASS | PASS |
| Native animation replay on main, qualification refusal on candidate, serialized/external/incomplete and stale cases | PASS | PASS |
| Retained leaf/foreign boundary checks, 240-row fixture enabled and disabled | PASS | PASS |
| Packed standalone Live View accepted/rejected/reverted/retired and rendered native input | PASS | PASS |
| Stock editor Live View regression and standalone PCK execution | PASS | PASS |
| Manual interactive Godot visual smoke and other engines/platforms | UNTESTED | UNTESTED |

The final provenance probe checks 95 invariants per engine. The unchanged
repository Counter title, accent and two native buttons use the SHA-256 of
`examples/counter/Counter.gogo` and four distinct spans. Same-type branch
switches publish a new site on the retained instance. Native 3D replacement
changes occurrence identity. A shared description produces separate native
occurrences with the same range. A live two-way Toggle remains bound and
its explicit ID still points to the same Node. Deliberately invalid
desired output leaves the previous publication. Native destruction and
borrowed, disconnected and implementation-only Nodes report unavailable.

The standalone native Increment lookup spans offsets `[1215,1280)` in
the launch source and `[1214,1279)` after a compatible edit, using the same
native instance and composition host. The authored digests resolve to
`7cbe4abb2322631c19caa3db22b932deea35170416c82be5e1f7e1a98b76f4be`
and `3ecd2cacd1afe1951c83def0da4376f31335b036f696f02a4623b7a1702afb07`.
After reverting and rejecting an invalid desired tree, the launch digest,
range and native instance were still current. A forced native commit
fault retired provenance with the Live View receiver. The test uses the
separate target worker, real game window, native simulated input and
authenticated session ACKs.

The final rename driver checks 68 preparation assertions per engine,
then 12 original and 13 renamed native assertions. It negotiates the
extension independently of v1, proves the ordinary shipped IDE Counter
count and pressed-handler rename, and applies exact slices to a dirty
CRLF overlay with supplementary Unicode. A second managed component
uses the bindable through a typed parameter and GGX. The driver verifies
opening and closing tags, read/write sites, deferred invocation of a
verified Callable, shadowing, a distinct same-name member and unchanged
comments and strings. It runs the original and edited native apps in
separate processes. Both increment, reset, update their retained labels
and change the child bindable through the same authored operation.
No edits are returned for the animation path, runtime dispatch,
Object membership or bracket access, external callers, scene or
resource references outside the managed launcher, stale project settings,
incomplete inventory or a colliding destination. The SDK prepares
edits only. A rejected overlay update retains the prior qualified snapshot.
The IDE owns transactional application, validation and undo.

## 240-row timing

These are paired observations on the frozen runtime, using the existing
three-mode fixture and 30 measured updates per mode. Values below are
medians, in milliseconds, except for point queries. The native mode
writes a property directly and runs no composition on the measured updates.

| Engine | Mode | Mutation to drawn frame, off / on | Computation, off / on |
| --- | --- | ---: | ---: |
| 4.0.4 | Monolithic | 29.04 / 30.10 | 24.94 / 25.95 |
| 4.0.4 | Direct native | 3.85 / 3.82 | — |
| 4.0.4 | Child composition | 4.67 / 5.49 | 0.92 / 1.08 |
| 4.7.0 | Monolithic | 26.52 / 27.28 | 21.67 / 22.49 |
| 4.7.0 | Direct native | 4.44 / 4.34 | — |
| 4.7.0 | Child composition | 5.77 / 5.89 | 1.02 / 1.11 |

Both engines kept 7,200 monolithic retained-leaf reconciliations in each
mode and retained all 240 native row identities. The direct-native mode
ran zero composition jobs. Enabled point lookups over the 240 actual
native rows took 27–28 μs median and 31–45 μs p95 on 4.0.4, and 19–21 μs
median and 23–28 μs p95 on 4.7.0. These are fixture measurements on one
host. The disabled runtime never populates the index. Newly generated
source includes the bounded site literal in addition to its existing
diagnostic location.

## Package and downstream handoff

The development archive contains the curated addon, paired script UID
sidecars, README, changelog, package metadata and license. Both installed
workers compare every archive member with the pack manifest. New public
entry point `runtime/composition/source_provenance.gd` advertises version 1.
Existing `compiler/source_queries.gd` advertises the distinct
`application_rename: 1` capability alongside its original version.
`compiler/application_rename.gd` is an internal policy script. Install
neither an extra service nor a new runtime dependency. The owner-published
tag determines the actual prerelease version. Local packs retain the
development version.

- [IDE #62](https://github.com/papercraftgames/estragon-ide/issues/62) can
  enable provenance before mounting the game, query the native hit, and map
  the SHA-256/UTF-32 span to the exact hierarchy row. Repeated sites need
  occurrence-aware selection.
- [IDE #72](https://github.com/papercraftgames/estragon-ide/issues/72) can
  preserve v1 references/local rename, qualify the full dirty caller
  inventory for a supported SDK, and send the preview through the existing
  transaction. Show the precise refusal when qualification fails.
- [IDE #84](https://github.com/papercraftgames/estragon-ide/issues/84) can
  consume the verified site for source analysis while retaining its literal
  edit allowlist and stale-result checks.

The contracts and runnable consumers are linked from
[provenance](../SOURCE_PROVENANCE.md) and
[application rename](../SOURCE_QUERIES.md#managed-application-rename).
IDE integration and owner publication are pending separate authorization.

The final development archive has 251 files, including 247 addon files
and 118 canonical script UIDs. Its SHA-256 is
`15790fc0dce4f670a6ce13c2599f323678285b90f406b346dc8da1df6cc9f56a`.
A local preview built through the release tools matched all 247 addon
members between npm and ZIP, then verified the extracted ZIP bytes.
The preview npm SHA-256 is
`ceeef610a7625843f0091ca3bedb29ee3e80602d4a4a79bae839557caf36ae4c`
and the preview ZIP SHA-256 is
`ebea6e3bd763b39d8c7c94d60f5d571350b34c3d40dc32e91675c46a57bfc869`.
The preview used a local test version context with no Git tag or publication.

Stock editor product mode reported 29 passing checks and both
`HOT01_EDITOR_OK` and `HOT01_PACK_OK` on each engine. The final paired
packed run also recorded 59 v1 source-query, 25 rotation and nine
retained-leaf checks per engine. `bun run check` passed TypeScript and
all 33 policy tests. The addon UID audit and `git diff 5011045b --check`
passed. The supplied assets, shipped Counter source, release workflows
and published SDKs were untouched.
