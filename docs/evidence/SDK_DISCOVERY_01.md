# SDK-DISCOVERY-01 verification

[Issue #318](https://github.com/papercraftgames/Estragon/issues/318) starts
from reviewed main `ae1b9ff7ca158345ff6733693f68b51b664d0118`, the source of
the published beta.69. The [wire contract](../SDK_RELEASE_DISCOVERY.md)
documents the schema and the fixture.

## Producer and published bytes

`bun install --frozen-lockfile`, `bun run check` and `git diff --check`
passed. The suite typechecked the tools and passed 42 tests, including
deterministic descriptor bytes with one declaration across two fixture
tags, invalid identity and declaration rejection, ZIP extraction, tampered
ZIP and sidecar refusal, partial uploads, exact retries, conflicts and
descriptor-last publication against a simulated asset service.

Run the preview with Node 24.16.0, npm 11.21.2 and authenticated GitHub CLI.
Use fresh absolute output paths.

```sh
tag=$(node -p 'require("./tests/compatibility/fixtures/sdk-beta69/estragon-sdk.json").tag')
gh api "repos/papercraftgames/Estragon/releases/tags/$tag"
gh release download "$tag" --repo papercraftgames/Estragon \
  --pattern "estragon-${tag#v}.zip*" --dir "$download"
node --experimental-strip-types tools/release-addon-zip.ts preview "$preview" "$tag"
cmp "$download/estragon-${tag#v}.zip" "$preview/estragon-${tag#v}.zip"
cmp "$download/estragon-${tag#v}.zip.sha256" "$preview/estragon-${tag#v}.zip.sha256"
(cd "$download" && shasum -a 256 -c "estragon-${tag#v}.zip.sha256" && unzip -tq "estragon-${tag#v}.zip")
```

The preview verified exact npm registry integrity and provenance, with
tarball SHA-256 `5c3b95c9b716d327ed011aea69165f6374116b6fbb9cc63f27a5ff13f942914d`.
Both comparisons passed. GitHub lists the same two assets in the
`uploaded` state. [Canonical SDK releases](https://github.com/papercraftgames/Estragon/releases)

| Published asset | Bytes | SHA-256 |
| --- | ---: | --- |
| ZIP | 1,055,405 | `be7bd8493289cb7fa1e43294d9d6e0b6161d6e2930dcffbe538910cf4ce3d994` |
| Checksum | 93 | `dc891378558b2892656e3a9e2ee6e52c67de3c09e863b68d09fd093b2aadf55b` |

The preview reported `SDK_DESCRIPTOR_LEGACY_ZIP_ONLY`. The tag has no
reviewed declaration. Its verified package contents and the IDE's legacy
identity remain available. For a local consumer fixture, use the preview
and the producer with the current declaration from this branch. The
result is 798 bytes and SHA-256
`9415bf45acb2bfed0b5ce6460c90995dd342c3b7ed5aa37710f6042be7d60115`.

```sh
node --experimental-strip-types --input-type=module - "$preview" > /tmp/estragon-sdk.json <<'JS'
import {readFileSync} from 'node:fs';
import {releasePayload} from './tools/release-addon-zip.ts';
const directory = process.argv[2];
const {tag, sourceHead} = JSON.parse(readFileSync(directory + '/zip-manifest.json', 'utf8'));
const declaration = JSON.parse(readFileSync('tools/sdk-compatibility.json', 'utf8'));
process.stdout.write(releasePayload(directory, tag, sourceHead, declaration).descriptor.content);
JS
cmp /tmp/estragon-sdk.json tests/compatibility/fixtures/sdk-beta69/estragon-sdk.json
```

## Native capability baseline

The native tools ran from the exact beta.69 source on Ubuntu 24.04
x86-64 in Lima with Node 24.16.0 and Corepack Yarn 1.22.22. Graphics used
Openbox, Xvfb and Mesa llvmpipe. The ZIP consumer used the byte-identical
read-only preview above. Engine executables were authenticated against the
two approved Linux pins.

| Engine | Executable SHA-256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

```sh
export COREPACK_ENABLE_PROJECT_SPEC=0 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
corepack yarn@1.22.22 node --experimental-strip-types tools/check-live-diagnostics.ts \
  --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /tmp/sdk318-diagnostics
xvfb-run -a -s '-screen 0 1280x1024x24' \
  bash -c 'openbox > /tmp/sdk318-zip-wm.log 2>&1 & exec "$@"' bash \
  corepack yarn@1.22.22 node --experimental-strip-types tools/check-package.ts \
  --zip-only="$preview" --engine "4.0.4=$engine4" --engine "4.7=$engine7" --output /tmp/sdk318-zip
```

The worker passed 34 assertions on 4.0.4 with frontend-only coverage and
39 on 4.7 with native diagnostics enabled. ZIP extraction, build, import
and 24 runtime assertions passed on both engines. Godot 4.0.4 also passed
17 stock editor assertions and the graphical ZIP demo. Its inspected
`zip-package-one.png` shows Count: 1 after native input and hashes to
`a1010dc89e1d66480ebf7c070bdf2b26e78f23800be71124e086ca315f67fb1d`.
The first stock 4.7 editor run failed while waiting for the restored
Counter scene to be indexed. A single-engine retry of the same ZIP using
the same command with `--output /tmp/sdk318-zip-rerun` reached current
scene Play and failed the current-buffer save assertion. The later
graphical stage was not reached on 4.7. Both runs used the already
published beta.69 ZIP and its original test harness.

The existing
[IDE beta.69 adoption proof](https://github.com/papercraftgames/estragon-ide/blob/90a90481ae5154459a0f1fd2555440d5bda8143a/docs/evidence/ide-sdk-catalog-122/README.md)
exercises all seven interfaces using the published IDE beta.12 and
SDK ZIP on the pinned Linux 4.7 engine. This is native capability
evidence for the initial declaration. The adopter uses the legacy
catalog fixture for that replay. The same `tools/prove-project-sdk.ts`
command from the linked proof used the already verified IDE executable
and candidate directory, the byte-identical SDK preview ZIP and fresh
output `/tmp/sdk318-ide-replay`. Build, completion, Live View, source
queries, managed rename, provenance and native diagnostics passed. The
auxiliary run failed its separate X11 button-hold timing assertion after
extra repeats between the pre-release sample and mouse-up. It also
reported one ObjectDB instance at exit. A serial retry from the guest's
`/tmp` directory, with output `/tmp/sdk318-ide-rerun`, reproduced the
hold timing failure on the same published bytes.

## First owner-published descriptor

After the owner publishes a prerelease containing the declaration, confirm
the **Attach standalone Godot addon ZIP** run logs `ZIP_PACK_OK`,
`SDK_DESCRIPTOR_PACK_OK`, `ZIP_ATTACHMENTS_VERIFIED` and
`SDK_DESCRIPTOR_ATTACHED` for the exact tag. Inspect the canonical release
tag API response for three uploaded assets and resolve the tag to a commit.
Download the descriptor, ZIP and checksum through their canonical URLs and
compare their lengths and SHA-256 digests to GitHub's metadata. Confirm the
descriptor commit equals the resolved commit and verify the ZIP with its
sidecar. The linked consumer task covers automatic discovery from that
canonical response and the ten-version catalog.

The live upload awaits this owner publication. The migration work used
read-only release requests and a simulated attachment service. No manual
interactive Godot 4.7 smoke session or other platform was used.
