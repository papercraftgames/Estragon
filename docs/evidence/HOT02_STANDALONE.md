# HOT-02 native verification

[Issue #287](https://github.com/papercraftgames/Estragon/issues/287) ·
[SDK API](../LIVE_VIEW_SDK.md)

The implementation starts at owner-merged main
`92e73d0ab7fb45ca3dec61b4460be4c7775ac712`. The standalone, stock revised and serial candidate runs used
`e3e2c5c9`, before adding this evidence. The stock review run used
`35954ab6`, before the runtime-only export dependency fix. The standalone and editor checks
ran in Debian 12 Linux x86-64 under Docker Desktop, Xvfb, Openbox and Mesa
22.3.6 llvmpipe with `LP_NUM_THREADS=2`, Node 24.22.2 and Yarn 1.22.22.
The engine pins matched the Linux engine manifest before use.

| Engine | Executable SHA-256 |
| --- | --- |
| `4.0.4.stable.official.fc0b241c9` | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| `4.7.stable.official.5b4e0cb0f` | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Commands

Use the declared engine paths and new absolute output directories. The
standalone driver isolates project data, editor settings and the fixture
mailbox. The fixture performs a one-shot headless import, then launches a
stock debug game and separate target build worker with distinct PIDs.
There is no active EngineDebugger in the game. The stock-editor collector
installs the same addon source through Yarn and uses the existing debugger.

```sh
export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
engine4=/proof/Godot_v4.0.4-stable_linux.x86_64
engine7=/proof/Godot_v4.7-stable_linux.x86_64
native() {
  xvfb-run -a -s '-screen 0 1280x1024x24' sh -c '
    openbox >/tmp/hot02-openbox.log 2>&1 &
    exec corepack yarn@1.22.22 node --experimental-strip-types "$@"
  ' sh "$@"
}

native tools/check-standalone-live.ts --engine "4.0.4=$engine4" \
  --engine "4.7=$engine7" --output /proof/hot02-standalone
native tools/check-hot-reload.ts --mode product --review \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/hot02-stock-review
native tools/check-hot-reload.ts --mode product --revised --unaffected=10 \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /proof/hot02-stock-revised-fixed
native tools/check-hot-reload.ts --mode product --scaling --unaffected=10 \
  --wide-method=72 --samples=6 --engine "4.7=$engine7" --output /proof/serial-candidate
corepack yarn@1.22.22 node --experimental-strip-types tools/check-routine-smoke.ts \
  --engine "4.7=$engine7" --output /proof/hot02-smoke

bun install --frozen-lockfile
bun run check
git diff --check
```

The scaling baseline ran the same six-save command on main with output
`/proof/serial-baseline`. The package audit used `packAddon`,
`packAddonZip` and `extractAddonZip` with a local preview overlay
`v0.0.0-beta.999`. It did not create a tag or run a publication workflow.

## Results

| Proof | 4.0.4 | 4.7 |
| --- | --- | --- |
| Independent runtime and validated worker, real Counter pointer input, title update, count and native IDs retained | PASS · [before](hot02/404-before.png) · [after](hot02/404-after.png) · [ACKs](hot02/404-standalone.json) | PASS · [before](hot02/47-before.png) · [after](hot02/47-after.png) · [ACKs](hot02/47-standalone.json) |
| Standalone wrong project/token, invalid module/family, stale build/revision/ACK, bad artifacts, preflight, repair/revert, coalescing and cleanup | PASS | PASS |
| Native post-commit failure retires both endpoints without first-draw success | PASS · [game log](hot02/404-fault.txt) | PASS · [game log](hot02/47-fault.txt) |
| Stock editor existing transport, input and retention, lazy/dependency barriers, paused and coalesced revisions, teardown | PASS | PASS |
| Stock editor fresh invalid/repair, native preflight, and production resource-pack check | PASS | PASS |
| Focused wide-method performance | UNTESTED | PASS · [Matched serial observations](hot02/performance.json) |

[Standalone collector log](hot02/standalone.txt) · [Stock checks](hot02/stock.txt) · [Package identities and UID audit](hot02/package.json)

The six-save wide-method workload used 72 added rows and ten unrelated
sources. On 4.7, first-draw p50/p95 were 1,359/1,404 ms on main and
1,331/1,392 ms on the candidate. The debugger round-trip p50 was about
202 ms on both. Each build compiled one source and validated 13 native paths.
An earlier timing run overlapped local packaging and showed higher candidate
times across the compiler and rendering phases. The matched measurements
above ran serially without other proof workloads.

The initial stock revised run found a runtime dependency on an absent
compiler file in the 4.0.4 resource pack. The runtime path guard now uses
native filesystem APIs and can load from a compiler-free resource pack.

The pinned routine smoke, TypeScript, all 33 existing policy tests and
`git diff --check` passed. No physical keyboard test was run. The automated
X11 pointer input and actual game captures were verified.

The API covers a local editor-capable debug executable on the tested Linux
engines. Cross-platform behavior, independent consumers beyond the fixture
and remote delivery were untested. The IDE consumer still needs an
owner-approved SDK release and an independent integration PR.
