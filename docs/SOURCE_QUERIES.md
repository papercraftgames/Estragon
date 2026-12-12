# Authored Gogo references and prepare rename

The native addon exposes a source-only worker API in
`compiler/source_queries.gd`. Preload it relative to the active SDK or load
that path after checking that the installed package contains it. Call
`capabilities()` and negotiate version **1** for `references` and
`prepare_rename`. Older packages can continue serving their existing
completion and definition operations. Version 1 is a proposed capability
for the next owner-approved SDK release. Consumers should record the
capability alongside their verified SDK and Godot pins.

## Worker example

This example runs inside an existing isolated Godot language worker. The
worker supplies the inventory including the current dirty text. A worker can
keep one query instance per active project.

```gdscript
var api_path := sdk_root.path_join("compiler/source_queries.gd")
if not FileAccess.file_exists(api_path):
    return {"status": "capability_unavailable"}
var api = load(api_path)
if api == null or not api.has_method("capabilities") or api.capabilities().version != 1:
    return {"status": "capability_unavailable"}
var queries = api.new()

var snapshot := "project-epoch-3/request-27"
var documents := {
    "res://Counter.gogo": {"revision": "counter-buffer-19", "text": dirty_text},
    "res://Panel.gogo": {"revision": "panel-disk-8", "text": indexed_text},
}
var indexed: Dictionary = queries.update(snapshot, documents, project_root, false)
if indexed.status != "ok":
    return indexed
var usages: Dictionary = queries.references(snapshot, "res://Counter.gogo", row, column)
var preview: Dictionary = queries.prepare_rename(snapshot, "res://Counter.gogo", row, column, "counter_value")
```

`update(snapshot, documents, project_root = "res://", closed_world = false)`
accepts the full inventory for that revision. Each canonical `res://` key
supplies exact text, an opaque nonempty document revision, and optional
`editable: false`. Authored `.gogo` is editable by default. Supplied ordinary
`.gd` is read-only and can provide source metadata. Exclude generated
outputs. Use a fresh snapshot ID on project switches or changes. Reusing the
current snapshot with different inputs or reusing a current document revision
with different bytes returns `revision_conflict`. Exact unchanged texts reuse
the compiler's authored parse. Cross-file links refresh on the first query
against the changed inventory. Batch updates and trigger queries on demand.
The response to `update` includes the number of reused documents.

Use **zero-based UTF-32 code-point** lines, columns and absolute offsets.
Ranges are half-open and positions after a trailing newline select the next
line. CRLF consumes two offsets and one line break. A supplementary character
consumes one offset and one column. For a Godot CodeEdit caret, pass its
logical row and column directly. Convert UTF-16 clients by counting Unicode
scalar values in the exact selected revision. The compiler's existing v1
source maps keep their UTF-16 diagnostic coordinate contract.

## Result and edit contract

Each response identifies the capability version, coordinate convention,
snapshot, and project. A resolved selection has a symbol, authored selection
range and verified references. The symbol identifies its declaration by
project-relative path and authored token offset within that snapshot. Native
declarations identify the class that introduces the member. Implicit project
tags can identify an authored component file whose name comes from the source
path. Native and file identities have provenance and no editable declaration
span. Reference entries carry document revision, exact original text,
authored provenance, and a role such as member, opening tag, closing tag,
property or signal. Declaration and usage queries select the same identity.

A resolved result can be incomplete. Consult `complete` and `limitations`
before presenting a reference set as exhaustive within the supported scope.
Unsupported positions include ordinary comments, literal prose, unresolved
receivers and constructs that the source index cannot bind. Ambiguous names
have a distinct status. Native declarations, read-only documents, global
class names and unsupported or incomplete identities cannot produce rename
edits. Other failures include `invalid_position`, `stale_snapshot`,
`invalid_identifier` and `collision`.

A successful prepare returns ordered edits with `path`, `revision`, `range`,
`expected` and `replacement`. The IDE owns preview, cancellation, revision
and exact-text rechecks, edit application, persistence, generated output and
undo. Apply per document from the highest offset to the lowest. Discard a
result when its project, snapshot, revisions or expected source slices
differ. Compile and validate through the existing SDK after accepting edits.

## Supported scope

Version 1 resolves ordinary indentation-scoped variables and parameters,
class members, direct `self` and explicitly typed single receivers, authored
inheritance with available bases, explicit preload aliases, native class
members and compiler-resolved GGX tags/attributes. It includes Gogo bindable
reads and writes, expressions in GGX, and named handlers. An independently
shadowed variable is a separate identity.

Member rename requires the caller to set `closed_world = true` for a complete
inventory of potential callers and to establish that external resources,
scene connections, serialized property names and code outside that inventory
cannot reference the selected declaration. Leave it false for the usual
open project. Local renames use the enclosing authored scope. Replacement
names in this version use the common Godot ASCII identifier subset and
conservative collision checks. Original names and coordinates retain their
Unicode code points.

The source binder uses existing compiler syntax and native metadata. The
public Godot 4.0 Script and ClassDB APIs expose methods, properties and signals
without an authored reference graph. The GDScript language service also has
no authored GGX or bindable token identity. The SDK therefore binds only
the forms it can establish from source. It does not load or execute user
scripts, initialize components, consult generated GDScript, or use an editor
or language server. [Godot Script metadata](https://docs.godotengine.org/en/4.0/classes/class_script.html)
and [ClassDB](https://docs.godotengine.org/en/4.0/classes/class_classdb.html)
describe the public native surface.

Reflection, unresolved receivers, indexed access, spread-derived names,
generated bindable signal names, serialized/RPC contracts, virtual override
families, global class-name rename, match binders, enum bodies, lambdas,
custom setters and layout presets may render a query incomplete. Qualified
or inferred receiver chains can lack a provable identity. UID imports require
the ordinary build context. Source-only syntax checks do not constitute a
native build. Use the normal build and diagnostics for semantic validation.
File moves and extraction require separate contracts.
