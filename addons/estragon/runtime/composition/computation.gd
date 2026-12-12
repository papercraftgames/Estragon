extends RefCounted
const GridDefinition = preload("../node/internal/grid_definition.gd")
const GRID_CONFIG := GridDefinition.CONFIG
const GeometryContract = preload("../node/internal/geometry_contract.gd")
const StackContract = preload("../node/internal/stack_contract.gd")
const VisualStyle = preload("../node/internal/visual_style_2d.gd")
const Length = preload("../node/internal/length.gd")
const NativeAttributes = preload("native_attributes.gd")
const Profile = preload("profile.tres")
## F01 computation and retained static-shape records external to native objects.
const Binding = preload("binding.gd")
const Element = preload("element.gd")
const Hosts = preload("../node/internal/composition_hosts.tres")
class Mounted extends RefCounted:
	var component_id := ""
	var node: WeakRef
	var id: int
	var borrowed: WeakRef
	var type: Variant
	var key: Variant
	var keyed := false
	var slot: Array = []
	var properties: Dictionary = {}
	var defaults: Dictionary = {}
	var tracked_writes: Dictionary = {}
	var handlers: Dictionary = {}
	var bindings: Dictionary = {}
	var children: Array = []
	var leaf: Element
	var authored_site: String
var _id_contract := {}
var _observable_ids := {}
var _id_slots := {} # name -> [WeakRef, instance ID, exit callback]
var _pending_id_changes := {} # name -> first undispatched slot (or [])
var _exiting_ids := {}
var _committing_ids := false
var _notifying_ids := false
var render_cache = preload("render_cache.gd").new()
var cache_observers: Dictionary = {}
var notification_callbacks: Dictionary = {}
var host: WeakRef
var projection
var _borrow_seen: Dictionary = {}
var _observes_children := false
var layout_host
var state: WeakRef
var parent_computation: WeakRef
var mounted: Mounted
var subscriptions: Dictionary = {}
var committed_reads: Dictionary = {}
var queued := false
var active := true
var disposed := false
var runs := 0
var live_sites: Dictionary = {}
var allocations := 0
var writes := 0
var frees := 0
var moves := 0
var _rendering := false
var _again := false
var _consecutive := 0
var validation_error := ""
var commit_error := ""
var _track_sources: bool
var _source_ids: Variant
func _init(owner: Node, manager: Resource) -> void:
	host = weakref(owner)
	state = weakref(manager)
	_track_sources = manager._source_queries_enabled
	if _track_sources: _source_ids = []
	projection = preload("projection.gd").new(self,owner)
	layout_host = preload("layout_host.gd").new(owner)
	var ancestor := owner.get_parent()
	while ancestor != null:
		if manager.records.has(ancestor.get_instance_id()):
			parent_computation = weakref(manager.records[ancestor.get_instance_id()])
			break
		ancestor = ancestor.get_parent()
func schedule(_previous: Variant = null, _value: Variant = null) -> void:
	if not active or disposed: return
	for entry in render_cache.children.get("$root",[]): entry.invalidate()
	if Profile.is_enabled():
		Profile.add("schedule_requests")
		if queued: Profile.add("coalesced")
	if _rendering: _again = true
	if not queued:
		queued = true
		state.get_ref().enqueue(self)
func depth() -> int:
	var parent = parent_computation.get_ref() if parent_computation != null else null
	if parent != null and not parent.disposed: return parent.depth()+1
	var node = host.get_ref()
	var result := 0
	while node != null:
		result += 1
		node = node.get_parent()
	return result
func suspend() -> void:
	active = false
	if _track_sources: _clear_sources()
	_publish_ids()
	_notify_id_changes()
	render_cache = preload("render_cache.gd").new()
	cache_observers.clear()
	committed_reads.clear()
	projection.stop()
	Hosts.replace_projection(self,{}, {})
	layout_host.stop()
	_disconnect_bindings(mounted)
	_disconnect()
func resume() -> void:
	active = true
	layout_host.start()
	schedule()
func _disconnect() -> void:
	for key in subscriptions:
		var pair: Array = subscriptions[key]
		var source = pair[0].get_ref()
		if source != null and source.is_connected(pair[1],notification_callbacks.get(key,Callable())):
			source.disconnect(pair[1],notification_callbacks[key])
			if Profile.is_enabled(): Profile.add("subscription_disconnects")
	subscriptions.clear()
	notification_callbacks.clear()
func _subscribe(next: Dictionary) -> void:
	for key in subscriptions.keys():
		if next.has(key): continue
		var pair: Array = subscriptions[key]
		var source = pair[0].get_ref()
		if source != null and source.is_connected(pair[1],notification_callbacks.get(key,Callable())):
			source.disconnect(pair[1],notification_callbacks[key])
			if Profile.is_enabled(): Profile.add("subscription_disconnects")
	for key in notification_callbacks.keys():
		if not next.has(key): notification_callbacks.erase(key)
	for key in next:
		if not subscriptions.has(key): _connect_observer(key,next[key])
	subscriptions = next
func _flush() -> void:
	queued = false
	var prepared := _prepare()
	if not prepared.is_empty(): _commit(prepared)

func _prepare(emit_error := true) -> Dictionary:
	var owner = host.get_ref()
	var manager = state.get_ref()
	if disposed or not active or owner == null or not owner.is_inside_tree() or manager == null:
		if Profile.is_enabled(): Profile.add("cancelled_jobs")
		return {}
	var started: int = Time.get_ticks_usec() if Profile.is_enabled() else 0
	if Profile.is_enabled(): Profile.add("views")
	_rendering = true
	_again = false
	manager.enter_render(self)
	manager.begin()
	if manager.live_view.active:
		manager.live_view.tracking = {}
		manager.live_view.collecting = true
	var desired = manager.call_at("$root",Callable(owner,"build_view"),[])
	var reads: Dictionary = manager.finish()
	reads.merge(manager.leave_render(),true)
	# New reads are connected eagerly by watch(). Retain previous native-tree
	# subscriptions on failed preflight; prune them only after successful validation.
	if Profile.is_enabled(): Profile.elapsed("view",started)
	_borrow_seen.clear()
	_observes_children = false
	validation_error = ""
	_id_contract.clear()
	_observable_ids.clear()
	var script: Script = owner.get_script()
	while script!=null:
		var constants := script.get_script_constant_map()
		for name in constants:
			if not str(name).begins_with("_GOGO_COMPONENT_IDS_"): continue
			_id_contract.merge(constants[name],false)
			# A legacy Script may have an unrelated signal of the same name.
			if constants.get("_GOGO_COMPONENT_IDSOBSERVED_"+str(name).trim_prefix("_GOGO_COMPONENT_IDS_"))==true:
				_observable_ids.merge(constants[name],false)
		script = script.get_base_script()
	var phase_started := Time.get_ticks_usec() if Profile.is_enabled() else 0
	desired = _normalize(desired,[],0,mounted)
	if phase_started!=0: Profile.elapsed("normalize",phase_started)
	if manager.live_view.active:
		for site in manager.live_view.tracking: live_sites[site] = true
		manager.live_view.collecting = false
		manager.live_view.tracking = {}
	_rendering = false
	phase_started = Time.get_ticks_usec() if Profile.is_enabled() else 0
	var valid := desired is Element and _valid(desired,mounted)
	if phase_started!=0: Profile.elapsed("validate",phase_started)
	if valid:
		phase_started = Time.get_ticks_usec() if Profile.is_enabled() else 0
		valid = _preflight(desired,mounted,owner)
		if phase_started!=0: Profile.elapsed("preflight",phase_started)
	if valid:
		phase_started = Time.get_ticks_usec() if Profile.is_enabled() else 0
		valid = _rescue_clear(desired,mounted,owner)
		if phase_started!=0: Profile.elapsed("rescue",phase_started)
	if not valid:
		var repair_reads := committed_reads.duplicate()
		repair_reads.merge(reads,true)
		_subscribe(repair_reads)
		if emit_error: push_error(validation_error if not validation_error.is_empty() else "Invalid composition output or foreign boundary conflict; previous tree retained")
		return {}
	return {"owner":owner,"desired":desired,"reads":reads,"started":started}

func _commit(prepared: Dictionary) -> void:
	commit_error = ""
	var owner: Node = prepared.owner
	var desired = prepared.desired
	var reads: Dictionary = prepared.reads
	if layout_host.layout!=null: layout_host.layout.context_owner=null
	committed_reads = reads.duplicate()
	_subscribe(reads)
	# A nested array may be an empty get_children() result. Observe native
	# changes without inspecting the expression source or polling the tree.
	if _observes_children: projection.start()
	else: projection.stop()
	# Catch mutation after a read during first composition/commit as a later
	# pass. Source-side effects are unsupported, but never recurse into SceneTree.
	_rendering = true
	var manager = state.get_ref()
	if _track_sources: manager._source_commit_depth += 1
	var phase_started := Time.get_ticks_usec() if Profile.is_enabled() else 0
	_committing_ids = true
	mounted = _reconcile(desired,mounted,owner,owner)
	if phase_started!=0:
		Profile.elapsed("reconcile",phase_started)
		phase_started = Time.get_ticks_usec()
	var projected := {}
	var ordering := {}
	_projection_tree(mounted,projected,ordering)
	Hosts.replace_projection(self,projected,ordering)
	layout_host.update(mounted.node.get_ref() if mounted != null else null)
	_committing_ids = false
	if commit_error.is_empty(): _publish_ids()
	if _track_sources:
		_clear_sources()
		if active and not disposed and commit_error.is_empty():
			_publish_sources(mounted,manager)
		manager._source_commit_depth -= 1
	if phase_started!=0: Profile.elapsed("projection",phase_started)
	# Keep the existing invalidation guard active while handlers change state.
	_notify_id_changes()
	if active and not disposed and is_instance_valid(owner) and commit_error.is_empty() and owner.has_signal("render_complete"):
		owner.emit_signal("render_complete")
	_rendering = false
	runs += 1
	if Profile.is_enabled(): Profile.elapsed("computation",prepared.started)
	if _again:
		_consecutive += 1
		if _consecutive > 16:
			suspend()
			push_error("F01 composition invalidated itself repeatedly; move mutations out of build_view")
		else: schedule()
	else: _consecutive = 0

## Isolate memoized descriptions and provisional observers until every
## affected root has passed the existing complete-description preflight.
func prepare_live_view() -> Dictionary:
	var previous := {"cache":render_cache,"observers":cache_observers,"sites":live_sites,
		"subscriptions":subscriptions.duplicate(),"again":_again,"ids":_id_contract.duplicate(),"observable_ids":_observable_ids.duplicate(),
		"borrow":_borrow_seen.duplicate(),"children":_observes_children}
	render_cache = preload("render_cache.gd").new()
	cache_observers = {}
	live_sites = {}
	return {"previous":previous,"prepared":_prepare(false)}

func cancel_live_view(previous: Dictionary) -> void:
	_subscribe(previous.subscriptions)
	render_cache = previous.cache
	cache_observers = previous.observers
	live_sites = previous.sites
	_again = previous.again
	_id_contract = previous.ids
	_observable_ids = previous.observable_ids
	_borrow_seen = previous.borrow
	_observes_children = previous.children
# Copy descriptions into a validated snapshot. Never rewrite an authored Array or
# descriptor: callers may reuse either, and cycles must fail before native edits.
func _normalize(value, ancestors: Array = [], level: int = 0, previous: Mounted = null):
	if not value is Element or level>128 or ancestors.has(value): return null
	if not value.attribute_error.is_empty():
		validation_error = value.attribute_error
		return null
	if value.keyed and not _key_valid(value.key): return null
	var next := ancestors.duplicate()
	next.append(value)
	if Profile.is_enabled(): Profile.add("normalized_elements")
	var result := Element.new(value.type,value.properties.duplicate(),value.handlers,[],value.source,value.key,value.keyed)
	if _track_sources: result.authored_site = value.authored_site
	result.component_id = value.component_id
	result.declaration_owner = value.declaration_owner
	result.placement = value.placement.duplicate(true)
	result.origins = value.origins.duplicate()
	result.spread_properties = value.spread_properties.duplicate()
	for key in value.bindings:
		var linkage = value.bindings[key]
		result.bindings[key] = linkage.snapshot() if linkage is Binding else linkage
	var old_children := previous.children if _compatible(result,previous) else []
	if not _flatten(value.children,[],result.children,next,level+1,old_children): return null
	return result
func _key_valid(key) -> bool:
	return typeof(key)==TYPE_INT or typeof(key)==TYPE_STRING and not key.is_empty()
func _flatten(values: Array, path: Array, output: Array, ancestors: Array, level: int, previous: Array = []) -> bool:
	if level>128: return false
	for index in range(values.size()):
		var slot := path.duplicate()
		slot.append(index)
		var value = values[index]
		if value is Array:
			_observes_children = true
			if not _flatten(value,slot,output,ancestors,level+1,previous): return false
		elif value==null: output.append(null)
		elif value is Node:
			_observes_children = true
			var manager = state.get_ref()
			if manager.is_managed(value): continue
			if value.get_parent() != host.get_ref():
				var label: String = str(value.get_path()) if value.is_inside_tree() else str(value.name)
				push_error(ancestors.back().source+": GGX borrowed children must be persistent direct children of the rendering host: "+label)
				return false
			if value.owner == null: continue # Foreign runtime actors remain native.
			if _borrow_seen.has(value.get_instance_id()):
				push_error(ancestors.back().source+": GGX scene child referenced more than once: "+str(value.get_path()))
				return false
			_borrow_seen[value.get_instance_id()] = true
			var child := Element.new()
			child.borrowed = weakref(value)
			child.slot = slot
			output.append(child)
		else:
			var old: Mounted = previous[output.size()] if output.size()<previous.size() else null
			if level<128 and old!=null and old.leaf!=null and old.slot==slot and _same_leaf(value,old.leaf):
				if Profile.is_enabled(): Profile.add("retained_leaf_normalizations")
				output.append(old.leaf)
				continue
			var child = _normalize(value,ancestors,level+1,old if old!=null and old.slot==slot else null)
			if child==null: return false
			child.slot = slot
			output.append(child)
	return true

func _leaf_shape(value: Element) -> bool:
	return (value.type is String and not value.keyed and value.borrowed==null
		and value.component_id.is_empty() and value.declaration_owner==null
		and value.children.is_empty() and value.placement.is_empty()
		and value.bindings.is_empty() and value.handlers.is_empty()
		and value.spread_properties.is_empty() and value.attribute_error.is_empty())

func _same_leaf(value, snapshot: Element) -> bool:
	if not value is Element or not _leaf_shape(value): return false
	if value.type!=snapshot.type or value.source!=snapshot.source or value.origins!=snapshot.origins:
		return false
	if _track_sources and value.authored_site!=snapshot.authored_site: return false
	if value.properties.size()!=snapshot.properties.size(): return false
	for key in snapshot.properties:
		if not value.properties.has(key) or not is_same(value.properties[key],snapshot.properties[key]): return false
	return true

func _remember_leaf(desired: Element, record: Mounted) -> void:
	record.leaf = null
	if not _leaf_shape(desired): return
	for value in desired.properties.values():
		if typeof(value) not in [TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_STRING_NAME,TYPE_VECTOR2,TYPE_VECTOR2I,TYPE_VECTOR3,TYPE_VECTOR3I,TYPE_COLOR]: return
	# Own the empty handler map as well as the already copied properties.
	desired.handlers = {}
	desired.retained_leaf = true
	record.leaf = desired

func _retained_leaf_node(desired: Element, previous: Mounted) -> Node:
	if not desired.retained_leaf or previous==null or not is_same(previous.leaf,desired): return null
	var node: Node = previous.node.get_ref()
	if node==null or node.get_script()!=null or Hosts.find(node)!=null: return null
	return node
# Exact key type participates in identity (bool/float never alias int).
func _identity(value, index: int) -> String:
	if value.borrowed != null: return "n:"+str(value.borrowed.get_ref().get_instance_id()) if value.borrowed.get_ref() != null else "expired"
	if value.keyed: return "k:"+str(typeof(value.key))+":"+str(value.key)
	return "p:"+str(value.slot if not value.slot.is_empty() else [index])
func _matches(desired: Array, previous: Array) -> Array:
	var old := {}
	for index in range(previous.size()):
		if previous[index]!=null: old[_identity(previous[index],index)] = previous[index]
	var result: Array = []
	for index in range(desired.size()):
		result.append(old.get(_identity(desired[index],index)) if desired[index]!=null else null)
	return result
func _valid(desired: Element, previous: Mounted) -> bool:
	if desired.retained_leaf:
		if Profile.is_enabled(): Profile.add("retained_leaf_validations")
		return true
	if Profile.is_enabled(): Profile.add("validations")
	if desired.borrowed != null: return desired.borrowed.get_ref() != null
	if not desired.type is String and not desired.type is Script: return false
	if not desired.component_id.is_empty():
		if desired.declaration_owner==null or desired.declaration_owner.get_ref()!=host.get_ref():
			validation_error = desired.source+": GGX id belongs to a different declaring component; foreign-owner ID descriptions cannot be mounted here; previous tree retained"
			return false
		var expected = _id_contract.get(desired.component_id)
		var compatible := false
		if expected is String:
			compatible = ClassDB.is_parent_class(desired.type if desired.type is String else desired.type.get_instance_base_type(),expected)
		elif expected is Script:
			var actual = desired.type if desired.type is Script else null
			while actual!=null:
				if actual==expected: compatible = true
				actual = actual.get_base_script()
		if not compatible:
			validation_error = desired.source+": GGX id has no compatible typed declaring member; previous tree retained"
			return false
	if desired.type == null: return false
	if desired.type is String:
		if not ClassDB.class_exists(desired.type) or not ClassDB.is_parent_class(desired.type,"Node") or not ClassDB.can_instantiate(desired.type): return false
	elif desired.type is Script:
		if not desired.type.can_instantiate() or not ClassDB.is_parent_class(desired.type.get_instance_base_type(),"Node"): return false
	else: return false
	for key in desired.bindings:
		var binding = desired.bindings[key]
		if not binding is Binding or not binding.valid:
			validation_error = desired.location(str(key))+": invalid observable "+({TYPE_BOOL:"Bool",TYPE_STRING:"String",TYPE_FLOAT:"float",TYPE_INT:"int"}.get(binding.kind,"typed") if binding is Binding else "typed")+" binding endpoint; previous tree retained"
			return false
	for event in desired.handlers:
		var handler = desired.handlers[event]
		if not handler is Callable or not handler.is_valid(): return _invalid_attribute(desired,event,"signal requires a valid native Callable")
	var names := {}
	var keys := {}
	if desired.keyed and not _key_valid(desired.key): return false
	for child in desired.children:
		if child == null: continue
		if not child is Element or not _valid(child,null): return false
		if child.keyed:
			var key := _identity(child,0)
			if keys.has(key): return false
			keys[key] = true
		var name: String = str(child.properties.get("name",""))
		if not name.is_empty():
			if names.has(name): return _invalid_attribute(child,"name","duplicate declared sibling name "+name)
			names[name] = true
	return true
func _collect_foreign(record, result: Array) -> void:
	if record==null or record.borrowed != null: return
	var node = record.node.get_ref()
	if node==null: return
	var known: Array = []
	for child in record.children:
		if child==null: continue
		_collect_foreign(child,result)
		if child.node.get_ref()!=null: known.append(child.node.get_ref())
	var manager = state.get_ref()
	if manager!=null and manager.records.has(node.get_instance_id()):
		var nested = manager.records[node.get_instance_id()].mounted
		_collect_foreign(nested,result)
		if nested!=null and nested.node.get_ref()!=null: known.append(nested.node.get_ref())
	for child in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
		if not known.has(child) and not result.has(child): result.append(child)
func _planned_foreign(desired, previous, result: Array) -> void:
	if previous==null: return
	if desired==null or not _compatible(desired,previous):
		_collect_foreign(previous,result)
		return
	if desired.retained_leaf and is_same(previous.leaf,desired): return
	var matches := _matches(desired.children,previous.children)
	for index in range(previous.children.size()):
		var old = previous.children[index]
		var next = null
		var found := matches.find(old) if old!=null else -1
		if found>=0: next = desired.children[found]
		_planned_foreign(next,old,result)
func _rescue_clear(desired, previous, owner: Node) -> bool:
	var rescued: Array = []
	_planned_foreign(desired,previous,rescued)
	var names := {}
	for existing in (owner._layout_children() if owner.has_method("_layout_children") else owner.get_children()):
		if previous!=null and existing==previous.node.get_ref(): continue
		names[str(existing.name)] = true
	var desired_name: String = str(desired.properties.get("name",str(previous.node.get_ref().name) if previous!=null and _compatible(desired,previous) else ""))
	if not desired_name.is_empty(): names[desired_name] = true
	for child in rescued:
		var name: String = str(child.name)
		if names.has(name): return false
		names[name] = true
	return true
func _boundary_clear(desired: Element, parent: Node) -> bool:
	var name: String = str(desired.properties.get("name",""))
	if name.is_empty(): return true
	for child in (parent._layout_children() if parent.has_method("_layout_children") else parent.get_children()):
		if str(child.name)==name: return false
	return true
func _mount(desired: Element, parent: Node, owner: Node) -> Mounted:
	if parent.has_method("_composition_child_parent"): parent = parent._composition_child_parent()
	var record := Mounted.new()
	if desired.borrowed != null:
		record.borrowed = desired.borrowed
		record.node = desired.borrowed
		return record
	var node: Node = ClassDB.instantiate(desired.type) if desired.type is String else desired.type.new()
	state.get_ref().managed[node.get_instance_id()] = weakref(node)
	allocations += 1
	if Profile.is_enabled(): Profile.add("nodes_created")
	record.node = weakref(node)
	record.id = node.get_instance_id()
	record.type = desired.type
	record.key = desired.key
	record.keyed = desired.keyed
	record.slot = desired.slot.duplicate()
	_apply(desired,record)
	parent.add_child(node)
	# F01 managed views are runtime output, intentionally not serialized into
	# PackedScene. Reload mounts descriptions once; authored host ownership is
	# untouched. Persisting adopted managed regions belongs to later cutover.
	for child in desired.children: record.children.append(_mount(child,node,owner) if child != null else null)
	_remember_leaf(desired,record)
	return record
func _apply(desired: Element, record: Mounted) -> void:
	record.component_id = desired.component_id
	if _track_sources: record.authored_site = desired.authored_site
	var node: Node = record.node.get_ref()
	if node.has_method("_get_layout_coordinator"):
		var layout=node._get_layout_coordinator()
		layout.geometry_source=desired.location("x")
		for field in GeometryContract.COORDINATES:
			if desired.properties.has(field) and GeometryContract.active(desired.properties[field]):
				layout.geometry_source=desired.location(field)
				break
	var numeric := preload("../node/internal/numeric_contract.gd").marked(desired.type)
	var native_rotation := node is Node3D and (desired.properties.has("rotation") or desired.properties.has("rotation_degrees"))
	# Both native Euler properties address the same rotation. Capture the
	# baseline in both units before the first authored write in either unit.
	if native_rotation and not record.defaults.has("rotation"):
		record.defaults.rotation = node.rotation
		record.defaults.rotation_degrees = node.rotation_degrees
	# Capture the real class/_init defaults before its first authored write, with
	# no probe instances. Later first ownership preserves preexisting native state.
	for key in desired.properties:
		if not record.defaults.has(key):
			var visibility_owner = _visibility_owner(node) if key=="visible" else null
			record.defaults[key] = visibility_owner.authored_visibility(node) if visibility_owner!=null else node.get(key)
			# An unattached native Node starts unnamed, but set_name rejects empty
			# names after attachment. Restore its native class label instead;
			# Godot retains authority over sibling-name uniqueness.
			if key=="name" and str(record.defaults[key]).is_empty(): record.defaults[key] = node.get_class()
	var resets := _property_resets(desired,record)
	var tracked := {}
	var context_changed := Hosts.get_placement(node)!=desired.placement
	for key in GeometryContract.TRANSLATION+["top_level"]:
		if record.properties.has(key)!=desired.properties.has(key) or desired.properties.has(key) and not is_same(record.properties.get(key),desired.properties[key]): context_changed = true
	var geometry_api := GeometryContract.marked(desired.type)
	if geometry_api:
		if record.properties.has("top_level") and not desired.properties.has("top_level"): node.set_as_top_level(false)
		var values := _geometry_values(desired,record)
		var changed := false
		for key in GeometryContract.FIELDS:
			if not is_same(node.get(key),values[key]):
				changed = true
				writes += 1
				if Profile.is_enabled(): Profile.add("property_writes")
		if changed: node._apply_geometry(values)
	for key in record.bindings.keys():
		if not desired.bindings.has(key) or not record.bindings[key].same(desired.bindings[key]):
			record.bindings[key].disconnect_edit()
			if node.has_method("_binding_replaced"): node._binding_replaced()
			record.bindings.erase(key)
	if numeric:
		for key in record.bindings: record.bindings[key].writing = true
		node._apply_numeric(_numeric_config(desired,record))
		for key in record.bindings: record.bindings[key].writing = false
	for key in desired.bindings:
		var binding = record.bindings.get(key,desired.bindings[key])
		record.bindings[key] = binding
		if state.get_ref().live_view.active:
			binding.read = desired.bindings[key].read
			binding.write = desired.bindings[key].write
		if not is_same(node.get(key),desired.bindings[key].value):
			binding.project(node,desired.bindings[key].value)
			writes += 1
			if Profile.is_enabled(): Profile.add("property_writes")
		binding.attach(node,self)
		if not binding.connected: commit_error = desired.location(key)+": native edit listener could not connect"
	Hosts.set_placement(node,desired.placement)
	# A failed transparent root may depend on host placement authority rather
	# than a user getter. Retry through the existing computation queue on the
	# corresponding committed authoring change, never by polling or a new binder.
	if context_changed and Hosts.find(node)!=null and state.get_ref().records.has(node.get_instance_id()): state.get_ref().records[node.get_instance_id()].schedule()
	var grid := GridDefinition.marked(desired.type)
	if grid:
		node._apply_grid(_grid_config(desired))
	var stack := StackContract.registered(desired.type)
	var scroll := VisualStyle.marked(desired.type,"ESTRAGON_SCROLL_2D")
	if scroll:
		for key in ["scrollbar_size","vertical_scrollbar_width","horizontal_scrollbar_height","scrollbar_style"]:
			if record.properties.has(key) and not desired.properties.has(key) and not resets.has(key):
				node.set(key,record.defaults[key])
				writes += 1
				if Profile.is_enabled(): Profile.add("property_writes")
	if stack:
		var policy := resets.duplicate()
		if record.properties.has("direction") and not desired.properties.has("direction"): policy.direction=StackContract.initial(desired.type)
		policy.merge(desired.properties,true)
		node._apply_stack_policy(policy)
	for key in resets:
		if geometry_api and key in GeometryContract.FIELDS: continue
		if scroll and key=="scroll_offset": continue
		if numeric and key in preload("../node/internal/numeric_contract.gd").FIELDS: continue
		if (not stack or key not in ["direction","horizontal_align","vertical_align"]) and (not grid or key not in GRID_CONFIG): _set_native_property(node,key,resets[key])
		writes += 1
		if Profile.is_enabled(): Profile.add("property_writes")
	# An omitted previously declared border side removes that local override;
	# do not turn omission into permanent native state or change other props.
	if VisualStyle.supported(desired.type):
		for key in record.properties:
			if (key in Length.BORDER_EDGES or key in VisualStyle.RADII.slice(1)) and not desired.properties.has(key):
				node.set(key,"auto")
				writes += 1
				if Profile.is_enabled(): Profile.add("property_writes")
	if Length.registered(desired.type,"min_width"):
		for key in Length.MINIMUMS:
			if record.properties.has(key) and not desired.properties.has(key):
				node.set(key,0.0)
				writes += 1
				if Profile.is_enabled(): Profile.add("property_writes")
	if Length.registered(desired.type,"max_width"):
		for key in Length.MAXIMUMS:
			if record.properties.has(key) and not desired.properties.has(key): node.set(key,"auto")
	if StackContract.self_registered(desired.type) and record.properties.has("align_self") and not desired.properties.has("align_self"):
		node.set("align_self","auto")
		writes += 1
		if Profile.is_enabled(): Profile.add("property_writes")
	for key in desired.properties:
		if geometry_api and key in GeometryContract.FIELDS: continue
		if numeric and key in preload("../node/internal/numeric_contract.gd").FIELDS: continue
		if scroll and key=="scroll_offset": continue
		var changed_value: bool = not record.properties.has(key) or not is_same(record.properties[key],desired.properties[key])
		if native_rotation and key in ["rotation","rotation_degrees"]:
			var other := "rotation_degrees" if key=="rotation" else "rotation"
			if record.properties.has(other) and not desired.properties.has(other): changed_value = true
		if changed_value or key=="value" and Binding.declared(node.get_script(),"value",typeof(desired.properties[key])) and not is_same(node.get(key),desired.properties[key]):
			if key=="value" and VisualStyle.marked(desired.type,"ESTRAGON_RADIO"): node._apply_radio_identity(desired.properties[key])
			elif key=="value" and VisualStyle.marked(desired.type,"ESTRAGON_OPTION"): node._apply_option_identity(desired.properties[key])
			elif not stack or key not in ["direction","horizontal_align","vertical_align"]: _set_native_property(node,key,desired.properties[key])
			writes += 1
			if Profile.is_enabled(): Profile.add("property_writes")
		if desired.spread_properties.has(key) or _tracks_presentation(desired.type,key):
			if changed_value or not record.tracked_writes.has(key) and not record.properties.has(key):
				tracked[key] = node.get(key)
			elif record.tracked_writes.has(key):
				tracked[key] = record.tracked_writes[key]
	# Apply the effective authored offset after geometry/axis flags. A dirty
	# component retains it until the same core's next arrangement, so attribute
	# order cannot clamp restoration against the previous viewport range.
	if scroll:
		var offset = desired.properties if desired.properties.has("scroll_offset") else resets
		if offset.has("scroll_offset") and (not desired.properties.has("scroll_offset") or not record.properties.has("scroll_offset") or not is_same(record.properties.scroll_offset,offset.scroll_offset)):
			node.set("scroll_offset",offset.scroll_offset)
			writes += 1
			if Profile.is_enabled(): Profile.add("property_writes")
	for event in record.handlers:
		if not desired.handlers.has(event) or record.handlers[event]!=desired.handlers[event]:
			if node.is_connected(event,record.handlers[event]):
				node.disconnect(event,record.handlers[event])
				if Profile.is_enabled(): Profile.add("handler_disconnects")
	for event in desired.handlers:
		if not record.handlers.has(event) or record.handlers[event]!=desired.handlers[event]:
			if Profile.is_enabled(): Profile.add("handler_connects")
			if node.connect(event,desired.handlers[event],Object.CONNECT_PERSIST)!=OK:
				commit_error = desired.location(event)+": native signal handler could not connect"
				push_error(commit_error)
	record.properties = desired.properties.duplicate()
	record.handlers = desired.handlers.duplicate()
	# Keep specialized spread-owned properties on their existing policy paths.
	for key in desired.spread_properties:
		if not tracked.has(key) and not _tracks_presentation(desired.type,key):
			tracked[key] = node.get(key)
	for key in record.tracked_writes:
		if not desired.properties.has(key) and _tracks_presentation(desired.type,key):
			record.defaults.erase(key)
	record.tracked_writes = tracked

func _tracks_presentation(type, key: String) -> bool:
	# Shared paint fields have a declarative setter contract. Geometry,
	# content, binding values and native application properties keep their
	# own policies. Corner overrides use the existing automatic reset.
	return VisualStyle.property(key) and key not in Length.BORDER_EDGES and key not in VisualStyle.RADII.slice(1) and VisualStyle.supported(type)

func _property_resets(desired: Element, record) -> Dictionary:
	var result := {}
	if record==null or not _compatible(desired,record): return result
	var node = record.node.get_ref()
	for key in record.tracked_writes:
		if desired.properties.has(key) or desired.bindings.has(key) or (key=="align_self" and StackContract.self_registered(desired.type)) or key in Length.BORDER_EDGES or key in Length.MINIMUMS or key in Length.MAXIMUMS: continue
		if node is Node3D and (key=="rotation" and desired.properties.has("rotation_degrees") or key=="rotation_degrees" and desired.properties.has("rotation")): continue
		# Do not overwrite imperative native changes made since our last commit.
		if is_same(node.get(key),record.tracked_writes[key]) and not is_same(node.get(key),record.defaults[key]): result[key] = record.defaults[key]
	return result

func _effective_name(desired: Element, record) -> String:
	if desired.properties.has("name"): return str(desired.properties.name)
	var resets := _property_resets(desired,record)
	if resets.has("name"): return str(resets.name)
	return str(record.node.get_ref().name) if _compatible(desired,record) else ""

func _invalid_attribute(desired: Element, key: String, message: String) -> bool:
	validation_error = desired.location(key)+": attribute '"+key+"': "+message+"; previous tree retained"
	return false

func _handler_error(handler: Callable, emitted: int) -> String:
	# Named methods expose public metadata on both supported engines. Custom
	# Callables without method metadata retain native invocation semantics.
	if handler.is_custom(): return ""
	var target = handler.get_object()
	if target==null: return ""
	for method in target.get_method_list():
		if method.name!=handler.get_method(): continue
		if int(method.flags)&METHOD_FLAG_VARARG: return ""
		var supplied := emitted
		var maximum: int = method.args.size()
		if supplied<maximum-method.default_args.size() or supplied>maximum: return "Callable arity does not match native signal"
		return ""
	return ""
func _compatible(desired: Element, record: Mounted) -> bool:
	if record == null: return false
	if desired.borrowed != null or record.borrowed != null:
		return desired.borrowed != null and record.borrowed != null and desired.borrowed.get_ref() != null and desired.borrowed.get_ref() == record.node.get_ref()
	return record != null and is_same(record.type,desired.type) and record.keyed==desired.keyed and (not desired.keyed or typeof(record.key)==typeof(desired.key) and record.key==desired.key) and record.node.get_ref()!=null
func _reconcile(desired, record, parent: Node, owner: Node):
	if parent.has_method("_composition_child_parent"): parent = parent._composition_child_parent()
	if desired!=null and desired.retained_leaf:
		var retained := _retained_leaf_node(desired,record)
		if retained!=null and Hosts.normal_parent(retained)==parent and Hosts.get_placement(retained).is_empty():
			if Profile.is_enabled(): Profile.add("retained_leaf_reconciles")
			return record
	if Profile.is_enabled(): Profile.add("reconciles")
	if desired == null:
		if record != null: _free_managed(record,owner)
		return null
	if not _compatible(desired,record):
		if record != null: _free_managed(record,owner)
		return _mount(desired,parent,owner)
	if record.borrowed != null: return record
	_apply(desired,record)
	var node: Node = record.node.get_ref()
	if Hosts.normal_parent(node)!=parent:
		Hosts.restore_presentation(node)
		if node.get_parent()!=null: node.get_parent().remove_child(node)
		parent.add_child(node)
		if Profile.is_enabled(): Profile.add("reparents")
	var matches := _matches(desired.children,record.children)
	# Dispose unmatched/retyped branches before mounts, including queued scopes.
	for old in record.children:
		if old==null: continue
		var index := matches.find(old)
		if index<0 or not _compatible(desired.children[index],old):
			_free_managed(old,owner)
			if index>=0: matches[index] = null
	_prepare_names(desired.children,matches,node)
	var children: Array = []
	for index in range(desired.children.size()):
		children.append(_reconcile(desired.children[index],matches[index],node,owner))
	record.children = children
	_order(children,node)
	_remember_leaf(desired,record)
	return record
# Release names that must change before applying final sibling names. Native
# Node otherwise silently renames a valid swap against the still-old sibling.
func _prepare_names(desired: Array, matches: Array, parent: Node) -> void:
	if parent.has_method("_composition_child_parent"): parent = parent._composition_child_parent()
	var pending: Array = []
	var targets := {}
	for index in range(desired.size()):
		var next = desired[index]
		var old = matches[index]
		if next==null or old==null: continue
		if not next.properties.has("name") and not _property_resets(next,old).has("name"): continue
		var final_name := _effective_name(next,old)
		var node: Node = old.node.get_ref()
		if node==null or Hosts.normal_parent(node)!=parent or str(node.name)==final_name: continue
		pending.append([node,old])
		targets[final_name] = true
	for pair in pending:
		var node: Node = pair[0]
		if not targets.has(str(node.name)): continue
		var temporary := "_EstragonRename_"+str(node.get_instance_id())
		while parent.has_node(NodePath(temporary)): temporary += "_"
		node.name = temporary
		if pair[1].tracked_writes.has("name"): pair[1].tracked_writes.name = node.name
		writes += 1
		if Profile.is_enabled(): Profile.add("property_writes")
# Keep a longest increasing subsequence of actual native indices. Everything
# else moves once, right to left beside its final successor; no-op moves zero.
func _order(children: Array, parent: Node) -> void:
	if parent.has_method("_composition_child_parent"): parent = parent._composition_child_parent()
	var nodes: Array = []
	for child in children:
		if child!=null and child.borrowed == null: nodes.append(Hosts.logical_slot(child.node.get_ref()))
	# Native child indices are unique. Binary-search minimal tails to recover
	# one longest increasing subsequence without quadratic comparisons.
	var tails: Array = []
	var tail_indices: Array = []
	var predecessors: Array = []
	for index in range(nodes.size()):
		var position: int = nodes[index].get_index()
		var low := 0
		var high := tails.size()
		while low<high:
			if Profile.is_enabled(): Profile.add("order_comparisons")
			var middle: int = (low+high)/2
			if tails[middle]<position: low = middle+1
			else: high = middle
		predecessors.append(tail_indices[low-1] if low>0 else -1)
		if low==tails.size():
			tails.append(position)
			tail_indices.append(index)
		else:
			tails[low] = position
			tail_indices[low] = index
	var best: int = tail_indices.back() if not tail_indices.is_empty() else -1
	var keep := {}
	while best>=0:
		keep[best] = true
		best = predecessors[best]
	var anchor: Node = null
	var previous_moves := moves
	for index in range(nodes.size()-1,-1,-1):
		var actual: Node = nodes[index]
		if not keep.has(index):
			var position := parent.get_child_count()-1 if anchor==null else anchor.get_index()-(1 if actual.get_index()<anchor.get_index() else 0)
			if actual.get_index()!=position:
				parent.move_child(actual,position)
				moves += 1
				if Profile.is_enabled(): Profile.add("moves")
		anchor = actual
	if moves!=previous_moves: Hosts.presentation_changed(parent)

func _visibility_owner(node: Node):
	if not node is CanvasItem: return null
	var parent: Node = Hosts.projected_parent(node)
	if parent==null: parent = Hosts.normal_parent(node)
	return Hosts._coordinator(parent)

func _set_native_property(node: Node, key: String, value) -> void:
	var owner = _visibility_owner(node) if key=="visible" else null
	if owner!=null and owner.set_omitted_visibility(node,value): return
	node.set(key,value)
	if key in ["modulate","z_index","z_as_relative","process_mode"]: Hosts.presentation_changed(node)

func _grid_config(desired: Element) -> Dictionary:
	var result := {"columns":null,"rows":null,"areas":[],"template":"","responsive":{},"horizontal_align":"stretch","vertical_align":"stretch"}
	for key in GRID_CONFIG:
		if desired.properties.has(key): result[key] = desired.properties[key]
	return result

func _geometry_values(desired, previous) -> Dictionary:
	var values := {}
	var node: Node = previous.node.get_ref() if _compatible(desired,previous) else null
	for key in GeometryContract.FIELDS:
		var fallback = "auto" if key in GeometryContract.COORDINATES+["width","height","align_self"] else 0
		values[key] = node.get(key) if node!=null else fallback
		if previous!=null and previous.properties.has(key) and not desired.properties.has(key): values[key] = fallback
		if desired.properties.has(key) and (node==null or not previous.properties.has(key) or not is_same(previous.properties[key],desired.properties[key])): values[key] = desired.properties[key]
	if values.grow is int: values.grow = float(values.grow)
	for key in GeometryContract.TRANSLATION:
		if desired.properties.has(key): values[key] = desired.properties[key]
	if node is Node2D: values.top_level = node.is_set_as_top_level()
	if previous!=null and previous.properties.has("top_level") and not desired.properties.has("top_level"): values.top_level = false
	if desired.properties.has("top_level"): values.top_level = desired.properties.top_level
	return values

# A transparent component reveals its root in its own existing computation.
# Validate its prospective participation against the actual containing Grid,
# without running its body early or reserving a speculative cell for the host.
func _geometry_grid_root(desired, values: Dictionary, parent: Node) -> Dictionary:
	if parent==null or parent.has_method("_get_layout_coordinator") or GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"): return {}
	var proxy = Hosts.find(parent)
	var containing = proxy.parent_coordinator() if proxy!=null else null
	var placement := Hosts.get_placement(parent)
	while containing!=null and containing._mode==containing.Mode.COMPOSITION:
		proxy = containing
		placement = proxy.model.placement
		containing = proxy.parent_coordinator()
	if containing==null or containing.model.strategy!="grid": return {}
	if GeometryContract.detached(values) and not placement.is_empty(): return {"error":"fully positioned managed root cannot reserve its transparent host a Grid cell"}
	var placements: Array = []
	var owner: Node = containing._host.get_ref()
	var logical: Array = owner._layout_children() if owner.has_method("_layout_children") else owner.get_children()
	for item in Hosts.children(owner,logical):
		if owner.has_method("_composition_is_private") and owner._composition_is_private(item): continue
		var sibling = containing.participant(item)
		if sibling==proxy:
			if not GeometryContract.detached(values): placements.append(placement)
		elif sibling!=null and (sibling.participates() or containing.is_grid_omitted(item)) and containing.model.participates(sibling.model):
			placements.append(Hosts.get_placement(item))
	return GridDefinition.configuration(containing.model.grid_config,placements)

func _authored_properties(record, node: Node) -> Dictionary:
	if record==null: return {}
	if record.node.get_ref()==node: return record.properties
	for child in record.children:
		var values := _authored_properties(child,node)
		if not values.is_empty(): return values
	return {}

func _geometry_host_error(parent: Node) -> Dictionary:
	var layout = Hosts.find(parent)
	while layout!=null and layout._mode==layout.Mode.COMPOSITION:
		var node: Node = layout._host.get_ref()
		var outer = parent_computation.get_ref() if parent_computation!=null else null
		while outer!=null:
			var values: Dictionary = outer._authored_properties(outer.mounted,node)
			var placement := {"x":0,"y":0}
			for key in GeometryContract.TRANSLATION:
				if values.has(key): placement[key] = values[key]
			placement.top_level = node.is_set_as_top_level()
			var problem := GeometryContract.error(placement)
			if not problem.is_empty(): return problem
			outer = outer.parent_computation.get_ref() if outer.parent_computation!=null else null
		layout = layout.parent_coordinator()
	return {}

func _geometry_scope(parent: Node) -> bool:
	if parent==null: return false
	var layout = parent._get_layout_coordinator() if parent.has_method("_get_layout_coordinator") else Hosts.find(parent)
	return layout!=null and layout._dimension==2 and layout.scope_root()!=null and layout.scope_root()._mode==layout.Mode.ENTRY

func _native_final(desired, previous, node: Node, key: String, fallback):
	if desired.properties.has(key): return desired.properties[key]
	if previous!=null and previous.properties.has(key): return previous.defaults.get(key,fallback)
	return node.get(key) if node is Node2D else fallback

func _preflight(desired, previous, parent: Node, contracts: Variant = null, placement_scope: bool = false, app_linear: Transform2D = Transform2D.IDENTITY, app_valid: bool = true) -> bool:
	if Profile.is_enabled(): Profile.add("preflights")
	if desired == null: return true
	if desired.borrowed != null: return desired.borrowed.get_ref() != null
	if parent!=null:
		placement_scope = _geometry_scope(parent)
		var layout=parent._get_layout_coordinator() if parent.has_method("_get_layout_coordinator") else Hosts.find(parent)
		var root=layout.root_host() if layout!=null else null
		if root is Node2D and parent is CanvasItem:
			app_valid=absf(root.get_global_transform_with_canvas().x.cross(root.get_global_transform_with_canvas().y))>0.000001
			if app_valid: app_linear=root.get_global_transform_with_canvas().affine_inverse()*parent.get_global_transform_with_canvas()
	if parent!=null and (not _radio_context(desired,previous,parent) or not _option_context(desired,previous,parent)): return false
	# Cache only within this synchronous desired-tree validation. No Script
	# contracts survive a commit or hide editor reload/metadata changes.
	if contracts==null: contracts = {}
	if not contracts.has(desired.type):
		if Profile.is_enabled(): Profile.add("metadata_builds")
		var native: String = desired.type if desired.type is String else desired.type.get_instance_base_type()
		var properties := {}
		var signals := {}
		for prop in ClassDB.class_get_property_list(native): properties[prop.name] = prop
		for event in ClassDB.class_get_signal_list(native): signals[event.name] = event
		var script = desired.type if desired.type is Script else null
		while script != null:
			for prop in script.get_script_property_list(): properties[prop.name] = prop
			for event in script.get_script_signal_list(): signals[event.name] = event
			for method in script.get_script_method_list():
				if method.name=="_init" and method.args.size()>method.default_args.size(): return false
			script = script.get_base_script()
		var canvas_transform := ClassDB.is_parent_class(native,"Node2D") or ClassDB.is_parent_class(native,"Control")
		contracts[desired.type] = {"properties":properties,"signals":signals,"canvas_transform":canvas_transform}
	var properties: Dictionary = contracts[desired.type].properties
	if not GeometryContract.marked(desired.type) and _compatible(desired,previous):
		var proxy = Hosts.find(previous.node.get_ref())
		if proxy!=null and proxy.model.position_owned!=Vector3.ZERO:
			var values := {"x":0 if proxy.model.positioned(0) else "auto","y":0 if proxy.model.positioned(1) else "auto"}
			for key in GeometryContract.TRANSLATION:
				if desired.properties.has(key): values[key] = desired.properties[key]
			if desired.properties.has("top_level"): values.top_level = desired.properties.top_level
			var problem := GeometryContract.error(values,desired.placement)
			if not problem.is_empty(): return _invalid_attribute(desired,problem.field,"transparent host: "+problem.error)
	if GeometryContract.marked(desired.type):
		var values := _geometry_values(desired,previous)
		var problem := GeometryContract.error(values,desired.placement,GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"))
		if not problem.is_empty(): return _invalid_attribute(desired,problem.field,problem.error)
		if GeometryContract.owned(values)!=Vector3.ZERO and not placement_scope and not GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"): return _invalid_attribute(desired,"x","authored geometry requires an immediate participating 2D parent in an Entry")
		if parent!=null and not GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"):
			var containing=parent._get_layout_coordinator() if parent.has_method("_get_layout_coordinator") else Hosts.find(parent)
			while containing!=null and containing._mode==containing.Mode.COMPOSITION: containing=containing.parent_coordinator()
			if containing!=null:
				var direction: String="grid" if containing.model.strategy=="grid" else ("none" if containing.model.strategy=="none" else ("row" if containing.model.axis==0 else "column"))
				var allocation := GeometryContract.allocation(values,direction)
				if not allocation.is_empty(): return _invalid_attribute(desired,allocation.field,allocation.error)
		if GeometryContract.owned(values)!=Vector3.ZERO and parent!=null:
			var host_error := _geometry_host_error(parent)
			if not host_error.is_empty(): return _invalid_attribute(desired,"x","transparent host: "+host_error.error)
		var app_axes := GeometryContract.application(values)
		if app_axes!=Vector2.ZERO and not GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"):
			var solved := preload("../node/internal/coordinator.gd").solve_application(app_linear,Vector2.ZERO,app_axes)
			for axis in range(2):
				if app_axes[axis]>0 and GeometryContract.paired(values,axis) and (app_linear[axis][axis]<=0.000001 or absf(app_linear[axis][1-axis])>0.000001 or absf(app_linear[1-axis][axis])>0.000001): solved={"error":"paired application edges require a positive axis-aligned containing basis"}
			if not app_valid or solved.has("error"):
				if layout_host.layout!=null:
					layout_host.layout.context_owner=weakref(self)
					layout_host.layout._last_context=layout_host.layout._context()
				return _invalid_attribute(desired,GeometryContract.field(values,0 if app_axes.x>0 else 1),solved.get("error","singular application transform"))
		var grid_root := _geometry_grid_root(desired,values,parent)
		if grid_root.has("error"): return _invalid_attribute(desired,"x",grid_root.error)
	if not GeometryContract.marked(desired.type):
		var native: String = desired.type if desired.type is String else desired.type.get_instance_base_type()
		if ClassDB.is_parent_class(native,"Control"):
			var grid_root := _geometry_grid_root(desired,{"x":"auto","y":"auto"},parent)
			if grid_root.has("error"): return _invalid_attribute(desired,"name",grid_root.error)
	if preload("../node/internal/numeric_contract.gd").marked(desired.type):
		var numeric = _numeric_config(desired,previous)
		if numeric.has("error"): return _invalid_attribute(desired,numeric.field,numeric.error)
	if desired.properties.has("orientation") and preload("../node/internal/numeric_contract.gd").marked(desired.type) and (not desired.properties.orientation is String or desired.properties.orientation not in ["horizontal","vertical"]): return _invalid_attribute(desired,"orientation","requires horizontal or vertical")
	var signals: Dictionary = contracts[desired.type].signals
	if VisualStyle.marked(desired.type,"ESTRAGON_OPTION"):
		var identity = desired.properties.get("value","")
		if not identity is String or identity.is_empty(): return _invalid_attribute(desired,"value","Option requires a nonempty String identifier")
	if VisualStyle.marked(desired.type,"ESTRAGON_SELECT"):
		if desired.properties.has("value") and not desired.properties.value is String: return _invalid_attribute(desired,"value","Select requires String")
		if not _option_identities(desired,{},previous): return false
	if VisualStyle.marked(desired.type,"ESTRAGON_RADIO"):
		var identity = desired.properties.get("value","")
		if not identity is String or identity.is_empty(): return _invalid_attribute(desired,"value","Radio requires a nonempty String identifier")
	if VisualStyle.marked(desired.type,"ESTRAGON_RADIO_GROUP"):
		if desired.properties.has("value") and not desired.properties.value is String: return _invalid_attribute(desired,"value","RadioGroup requires String")
		if not _radio_identities(desired,{},previous): return false
	if StackContract.registered(desired.type):
		var policy: Dictionary = previous.properties.duplicate() if previous!=null and _compatible(desired,previous) else {}
		if previous!=null and previous.properties.has("direction") and not desired.properties.has("direction"): policy.direction=StackContract.initial(desired.type)
		policy.merge(_property_resets(desired,previous),true)
		policy.merge(desired.properties,true)
		var fixed := StackContract.preset(desired.type)
		var direction = policy.get("direction",StackContract.initial(desired.type))
		for key in ["direction","horizontal_align","vertical_align","align_content"]:
			var value = policy.get(key,direction if key=="direction" else ("stretch" if direction=="grid" and key in ["horizontal_align","vertical_align"] else "start"))
			var message := StackContract.error(key,value,str(direction),fixed,StackContract.grid_capable(desired.type))
			if not message.is_empty():
				validation_error = desired.location(key)+": "+message+"; previous tree retained"
				return false
	if VisualStyle.marked(desired.type,"ESTRAGON_SCROLL_2D"):
		if desired.properties.has("scrollbar_style"):
			var problem := preload("../node/internal/scrollbar_style.gd").error(desired.properties.scrollbar_style)
			if not problem.is_empty(): return _invalid_attribute(desired,"scrollbar_style",problem)
		if desired.properties.has("scroll_offset") and not preload("../node/internal/scroll_2d.gd").valid_offset(desired.properties.scroll_offset): return _invalid_attribute(desired,"scroll_offset","requires a finite nonnegative Vector2")
		for key in ["scroll_range","content_extent"]:
			if desired.properties.has(key): return _invalid_attribute(desired,key,"read-only scrolling measurement")
	if GridDefinition.marked(desired.type):
		var config := _grid_config(desired)
		var grid_active: bool = desired.properties.get("direction","grid")=="grid"
		if not grid_active:
			config.horizontal_align = "stretch"
			config.vertical_align = "stretch"
		var grid_matches := _matches(desired.children,previous.children if previous!=null and _compatible(desired,previous) else [])
		var placements: Array = []
		var grid_children: Array = []
		for child in desired.children:
			if child==null: continue
			if child.borrowed==null:
				for key in GridDefinition.PLACEMENT:
					if child.properties.has(key):
						child.placement[key] = child.properties[key]
						child.properties.erase(key)
						child.spread_properties.erase(key)
				var native: String = child.type if child.type is String else child.type.get_instance_base_type()
				if not ClassDB.is_parent_class(native,"Control") and not (ClassDB.is_parent_class(native,"Node2D") and (Length.registered(child.type,"width") or GridDefinition.component(child.type))):
					return _invalid_attribute(child,"area","Grid child requires a native 2D layout participant, Control or Gogo component")
			if child.borrowed!=null:
				var borrowed: Node = child.borrowed.get_ref()
				if not borrowed is Control and not (borrowed is Node2D and (Length.registered(borrowed.get_script(),"width") or GridDefinition.component(borrowed.get_script()))): return _invalid_attribute(child,"area","Grid borrowed child has no bounded 2D layout participant")
			var native: String = child.type if child.type is String else (child.borrowed.get_ref().get_class() if child.borrowed!=null else child.type.get_instance_base_type())
			if grid_active and ClassDB.is_parent_class(native,"Control"):
				var values := {}
				var old = grid_matches[desired.children.find(child)]
				var existing = child.borrowed.get_ref() if child.borrowed!=null else (old.node.get_ref() if old!=null else null)
				if existing!=null:
					for key in ["anchor_left","anchor_right","anchor_top","anchor_bottom","rotation","scale","pivot_offset","top_level"]: values[key] = existing.get(key) if key!="top_level" else existing.is_set_as_top_level()
				values.merge(child.properties,true)
				var message := GridDefinition.control_error(values)
				if not message.is_empty():
					var field := "area"
					for key in ["anchor_left","anchor_right","anchor_top","anchor_bottom","rotation","scale","pivot_offset","top_level"]:
						if child.properties.has(key): field = key
					return _invalid_attribute(child,field,message)
			if child.borrowed==null and not GeometryContract.marked(child.type) and GridDefinition.component(child.type):
				var old = grid_matches[desired.children.find(child)]
				var proxy = Hosts.find(old.node.get_ref()) if old!=null else null
				# A fresh opaque host has no compatible root yet. Its computation
				# validates actual flow participation before mounting that root.
				if proxy==null or proxy.model.position_owned==Vector3(1,1,0): continue
				var containing = proxy.parent_coordinator()
				if not proxy.participates() and (containing==null or not containing.is_grid_omitted(old.node.get_ref())): continue
			if GeometryContract.marked(child.type) and GeometryContract.detached(_geometry_values(child,grid_matches[desired.children.find(child)])):
				var problem := GeometryContract.error(_geometry_values(child,grid_matches[desired.children.find(child)]),child.placement)
				if not problem.is_empty(): return _invalid_attribute(child,problem.field,problem.error)
				continue
			placements.append(child.placement)
			grid_children.append(child)
		var parsed := GridDefinition.configuration(config,placements if grid_active else [])
		if parsed.has("error"):
			var origin = grid_children[parsed.item] if parsed.has("item") else desired
			var key: String = str(origin.placement.keys()[0]) if parsed.has("item") and not origin.placement.is_empty() else parsed.get("field","columns")
			return _invalid_attribute(origin,key,parsed.error)
	if GridDefinition.marked(desired.type) and not placement_scope and not GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"):
		var config := GridDefinition.configuration(_grid_config(desired),[])
		if not config.has("error"):
			for definition in GridDefinition.definitions(config):
				for axis in ["columns","rows"]:
					for track in definition[axis]:
						if track.get("application",false): return _invalid_attribute(desired,axis if definition==config else "responsive","application tracks require a containing Entry")
	if VisualStyle.rect_conflict(desired.type,desired.properties.keys()):
		validation_error = desired.location("fill")+": Rect fill and background_color conflict; previous tree retained"
		return false
	for key in desired.properties:
		var native: String = desired.type if desired.type is String else desired.type.get_instance_base_type()
		if not properties.has(key) or not NativeAttributes.writable(native,desired.type,str(key),properties[key]): return _invalid_attribute(desired,str(key),"unknown, read-only or reserved native property")
		var value = desired.properties[key]
		if Length.registered(desired.type,str(key)) and value is String and value.strip_edges().begins_with("@"):
			if not GeometryContract.marked(desired.type): return _invalid_attribute(desired,str(key),"application Lengths require a 2D participant")
			if not placement_scope and not GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"): return _invalid_attribute(desired,str(key),"application Lengths require a containing Entry")
		if VisualStyle.supported(desired.type) and key in VisualStyle.SURFACE:
			var message := VisualStyle.surface_error(key,value)
			if not message.is_empty(): return _invalid_attribute(desired,str(key),message)
		if key=="align_self" and StackContract.self_registered(desired.type):
			var message := StackContract.error(key,value,"")
			if not message.is_empty(): return _invalid_attribute(desired,str(key),message)
		if VisualStyle.property(str(key)) and VisualStyle.has_api(desired.type) and not VisualStyle.supported(desired.type):
			validation_error = desired.location(str(key))+": shared visual styling is unsupported on this participant; previous tree retained"
			return false
		if key=="grow" and Length.registered(desired.type,"width") and (not typeof(value) in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or value<0):
			validation_error = desired.location(str(key))+": grow requires a finite nonnegative weight; previous tree retained"
			return false
		if key=="fill" and VisualStyle.marked(desired.type,"ESTRAGON_RECT_STYLE"):
			if not value is Color or VisualStyle.parse_color(value).has("error"):
				validation_error = desired.location(str(key))+": Rect fill requires a finite native Color; previous tree retained"
				return false
		if VisualStyle.registered(desired.type,key):
			var parsed := VisualStyle.parse_color(value)
			if parsed.has("error"):
				validation_error = desired.location(str(key))+": invalid style '"+str(key)+"': "+parsed.error+"; previous tree retained"
				return false
		if Length.registered(desired.type,key):
			var parsed := Length.parse(value,Length.domain(key,desired.type))
			if parsed.has("error"):
				validation_error = desired.location(str(key))+": invalid length '"+str(key)+"': "+parsed.error+"; previous tree retained"
				return false
		var kind: int = properties[key].type
		if kind!=TYPE_NIL and typeof(value)!=kind and not (kind==TYPE_FLOAT and typeof(value)==TYPE_INT) and not (kind==TYPE_OBJECT and value==null) and not (kind in [TYPE_STRING,TYPE_STRING_NAME] and typeof(value) in [TYPE_STRING,TYPE_STRING_NAME]): return _invalid_attribute(desired,str(key),"incompatible native value type")
		if kind==TYPE_OBJECT and value!=null:
			var expected: String = str(properties[key].get("class_name",""))
			if ClassDB.class_exists(expected) and not value.is_class(expected): return _invalid_attribute(desired,str(key),"incompatible native Object class "+expected)
	for key in desired.bindings:
		if key!="value" or desired.properties.has(key) or not properties.has(key) or properties[key].type not in [TYPE_BOOL,TYPE_STRING,TYPE_FLOAT,TYPE_INT] or desired.bindings[key].kind!=properties[key].type or int(properties[key].usage)&PROPERTY_USAGE_READ_ONLY: return _invalid_attribute(desired,str(key),"invalid or conflicting controlled binding")
		var args: Array = signals.get("value_changed",{}).get("args",[])

		# 4.0 lacks signal argument type metadata. Compiler source proof and
		# native typed callback still apply; optional introspection cannot
		# reject a valid input on that engine.
		if args.size()!=2 or args.any(func(arg): return arg.type!=TYPE_NIL and arg.type!=properties[key].type): return false
	for key in desired.handlers:
		if not signals.has(key): return _invalid_attribute(desired,str(key),"unknown native signal")
		var message := _handler_error(desired.handlers[key],signals[key].get("args",[]).size())
		if not message.is_empty(): return _invalid_attribute(desired,str(key),message)
	var node: Node = previous.node.get_ref() if _compatible(desired,previous) else null
	if parent != null:
		var name := _effective_name(desired,previous)
		for existing in (parent._layout_children() if parent.has_method("_layout_children") else parent.get_children()):
			if str(existing.name)==name and (previous==null or existing!=previous.node.get_ref()): return _invalid_attribute(desired,"name","native sibling name conflict "+name)
	var known := {}
	if node != null:
		for child in previous.children:
			if child != null and child.node.get_ref()!=null: known[child.node.get_ref()] = true
	var child_linear := app_linear
	var child_app_valid := app_valid
	# Only a native 2D transform contributes to application-space placement.
	# Node3D rotation and scale are validated and applied as native Vector3s.
	if contracts[desired.type].canvas_transform:
		var rotation = _native_final(desired,previous,node,"rotation",0.0)
		var degrees = desired.properties.get("rotation_degrees")
		if degrees is float or degrees is int: rotation = deg_to_rad(degrees)
		var skew = _native_final(desired,previous,node,"skew",0.0)
		var scale_value = _native_final(desired,previous,node,"scale",Vector2.ONE)
		if (rotation is float or rotation is int) and scale_value is Vector2:
			var local := Transform2D(Vector2(cos(rotation),sin(rotation))*scale_value.x,Vector2(-sin(rotation+skew),cos(rotation+skew))*scale_value.y,Vector2.ZERO)
			if desired.properties.get("transform") is Transform2D: local=desired.properties.transform
			child_linear=app_linear*local
	if GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D"):
		child_app_valid=absf(child_linear.x.cross(child_linear.y))>0.000001
		child_linear=Transform2D.IDENTITY
	var names := {}
	var foreign_names: Variant = null
	var matches := _matches(desired.children,previous.children if node!=null else [])
	for index in range(desired.children.size()):
		var child = desired.children[index]
		if child == null or child.borrowed != null: continue
		var old = matches[index]
		if StackContract.registered(desired.type) and GeometryContract.marked(child.type):
			var direction: String=desired.properties.get("direction",StackContract.initial(desired.type))
			var allocation := GeometryContract.allocation(_geometry_values(child,old),direction)
			if not allocation.is_empty(): return _invalid_attribute(child,allocation.field,allocation.error)
		var child_scope := GeometryContract.marked(desired.type,"ESTRAGON_ENTRY_2D") or placement_scope and GeometryContract.marked(desired.type)
		if _retained_leaf_node(child,old)!=null:
			if Profile.is_enabled(): Profile.add("retained_leaf_preflights")
		elif not _preflight(child,old,null,contracts,child_scope,child_linear,child_app_valid): return false
		var name := _effective_name(child,old)
		if not name.is_empty():
			if names.has(name): return _invalid_attribute(child,"name","duplicate effective sibling name "+name)
			names[name] = true
			if node != null:
				# Read the current mount context once per parent and preflight.
				# Names and ownership can change independently of descriptions.
				if foreign_names==null:
					foreign_names = {}
					for existing in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
						if Profile.is_enabled(): Profile.add("preflight_sibling_checks")
						if not known.has(existing): foreign_names[str(existing.name)] = true
				if foreign_names.has(name): return false
	return true
func _free_managed(record: Mounted, rescue: Node = null) -> void:
	if record.borrowed != null: return
	for child in record.children:
		if child != null: _free_managed(child,rescue)
	var node = record.node.get_ref()
	if node == null:
		Hosts.clear_placement(record.id)
		state.get_ref().managed.erase(record.id)
		return
	for binding in record.bindings.values(): binding.disconnect_edit()
	record.bindings.clear()
	# Foreign descendants have no record. Move them outside the managed region
	# before removing its Nodes; never recursively free application-owned actors.
	var owner: Node = rescue if rescue != null else host.get_ref()
	var manager = state.get_ref()
	if manager != null and manager.records.has(node.get_instance_id()): manager.unmount(node,owner)
	for child in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
		if node.has_method("_composition_is_private") and node._composition_is_private(child): continue
		var persisted_owner: Node = child.owner
		child.get_parent().remove_child(child)
		if owner != null:
			owner.add_child(child)
			if persisted_owner != null and persisted_owner.is_ancestor_of(child): child.owner = persisted_owner
	var id: int = node.get_instance_id()
	Hosts.set_placement(node,{})
	# A desired property can carry the previous ID value from preflight.
	# Detach it now, but keep that snapshot valid until the queued render
	# can retarget its consumers. Other managed removals still free inline.
	var selected: Array = _id_slots.get(record.component_id,[])
	var owns_slot: bool = not selected.is_empty() and selected[1]==record.id
	if _committing_ids and owns_slot and _observable_ids.has(record.component_id):
		if node.get_parent()!=null: node.get_parent().remove_child(node)
		node.queue_free()
	else:
		var host_node = host.get_ref()
		if _committing_ids and owns_slot and host_node!=null: host_node.set(record.component_id,null)
		node.free()
	if manager != null: manager.managed.erase(id)
	frees += 1
	if Profile.is_enabled(): Profile.add("nodes_freed")
func dispose(remove_nodes: bool, rescue: Node = null) -> void:
	if disposed: return
	disposed = true
	suspend()
	if remove_nodes and mounted != null: _free_managed(mounted,rescue)
	_unindex(mounted)
	mounted = null

func _disconnect_bindings(record) -> void:
	if record==null: return
	for binding in record.bindings.values(): binding.disconnect_edit()
	for child in record.children: _disconnect_bindings(child)

func _clear_sources() -> void:
	var manager = state.get_ref()
	if manager==null: return
	for id in _source_ids: manager._source_occurrences.erase(id)
	_source_ids.clear()
	manager._source_generation += 1

func _publish_sources(record, manager) -> void:
	if record==null or record.borrowed!=null: return
	var node: Node = record.node.get_ref()
	if node==null: return
	if not record.authored_site.is_empty():
		var parent := Hosts.normal_parent(node)
		if parent!=null:
			manager._source_occurrences[record.id] = [record.node,host,parent.get_instance_id(),record.authored_site]
			_source_ids.append(record.id)
	for child in record.children: _publish_sources(child,manager)

func _projection_tree(record, projected: Dictionary, ordering: Dictionary) -> void:
	if record == null or record.borrowed != null: return
	var parent = record.node.get_ref()
	if parent == null: return
	var nodes: Array = []
	var has_borrowed := false
	for child in record.children:
		if child == null: continue
		var node = child.node.get_ref()
		if node == null: continue
		nodes.append(weakref(node))
		if child.borrowed != null:
			projected[node.get_instance_id()] = [node,parent]
			has_borrowed = true
		else: _projection_tree(child,projected,ordering)
	if has_borrowed: ordering[parent.get_instance_id()] = nodes

func _unindex(record) -> void:
	if record == null or record.borrowed != null: return
	state.get_ref().managed.erase(record.id)
	Hosts.clear_placement(record.id)
	for child in record.children: _unindex(child)

func _notified(key: String) -> void:
	for entry in cache_observers.get(key,[]): entry.invalidate()
	schedule()

func watch(source: Object, event: StringName, entry) -> void:
	var key := str(source.get_instance_id())+":"+str(event)
	if not cache_observers.has(key): cache_observers[key] = []
	if not cache_observers[key].has(entry): cache_observers[key].append(entry)
	if subscriptions.has(key): return
	var pair := [weakref(source),event]
	subscriptions[key] = pair
	_connect_observer(key,pair)

func _connect_observer(key: String, pair: Array) -> void:
	var source = pair[0].get_ref()
	if source==null: return
	var arity := 0
	for event in source.get_signal_list():
		if event.name==pair[1]: arity = event.args.size()
	var callback := Callable(self,"_notified").bind(key)
	if arity>0: callback = callback.unbind(arity)
	notification_callbacks[key] = callback
	if Profile.is_enabled(): Profile.add("subscription_connects")
	if source.connect(pair[1],callback)!=OK: push_error("Composition observation connection failed")

# Include retained opaque component output and foreign native children, while
# replacing only the old managed description region in the current transaction.
func _radio_native(node: Node, identities: Dictionary) -> bool:
	if not is_instance_valid(node): return false
	if node.has_method("_radio_group"): return true
	if node.has_method("_radio_owner"):
		if node.value.is_empty() or identities.has(node.value): return false
		identities[node.value] = true
	for child in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
		if not _radio_native(child,identities): return false
	return true
func _radio_context(desired, previous, parent: Node) -> bool:
	var group = parent
	while group!=null and not group.has_method("_radio_group"): group = group.get_parent()
	if group==null or VisualStyle.marked(desired.type,"ESTRAGON_RADIO_GROUP"): return true
	var old: Node = previous.node.get_ref() if previous!=null else null
	var identities := {}
	for option in group.options():
		if old!=null and (option==old or old.is_ancestor_of(option)): continue
		if option.value.is_empty() or identities.has(option.value): return _invalid_attribute(desired,"value","existing group has invalid Radio identifiers")
		identities[option.value] = true
	return _radio_desired(desired,previous,identities)
func _radio_desired(desired, previous, identities: Dictionary) -> bool:
	if desired==null: return true
	if desired.borrowed!=null: return _radio_native(desired.borrowed.get_ref(),identities)
	if VisualStyle.marked(desired.type,"ESTRAGON_RADIO_GROUP"): return true
	if VisualStyle.marked(desired.type,"ESTRAGON_RADIO"):
		var identity = desired.properties.get("value","")
		if not identity is String or identity.is_empty(): return _invalid_attribute(desired,"value","Radio requires a nonempty String identifier")
		if identities.has(identity): return _invalid_attribute(desired,"value","duplicate Radio identifier "+identity)
		identities[identity] = true
	return _radio_identities(desired,identities,previous)
func _radio_identities(desired, identities: Dictionary, previous = null) -> bool:
	var retained = previous if _compatible(desired,previous) else null
	var old_children: Array = retained.children if retained!=null else []
	var matches := _matches(desired.children,old_children)
	for index in range(desired.children.size()):
		if not _radio_desired(desired.children[index],matches[index],identities): return false
	if retained!=null:
		var node: Node = retained.node.get_ref()
		var known: Array = []
		for child in old_children:
			if child!=null: known.append(child.node.get_ref())
		for child in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
			if known.has(child) or node.has_method("_composition_is_private") and node._composition_is_private(child): continue
			if not _radio_native(child,identities): return _invalid_attribute(desired,"value","duplicate or empty retained native Radio identifier")
	return true

func _option_native(node: Node, identities: Dictionary) -> bool:
	if not is_instance_valid(node): return false
	if node.has_method("_select_options"): return true
	if node.has_method("_select_owner"):
		if node.value.is_empty() or identities.has(node.value): return false
		identities[node.value] = true
	for child in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
		if not _option_native(child,identities): return false
	return true
func _option_context(desired, previous, parent: Node) -> bool:
	var group = parent
	while group!=null and not group.has_method("_select_options"): group = group.get_parent()
	if group==null or VisualStyle.marked(desired.type,"ESTRAGON_SELECT"): return true
	var old: Node = previous.node.get_ref() if previous!=null else null
	var identities := {}
	for option in group._select_options():
		if old!=null and (option==old or old.is_ancestor_of(option)): continue
		if option.value.is_empty() or identities.has(option.value): return _invalid_attribute(desired,"value","existing group has invalid Option identifiers")
		identities[option.value] = true
	return _option_desired(desired,previous,identities)
func _option_desired(desired, previous, identities: Dictionary) -> bool:
	if desired==null: return true
	if desired.borrowed!=null: return _option_native(desired.borrowed.get_ref(),identities)
	if VisualStyle.marked(desired.type,"ESTRAGON_SELECT"): return true
	if VisualStyle.marked(desired.type,"ESTRAGON_OPTION"):
		var identity = desired.properties.get("value","")
		if not identity is String or identity.is_empty(): return _invalid_attribute(desired,"value","Option requires a nonempty String identifier")
		if identities.has(identity): return _invalid_attribute(desired,"value","duplicate Option identifier "+identity)
		identities[identity] = true
	return _option_identities(desired,identities,previous)
func _option_identities(desired, identities: Dictionary, previous = null) -> bool:
	var retained = previous if _compatible(desired,previous) else null
	var old_children: Array = retained.children if retained!=null else []
	var matches := _matches(desired.children,old_children)
	for index in range(desired.children.size()):
		if not _option_desired(desired.children[index],matches[index],identities): return false
	if retained!=null:
		var node: Node = retained.node.get_ref()
		var known: Array = []
		for child in old_children:
			if child!=null: known.append(child.node.get_ref())
		for child in (node._layout_children() if node.has_method("_layout_children") else node.get_children()):
			if known.has(child) or node.has_method("_composition_is_private") and node._composition_is_private(child): continue
			if not _option_native(child,identities): return _invalid_attribute(desired,"value","duplicate or empty retained native Option identifier")
	return true

func _numeric_config(desired, previous) -> Dictionary:
	var contract = preload("../node/internal/numeric_contract.gd")
	var values := contract.defaults(contract.integer(desired.type))
	if previous!=null and _compatible(desired,previous):
		for field in contract.FIELDS:
			if previous.properties.has(field): values[field] = previous.properties[field]
	values.merge(_property_resets(desired,previous),true)
	for field in contract.FIELDS:
		if desired.properties.has(field): values[field] = desired.properties[field]
		if desired.bindings.has(field): values[field] = desired.bindings[field].value
	return contract.configuration(values,contract.integer(desired.type),desired.properties.has("value") or desired.bindings.has("value"))

# Authored normalized preorder, independent of creation time/native names/order.
func _select_ids(record, selected: Dictionary) -> void:
	if record==null or record.borrowed!=null: return
	var node = record.node.get_ref()
	if node==null or not node.is_inside_tree() or _exiting_ids.has(record.id): return
	if not record.component_id.is_empty(): selected[record.component_id] = node
	for child in record.children: _select_ids(child,selected)

func _publish_ids() -> void:
	if _id_contract.is_empty() and _id_slots.is_empty(): return
	var selected := {}
	if active and not disposed: _select_ids(mounted,selected)
	var owner = host.get_ref()
	for name in _id_slots.keys():
		if not selected.has(name): _write_id(owner,name,null)
	for name in selected: _write_id(owner,name,selected[name])

func _write_id(owner, name: String, node: Node) -> void:
	var previous: Array = _id_slots.get(name,[])
	if not previous.is_empty() and node!=null and previous[1]==node.get_instance_id():
		if owner!=null and owner.get(name)!=node: owner.set(name,node)
		return
	if not previous.is_empty():
		var old = previous[0].get_ref()
		if old!=null and old.is_connected("tree_exiting",previous[2]): old.disconnect("tree_exiting",previous[2])
		_id_slots.erase(name)
	if node!=null:
		var id := node.get_instance_id()
		var callback := Callable(self,"_departing_id").bind(id)
		_id_slots[name] = [weakref(node),id,callback]
		node.connect("tree_exiting",callback)
	if owner!=null: owner.set(name,node)
	if _observable_ids.has(name) and not _pending_id_changes.has(name):
		_pending_id_changes[name] = previous

func _departing_id(id: int) -> void:
	if _committing_ids: return
	var node = instance_from_id(id)
	if node!=null and Hosts.in_presentation_move(node): return
	var needs_notification := _pending_id_changes.is_empty() and not _notifying_ids
	_exiting_ids[id] = true
	_publish_ids()
	_exiting_ids.erase(id)
	# SceneTree exits descendants before the owning host. Keep slots current
	# synchronously and deliver the final selection after the native exit.
	if needs_notification and not _pending_id_changes.is_empty(): _notify_id_changes.call_deferred()

func _notify_id_changes() -> void:
	if _notifying_ids: return
	_notifying_ids = true
	while not _pending_id_changes.is_empty():
		for name in _pending_id_changes.keys():
			var previous: Array = _pending_id_changes[name]
			_pending_id_changes.erase(name)
			var next: Array = _id_slots.get(name,[])
			var old_id: int = previous[1] if not previous.is_empty() else 0
			var new_id: int = next[1] if not next.is_empty() else 0
			var owner = host.get_ref()
			if old_id!=new_id and owner!=null:
				owner.emit_signal(name+"_changed",previous[0].get_ref() if old_id!=0 else null,next[0].get_ref() if new_id!=0 else null)
	_notifying_ids = false
