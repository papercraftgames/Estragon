# Committed GGX source provenance

The debug runtime exposes `runtime/composition/source_provenance.gd` relative
to the installed SDK. Negotiate `capabilities().version == 1` and
`debug_runtime`, then call `enable()` in the game bootstrap before mounting
any composition host. The opt-in is process-wide and lasts for that game.
The stock editor and existing Live View consumers can keep their current
startup. A target may enable provenance before connecting Live View.

```gdscript
var path := sdk_root.path_join("runtime/composition/source_provenance.gd")
var provenance := load(path) as Script if FileAccess.file_exists(path) else null
if provenance != null and provenance.capabilities().version == 1 \
        and provenance.capabilities().debug_runtime and provenance.enable():
    # In the game, call this with the result of the native hit test.
    var result: Dictionary = provenance.lookup(native_node)
    if result.status == "ok":
        var same_site: Dictionary = provenance.lookup(
            native_node, result.generation, result.site.revision)
        # Send the detached result with this game's session identity.
```

The generated Element already carries a diagnostic location formatted as
`file:line:column` using one-based UTF-16 source-map coordinates. That
location and the generated-to-authored diagnostic map keep their existing
formats. The compiler now emits a separate compact authored site for every
GGX tag, including a Script component at its use site. Rebuild older
generated scripts with this SDK to acquire the authored spans. Checked-in
generated examples can still run with their original SDK output.

| Result field | Meaning |
| --- | --- |
| `site.path`, `site.declaring_component` | The authored Gogo module containing the GGX tag, normally a project-relative `res://` path. For a custom tag this is the caller module. Query the component's rendered children to identify their own declaring module. |
| `site.range` | Half-open full tag span, including the closing tag if present. `start` and `end` each have zero-based UTF-32 code-point `line`, `column` and absolute `offset`. A supplementary character counts once. CRLF consumes two offsets and one line break. |
| `site.revision` | Lowercase SHA-256 of the exact UTF-8 compiler input String. Compare against the same authored text before mapping a range. It is independent of the worker's opaque buffer revision, Live View delivery serial and generated-file hash. |
| `occurrence.instance_id`, `occurrence.host_instance_id` | The native mounted Node and its owning composition host. Scope these IDs to one game process. A retained occurrence preserves these IDs through recomposition and keyed reorder. Multiple occurrences may share the same site. |
| `generation` | An opaque game-local publication token. Pass it back as `expected_generation` to reject a query against a different publication. A successful commit or host suspension can change it even if the selected site is unchanged. |

`lookup` accepts the actual Node from the game. It returns a detached
Dictionary. The index uses existing weak native references and compact
stamps, without retaining descriptions for provenance. One query checks
the committed record and its native/logical placement. The SDK does
no background scanning, tree picking or source-file lookup. Results can
report `disabled`, `unavailable`, `stale_generation`, `stale_revision`,
`committing` or `retired`. A borrowed scene Node, private implementation
Node, imperative Node, unmounted Node or descriptor without a compiler
site is unavailable. The SDK queries a single exact occurrence, so a
tool that selects by authored site must handle multiple live occurrences
itself. Authored sites carry no editability guarantee.

Normal transactions publish after native reconciliation and before
`render_complete`. During a Live View batch, wait for its ACK before
querying. A rejected preflight preserves the previous publication.
A post-commit failure retires provenance for the game. A source-only
edit or an untouched render family can leave the live code on an older
authored revision. A committed revision may therefore contain sites from
different input digests. Verify each digest independently, and reject
navigation or edits against a different source revision. Source-only
changes retain their existing Live View scheduling and restart semantics.

IDE #62 can query the Node selected by its native hit tester and use the
verified span to resolve the hierarchy row. IDE #84 can use that same span
as input to its SDK-specific source analysis, with its existing literal edit,
document revision and undo checks. Capture the game session and publication
with the hit result and discard delayed or stale replies. Native hit testing,
multiple-occurrence presentation, source navigation and edit transactions
belong to the consumer. This API uses trusted local project code and the
verified installed SDK. It does not authenticate data across a transport.
