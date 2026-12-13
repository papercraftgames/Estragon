# SDK release discovery

Publishing a reviewed Estragon SDK beta starts the existing [addon ZIP workflow](../.github/workflows/addon-zip.yml). It attaches the ZIP, its checksum, and then `estragon-sdk.json`. The descriptor is the readiness marker for automatic discovery. The [IDE consumer work](https://github.com/papercraftgames/estragon-ide/issues/124) links to the [shared contract issue](https://github.com/papercraftgames/Estragon/issues/318). Once the IDE adopts this contract, protocol-compatible SDK releases require no IDE catalog edits or rebuilds.

## Schema 1

Discover published releases through `https://api.github.com/repos/papercraftgames/Estragon/releases`. That paginated endpoint includes prereleases. For a historical lock, look up the exact release at `/repos/papercraftgames/Estragon/releases/tags/<tag>` on the same API. The canonical descriptor URL is `https://github.com/papercraftgames/Estragon/releases/download/<tag>/estragon-sdk.json`. Derive the ZIP and checksum URLs using the same repository and tag with the two canonical asset names.

The example uses tag and version placeholders. The [complete beta.69 fixture](../tests/compatibility/fixtures/sdk-beta69/estragon-sdk.json) was generated locally with the schema v1 declaration and the verified published ZIP and checksum. The beta.69 tag predates the declaration and has no published descriptor.

```json
{
  "schema": 1,
  "repository": "papercraftgames/Estragon",
  "tag": "<tag>",
  "commit": "ae1b9ff7ca158345ff6733693f68b51b664d0118",
  "version": "<version>",
  "archive": {
    "name": "estragon-<version>.zip",
    "bytes": 1055405,
    "sha256": "be7bd8493289cb7fa1e43294d9d6e0b6161d6e2930dcffbe538910cf4ce3d994"
  },
  "checksum": {
    "name": "estragon-<version>.zip.sha256",
    "bytes": 93,
    "sha256": "dc891378558b2892656e3a9e2ee6e52c67de3c09e863b68d09fd093b2aadf55b"
  },
  "compatibility": {
    "engines": [
      "4.7.stable.official.5b4e0cb0f"
    ],
    "protocols": {
      "worker": 1,
      "language": 1,
      "live": 1,
      "source_queries": 1,
      "application_rename": 1,
      "source_provenance": 1,
      "semantic_diagnostics": 1
    }
  }
}
```

All shown fields are required. Schema 1 uses these validation rules.

- `schema` is the integer `1`. Skip unknown schema versions. `repository` is exactly `papercraftgames/Estragon`. Check `tag` against the canonical published GitHub release and `commit` against the tag resolved to a commit, peeling an annotated tag when needed. The commit is 40 lowercase hexadecimal characters. GitHub's `target_commitish` can name a branch and cannot supply the resolved commit.
- The current producer authorizes only published, non-draft releases whose GitHub prerelease flag is true and whose tags have the canonical form `v0.<minor>.<patch>-beta.<number>`. The three variable components are nonnegative safe decimal integers without leading zeros except for zero itself. `version` is exactly the tag with the initial `v` removed. Respect the IDE's prerelease preference. The stable channel has no schema 1 releases from this producer under the current publishing policy.
- The asset names are exactly `estragon-<version>.zip` and `estragon-<version>.zip.sha256`. Each `bytes` is a positive safe integer, and each `sha256` is 64 lowercase hexadecimal characters. Require all three canonical release assets to be uploaded. Compare lengths and hashes with GitHub's asset metadata and verify the downloaded bytes, including the descriptor. The checksum file is the ZIP's lowercase digest followed by two ASCII spaces, the canonical ZIP filename and one LF. Verify the archive structure and member inventory before activating it.
- A missing descriptor or incomplete upload leaves the release pending. Retry on a later refresh. Treat mismatched names, identities, hashes, or a conflict with an already verified identity as an error and keep the existing lock/cache. Neither a pending release nor an unsupported contract should erase previous valid discovery results.
- The normal picker shows at most the ten newest eligible versions in semantic version order, after filtering for channel, compatibility and readiness. An older exact lock can resolve through verified cached data or the exact tag endpoint. Legacy reviewed identities, including beta.69, can still resolve through the IDE's legacy catalog.

## Matching compatibility

`engines` is a nonempty list of unique, exact Godot version strings with the official build suffix, as reported by `godot --version`. Match the string with an existing trusted IDE engine pin for the host. The declaration covers SDK interface compatibility and carries no platform testing claim, executable digest, download URL or export template identity. The IDE owns its engine and template trust policy and preserves existing project pins.

The seven `protocols` entries are nonnegative safe integers. Zero means the SDK does not declare support for that interface. A positive value identifies a specific interface revision. Match each capability needed by the client to an adapter for that revision, with exact matching unless the adapter explicitly supports other revisions. A greater value gives no backward-compatibility guarantee. Validate the actual worker and SDK capability responses at runtime before using the corresponding features.

| Field | Version 1 interface |
| --- | --- |
| `worker` | SDK compiler/build interface consumed by the IDE's version 1 build worker |
| `language` | SDK editor language services consumed by the IDE's version 1 language worker |
| `live` | [Live View workspace and runtime session protocol](LIVE_VIEW_SDK.md) |
| `source_queries` | [Authored references and rename preparation](SOURCE_QUERIES.md) |
| `application_rename` | [Managed application rename witness and plan](SOURCE_QUERIES.md#managed-application-rename) |
| `source_provenance` | [Debug runtime source provenance](SOURCE_PROVENANCE.md) |
| `semantic_diagnostics` | [Semantic diagnostics API and its coverage negotiation](SEMANTIC_DIAGNOSTICS.md) |

The [initial declaration](../tools/sdk-compatibility.json) covers all seven interfaces on the pinned Godot 4.7 build. Real native proof is Linux x86-64. Godot 4.0.4 remains an addon support target and exercises the frontend-only diagnostics fallback. It falls outside this full IDE compatibility profile. See the [verification ledger](evidence/SDK_DISCOVERY_01.md).

## Publication and migration

The workflow uses the exact tag's reviewed `tools/sdk-compatibility.json` and the staged ZIP and checksum bytes. It checks existing canonical names, sizes, SHA-256 digests and upload states before writing. An exact partial publication can resume. Once GitHub confirms both payloads, the workflow attaches the descriptor and verifies all three assets. Identical complete runs require no uploads. A conflicting asset or incomplete asset record such as a GitHub `starter` state stops publication for owner review. The workflow never replaces assets.

Change the declaration during SDK review when engine or protocol compatibility changes. Normal releases need only the existing owner publication action. Existing owner-controlled ZIP backfill remains available for eligible historical tags. A historical tag without its own reviewed declaration can receive only its ZIP and sidecar, even when those bytes and compatibility can be verified independently. Beta.69 therefore keeps its legacy IDE identity. The first owner-published prerelease containing the declaration supplies the first live descriptor.
