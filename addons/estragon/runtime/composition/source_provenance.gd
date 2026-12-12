@tool
extends RefCounted
## Local, opt-in queries over committed GGX occurrences. See SOURCE_PROVENANCE.md.
const State = preload("state.tres")
const Hosts = preload("../node/internal/composition_hosts.tres")
const CAPABILITY_VERSION := 1

static func capabilities() -> Dictionary:
	return {"version":CAPABILITY_VERSION,"coordinates":"utf32",
		"debug_runtime":OS.is_debug_build() and not Engine.is_editor_hint()}

## Enable once, before any composition host is ready in the process.
static func enable() -> bool:
	return State.enable_source_queries()

## Query a real Node supplied by the consumer's hit test. A prior publication
## can be passed back to reject stale replies after any composition change.
static func lookup(node: Variant, expected_generation: int = -1, expected_revision: String = "") -> Dictionary:
	# Keep mutable Resource reads dynamic on Godot 4.0. Const-member reads
	# can capture the Resource's load-time property values.
	var manager: Resource = State
	var generation: int = manager._source_generation
	if not manager._source_queries_enabled: return _reply("disabled",generation)
	if manager._source_retired: return _reply("retired",generation)
	if manager._source_commit_depth>0: return _reply("committing",generation)
	if expected_generation>=0 and expected_generation!=generation:
		return _reply("stale_generation",generation)
	if typeof(node)!=TYPE_OBJECT or not is_instance_valid(node) or not node is Node or not node.is_inside_tree() or node.is_queued_for_deletion():
		return _reply("unavailable",generation)
	var id: int = node.get_instance_id()
	var entry: Array = manager._source_occurrences.get(id,[])
	if entry.is_empty() or entry[0].get_ref()!=node: return _reply("unavailable",generation)
	var host: Node = entry[1].get_ref()
	var parent := Hosts.normal_parent(node)
	if host==null or not host.is_inside_tree() or host.is_queued_for_deletion() or parent==null or parent.get_instance_id()!=entry[2]:
		return _reply("unavailable",generation)
	# Layout presentation can move Nodes behind a native proxy. Follow the
	# framework's existing logical parent link, including across nested hosts.
	var ancestor := parent
	while ancestor!=null and ancestor!=host:
		if ancestor.is_queued_for_deletion(): return _reply("unavailable",generation)
		ancestor = Hosts.normal_parent(ancestor)
	if ancestor!=host: return _reply("unavailable",generation)
	var stamp: PackedStringArray = entry[3].split("|",true,3)
	if stamp.size()!=4: return _reply("unavailable",generation)
	var start := _point(stamp[1])
	var end := _point(stamp[2])
	if start.is_empty() or end.is_empty() or start.offset>=end.offset: return _reply("unavailable",generation)
	if not expected_revision.is_empty() and expected_revision!=stamp[0]: return _reply("stale_revision",generation)
	var path := stamp[3]
	if not path.is_absolute_path() and not path.begins_with("<"): path = "res://"+path
	var result := _reply("ok",generation)
	result.site = {"path":path,"declaring_component":path,"revision":stamp[0],"range":{"start":start,"end":end}}
	result.occurrence = {"instance_id":id,"host_instance_id":host.get_instance_id()}
	return result

static func _point(value: String) -> Dictionary:
	var parts := value.split(",")
	if parts.size()!=3: return {}
	for part in parts:
		if not part.is_valid_int() or int(part)<0: return {}
	return {"offset":int(parts[0]),"line":int(parts[1]),"column":int(parts[2])}

static func _reply(status: String, generation: int) -> Dictionary:
	return {"version":CAPABILITY_VERSION,"coordinates":"utf32","generation":generation,"status":status}
