@tool
extends Resource
## External weak lookup only. Never serialized onto authored Nodes/Resources.
var hosts: Dictionary = {}
# Strong bridge records, weak native hosts. Native exit/projection release owns
# teardown; no adapter lifetime or coordinator is stored on application Nodes.
var controls: Dictionary = {}
var exiting_controls: Dictionary = {}
func block_control(node: Control) -> void:
	var id := node.get_instance_id()
	if exiting_controls.has(id): return
	var reference: WeakRef = weakref(node)
	exiting_controls[id] = reference
	_unblock_control.call_deferred(id,reference)
func enter_control(node: Control) -> void:
	exiting_controls.erase(node.get_instance_id())
func control_exiting(node: Control) -> bool:
	var reference = exiting_controls.get(node.get_instance_id())
	return reference != null and reference.get_ref() == node
func _unblock_control(id: int, reference: WeakRef) -> void:
	if exiting_controls.get(id) != reference: return
	exiting_controls.erase(id)
	var node = reference.get_ref()
	if node != null and node.is_inside_tree():
		var parent = projected_parent(node)
		if parent == null: parent = node.get_parent()
		var layout = _coordinator(parent)
		if layout != null: layout._sync()
func add_control(node: Control, coordinator: RefCounted) -> void:
	controls[node.get_instance_id()] = coordinator
	add(node,coordinator)
func release_control(node: Control) -> void:
	var id := node.get_instance_id()
	var coordinator = controls.get(id)
	if coordinator == null: return
	coordinator.stop()
	remove(node,coordinator)
	controls.erase(id)
func find(node: Node):
	if node == null: return null
	var reference = hosts.get(node.get_instance_id())
	return reference.get_ref() if reference != null else null
func add(node: Node, coordinator: RefCounted) -> void:
	hosts[node.get_instance_id()] = weakref(coordinator)
func remove(node: Node, coordinator: RefCounted) -> void:
	if find(node) == coordinator: hosts.erase(node.get_instance_id())

# E08 borrowed scene references. All ownership/order bookkeeping lives here,
# never on authored objects. Native parents, owners and sibling order stay put.
var projections: Dictionary = {}
var orders: Dictionary = {}
var order_owners: Dictionary = {}
func projected_parent(node: Node) -> Node:
	var entry = projections.get(node.get_instance_id())
	return entry.parent.get_ref() if entry != null else null
func normal_parent(node: Node) -> Node:
	return logical_slot(node).get_parent()
func children(parent: Node, native_children: Array) -> Array:
	var result: Array = []
	for reference in orders.get(parent.get_instance_id(),[]):
		var node = reference.get_ref()
		if node != null:
			var logical = projected_parent(node)
			if logical == null or logical == parent: result.append(node)
	for child in native_children:
		var node := logical_child(child)
		if node==null: continue
		var logical = projected_parent(node)
		if not result.has(node) and (logical == null or logical == parent): result.append(node)
	return result
func _coordinator(node: Node):
	if node == null: return null
	return node._get_layout_coordinator() if node.has_method("_get_layout_coordinator") else find(node)
func _placement(node: Node, parent: Node):
	var coordinator = _coordinator(node)
	if coordinator == null or coordinator._mode == coordinator.Mode.ENTRY or coordinator.participant(parent) == null: return null
	return coordinator
func _same_projection(owner: RefCounted, next: Dictionary, next_orders: Dictionary) -> bool:
	var count := 0
	for id in projections:
		var item: Dictionary = projections[id]
		if item.claim.get_ref() != owner: continue
		count += 1
		if not next.has(id) or item.node.get_ref() != next[id][0] or item.parent.get_ref() != next[id][1] or item.native_parent.get_ref() != next[id][0].get_parent(): return false
	if count != next.size(): return false
	count = 0
	for id in order_owners:
		if order_owners[id].get_ref() != owner: continue
		count += 1
		if not next_orders.has(id) or orders[id].size() != next_orders[id].size(): return false
		for index in range(orders[id].size()):
			if orders[id][index].get_ref() != next_orders[id][index].get_ref(): return false
	return count == next_orders.size()
func replace_projection(owner: RefCounted, next: Dictionary, next_orders: Dictionary) -> void:
	if _same_projection(owner,next,next_orders):
		for item in next.values():
			var coordinator = _placement(item[0],item[1])
			if coordinator != null and coordinator.scope_root() != null: coordinator._place(coordinator.model.offset)
		return
	var affected: Array = []
	var refresh: Array = []
	# Detach changed model edges before adopting into another model. Core remains
	# the sole authority for one-parent/cycle validation and layout arithmetic.
	for id in projections:
		var item: Dictionary = projections[id]
		if item.claim.get_ref() != owner: continue
		for reference in [item.parent,item.native_parent]:
			var node = reference.get_ref()
			if node != null and not affected.has(node): affected.append(node)
	for id in next:
		var prior = projections.get(id)
		if prior != null and prior.parent.get_ref() != null and not affected.has(prior.parent.get_ref()): affected.append(prior.parent.get_ref())
		var item: Array = next[id]
		for node in [item[0].get_parent(),item[1]]:
			if node != null and not affected.has(node): affected.append(node)
	for node in affected:
		var coordinator = _coordinator(node)
		if coordinator != null and coordinator.active: coordinator.model.set_children([])
	for id in projections.keys():
		var item: Dictionary = projections[id]
		if item.claim.get_ref() != owner: continue
		var node = item.node.get_ref()
		if not next.has(id):
			projections.erase(id)
			if node != null:
				if node is Control: release_control(node)
				if node.get_parent() == item.native_parent.get_ref() and item.position != null: node.position = item.position
				refresh.append(node)
	for id in next:
		var node: Node = next[id][0]
		var parent: Node = next[id][1]
		if not projections.has(id) or projections[id].claim.get_ref() != owner:
			var coordinator = _placement(node,parent)
			projections[id] = {"node":weakref(node),"native_parent":weakref(node.get_parent()),"position":node.position if coordinator != null and (node is Node2D or node is Node3D) else null,"claim":weakref(owner),"parent":weakref(parent)}
		else:
			var item: Dictionary = projections[id]
			if _placement(node,parent) == null and item.position != null:
				if node.get_parent() == item.native_parent.get_ref(): node.position = item.position
				item.position = null
			elif _placement(node,parent) != null and item.position == null and (node is Node2D or node is Node3D): item.position = node.position
			item.parent = weakref(parent)
		refresh.append(node)
	for id in order_owners.keys():
		if order_owners[id].get_ref() == owner:
			orders.erase(id)
			order_owners.erase(id)
	for id in next_orders:
		orders[id] = next_orders[id]
		order_owners[id] = weakref(owner)
	for node in affected:
		var coordinator = _coordinator(node)
		if coordinator != null: coordinator._sync()
	for node in refresh: _refresh_scope(node)
func _refresh_scope(node: Node) -> void:
	if node.has_method("_layout_scope_changed"): node._layout_scope_changed()
	for child in node.get_children(): _refresh_scope(child)
func refresh_positions(root: RefCounted) -> void:
	# Called after event-driven arrange, never per frame. A logical ancestor may
	# move without changing this child's model offset, so refresh its translation.
	for item in projections.values():
		var node = item.node.get_ref()
		var coordinator = _coordinator(node)
		if coordinator != null and coordinator._mode != coordinator.Mode.ENTRY and coordinator.scope_root() == root: coordinator._place(coordinator.model.offset)

# Authored Grid placements are external weak records, never foreign properties.
var placements: Dictionary = {}
func set_placement(node: Node, value: Dictionary) -> void:
	var id := node.get_instance_id()
	if value.is_empty():
		clear_placement(id)
		return
	var entry: Array = placements.get(id,[])
	if entry.is_empty():
		var reference: WeakRef = weakref(node)
		var callback: Callable = _placement_exited.bind(id,reference)
		node.tree_exited.connect(callback)
		entry = [reference,{},callback]
	entry[1] = value.duplicate(true)
	placements[id] = entry
	var coordinator = _coordinator(node)
	if coordinator!=null: coordinator.model.set_placement(value)
func clear_placement(id: int) -> void:
	var entry: Array = placements.get(id,[])
	placements.erase(id)
	if entry.is_empty(): return
	var node = entry[0].get_ref()
	if node==null: return
	if node.tree_exited.is_connected(entry[2]): node.tree_exited.disconnect(entry[2])
	var coordinator = _coordinator(node)
	if coordinator!=null: coordinator.model.set_placement({})
func _placement_exited(id: int, reference: WeakRef) -> void:
	# Exit alone may be a reversible native remove/re-entry. Prune only after
	# native destruction, without retaining the Node or polling idle frames.
	_prune_placement.call_deferred(id,reference)
func _prune_placement(id: int, reference: WeakRef) -> void:
	var entry: Array = placements.get(id,[])
	if not entry.is_empty() and entry[0]==reference and reference.get_ref()==null: clear_placement(id)
func get_placement(node: Node) -> Dictionary:
	var entry: Array = placements.get(node.get_instance_id(),[])
	return entry[1] if not entry.is_empty() and entry[0].get_ref()==node else {}

# Weak placement subscriptions in the existing coordinator/registry. No polling.
var application_positions: Dictionary = {}
func add_application(coordinator: RefCounted) -> void:
	application_positions[coordinator.get_instance_id()]=weakref(coordinator)
func remove_application(coordinator: RefCounted) -> void:
	application_positions.erase(coordinator.get_instance_id())
func refresh_application_positions(root: RefCounted) -> void:
	for id in application_positions.keys():
		var coordinator=application_positions[id].get_ref()
		if coordinator==null or not coordinator.active: application_positions.erase(id)
		elif coordinator.scope_root()==root:
			coordinator._refresh_edge_basis()
			coordinator._place(coordinator.model.offset)

# Generated visual roots can change native attachment without changing their
# managed slot. Borrowed projections above retain their physical parentage.
const PresentationSlot = preload("presentation_slot.gd")
const Pointer = preload("pointer_2d.gd")
var managed: Dictionary = {}
var presentations: Dictionary = {}
var presentation_slots: Dictionary = {}
var presentation_groups: Dictionary = {}
var moving: Node
var _presentation_moves := 0
var _presentation_updates := 0

func presentation_work() -> Vector2i:
	return Vector2i(_presentation_moves,_presentation_updates)

func logical_slot(node: Node) -> Node:
	var item = presentations.get(node.get_instance_id())
	return item.slot if item!=null and is_instance_valid(item.slot) else node

func logical_child(node: Node) -> Node:
	var reference: WeakRef = presentation_slots.get(node.get_instance_id())
	return reference.get_ref() if reference != null else (null if node.get_script()==PresentationSlot else node)

func is_presented(node: Node) -> bool:
	var cursor := node
	while cursor!=null:
		var item: Dictionary = presentations.get(cursor.get_instance_id(),{})
		if not item.is_empty() and cursor.get_parent()==item.proxy: return true
		cursor = cursor.get_parent()
	return false

func in_presentation_move(node: Node) -> bool:
	return is_instance_valid(moving) and (moving==node or moving.is_ancestor_of(node))

func is_managed(node: Node) -> bool:
	var reference: WeakRef = managed.get(node.get_instance_id())
	return reference != null and reference.get_ref()==node

func _persistent_descendant(node: Node) -> bool:
	# A relocation is safe only for transient GGX output. A borrowed scene root
	# can be physically below a managed component without being its GGX child.
	if node.owner!=null or projected_parent(node)!=null: return true
	if node is CollisionObject2D or node is CanvasLayer or node is Viewport or node is Node3D: return true
	if node is CanvasItem and node.is_set_as_top_level(): return true
	var children: Array = node._layout_children() if node.has_method("_layout_children") else node.get_children()
	for slot in children:
		var child := logical_child(slot)
		if child!=null and (not is_managed(child) or _persistent_descendant(child)): return true
	return false

func _presentation_boundary(node: Node2D, frame: CanvasItem, entry: Node2D) -> Dictionary:
	var cursor: Node = frame
	var clips := false
	while cursor!=null and cursor!=entry:
		if cursor is Control:
			var container := cursor.get_parent()
			if container==null or not "_scroll" in container or container._scroll==null or cursor!=container._scroll._clip:
				return {"error":"application clip escape crosses a foreign Control boundary"}
			if container!=entry and cursor.clip_contents: clips = true
		elif not cursor is Node2D or cursor.is_set_as_top_level() or cursor.clip_children!=CanvasItem.CLIP_CHILDREN_DISABLED:
			return {"error":"application clip escape crosses an opaque canvas boundary"}
		cursor = cursor.get_parent()
	if cursor!=entry or entry.get_viewport()!=node.get_viewport():
		return {"error":"application clip escape requires one native Entry/Viewport"}
	if not clips: return {}
	if not is_managed(node) or _persistent_descendant(node):
		return {"error":"application clip escape requires a transient managed subtree; native scene parentage retained"}
	return {"entry":entry}

func refresh_presentation(coordinator, frame: CanvasItem, entry, can_escape: bool) -> void:
	var node: Node2D = coordinator._host.get_ref()
	var id := node.get_instance_id()
	var item: Dictionary = presentations.get(id,{})
	if not can_escape and item.is_empty(): return
	var boundary := {}
	if can_escape and frame!=null and entry is Node2D:
		boundary = _presentation_boundary(node,frame,entry)
	var problem: String = boundary.get("error","")
	if coordinator._presentation_error!=problem:
		if not problem.is_empty():
			push_warning((coordinator.geometry_source+": " if not coordinator.geometry_source.is_empty() else "Estragon geometry: ")+problem)
		coordinator._presentation_error = problem
	if item.is_empty() and not boundary.has("entry"): return
	# Arrange and scroll can call placement while Godot is entering children,
	# or while the core is visiting slots. Use the existing deferred boundary.
	var attachment_changed: bool = not item.is_empty() and boundary.has("entry") and (item.entry_id!=entry.get_instance_id() or presentation_groups[item.entry_id].host.get_parent()!=entry._composition_child_parent())
	if not coordinator._presentation_pending and ((not item.is_empty())!=boundary.has("entry") or attachment_changed):
		coordinator._presentation_pending = true
		_commit_presentation.call_deferred(weakref(coordinator))
	if not item.is_empty(): _update_presentation(item,frame)

func _commit_presentation(reference: WeakRef) -> void:
	var coordinator = reference.get_ref()
	if coordinator==null: return
	coordinator._presentation_pending = false
	var node: Node2D = coordinator._host.get_ref()
	if not coordinator.active or not is_instance_valid(node) or node.is_queued_for_deletion(): return
	var id := node.get_instance_id()
	var item: Dictionary = presentations.get(id,{})
	var frame: CanvasItem = coordinator._frame()
	var entry = coordinator.root_host()
	var boundary := _presentation_boundary(node,frame,entry) if coordinator._can_escape() and frame!=null and entry is Node2D else {}
	if boundary.has("entry") and not item.is_empty() and item.entry_id!=entry.get_instance_id():
		_restore(id)
		item = {}
	if boundary.has("entry") and item.is_empty(): _attach(coordinator,node,entry)
	elif not boundary.has("entry") and not item.is_empty(): _restore(id)
	elif boundary.has("entry"):
		var attachment: Node = entry._composition_child_parent()
		var group: Dictionary = presentation_groups[item.entry_id]
		if group.host.get_parent()!=attachment:
			_move(group.host,attachment,true)
			_order_presentations(entry)
	coordinator._place(coordinator.model.offset)

func _attach(coordinator, node: Node2D, entry: Node2D) -> void:
	var id := node.get_instance_id()
	var parent := node.get_parent()
	var slot := PresentationSlot.new()
	slot.layout = weakref(coordinator)
	slot.set_notify_transform(true)
	var entry_id := entry.get_instance_id()
	if not presentation_groups.has(entry_id):
		var layer := Node2D.new()
		entry._composition_child_parent().add_child(layer,false,Node.INTERNAL_MODE_BACK)
		presentation_groups[entry_id] = {"host":layer,"items":[]}
	var group: Dictionary = presentation_groups[entry_id]
	var proxy := Node2D.new()
	group.host.add_child(proxy)
	var item := {"node":weakref(node),"slot":slot,"slot_id":slot.get_instance_id(),"proxy":proxy,"entry":weakref(entry),"entry_id":entry_id}
	presentations[id] = item
	presentation_slots[slot.get_instance_id()] = weakref(node)
	group.items.append(item)
	moving = node
	parent.add_child(slot)
	parent.move_child(slot,node.get_index())
	slot.visibility_changed.connect(_presentation_visibility.bind(id))
	slot.tree_exiting.connect(_slot_exiting.bind(id))
	node.tree_exited.connect(_node_exited.bind(id))
	_update_presentation(item,parent)
	_move(node,proxy)
	moving = null
	_presentation_visibility(id)
	_refresh_scope(node)
	_order_presentations(entry)

func _move(node: Node2D, parent: Node, internal := false) -> void:
	var viewport := node.get_viewport()
	var focus := viewport.gui_get_focus_owner() if viewport!=null else null
	var restore_focus := focus!=null and node.is_ancestor_of(focus)
	var caret: int = focus.caret_column if restore_focus and focus is LineEdit else -1
	var selection := Vector2i(focus.get_selection_from_column(),focus.get_selection_to_column()) if caret>=0 and focus.has_selection() else Vector2i(-1,-1)
	var previous := moving
	if node.is_inside_tree() and parent.is_inside_tree(): moving = node
	if internal:
		node.get_parent().remove_child(node)
		parent.add_child(node,false,Node.INTERNAL_MODE_BACK)
	else: node.reparent(parent,false)
	moving = previous
	_presentation_moves += 1
	if restore_focus and is_instance_valid(focus) and focus.is_visible_in_tree() and focus.can_process():
		focus.grab_focus()
		if caret>=0:
			focus.caret_column = caret
			if selection.x>=0: focus.select(selection.x,selection.y)

func _restore(id: int) -> void:
	var item: Dictionary = presentations.get(id,{})
	if item.is_empty(): return
	var node = item.node.get_ref()
	var slot = item.slot
	if node!=null and is_instance_valid(slot) and slot.get_parent()!=null:
		var parent: Node = slot.get_parent()
		var index: int = slot.get_index()
		# Avoid showing the same layout child through both edges during reparent.
		_move(node,parent)
		if node.get_parent()==parent: parent.move_child(node,index)
	_release_presentation(id)
	if is_instance_valid(node) and node.is_inside_tree(): _refresh_scope(node)

func _release_presentation(id: int) -> void:
	var item: Dictionary = presentations.get(id,{})
	if item.is_empty(): return
	presentations.erase(id)
	var entry_id: int = item.entry_id
	var group: Dictionary = presentation_groups[entry_id]
	group.items.erase(item)
	if group.items.is_empty():
		presentation_groups.erase(entry_id)
		if is_instance_valid(group.host):
			group.host.hide()
			group.host.queue_free()
	var node = item.node.get_ref()
	if node != null and node.tree_exited.is_connected(_node_exited.bind(id)): node.tree_exited.disconnect(_node_exited.bind(id))
	presentation_slots.erase(item.slot_id)
	if is_instance_valid(item.slot): item.slot.queue_free()
	if is_instance_valid(item.proxy):
		item.proxy.hide()
		item.proxy.queue_free()

func _slot_exiting(id: int) -> void:
	var item: Dictionary = presentations.get(id,{})
	if item.is_empty(): return
	if is_instance_valid(item.proxy): item.proxy.hide()
	_slot_left.call_deferred(id)

func _slot_left(id: int) -> void:
	var item: Dictionary = presentations.get(id,{})
	if item.is_empty(): return
	if is_instance_valid(item.slot) and item.slot.is_inside_tree():
		_presentation_visibility(id)
	else: _restore(id)

func _node_exited(id: int) -> void:
	if not is_instance_valid(moving): _node_left.call_deferred(id)

func _node_left(id: int) -> void:
	var item: Dictionary = presentations.get(id,{})
	if item.is_empty(): return
	var node = item.node.get_ref()
	if node==null or node.get_parent()!=item.proxy: _release_presentation(id)

func _presentation_visibility(id: int) -> void:
	var item: Dictionary = presentations.get(id,{})
	if item.is_empty() or not is_instance_valid(item.proxy) or not is_instance_valid(item.slot): return
	item.proxy.visible = item.slot.is_visible_in_tree()
	var node = item.node.get_ref()
	var layout = _coordinator(node)
	if layout!=null: layout._visibility_changed()

func _update_presentation(item: Dictionary, frame: CanvasItem) -> void:
	var proxy = item.proxy
	if not is_instance_valid(proxy) or not is_instance_valid(frame): return
	var native := proxy.get_parent() as CanvasItem
	var basis := native.get_global_transform_with_canvas()
	if absf(basis.x.cross(basis.y))<0.000001: return
	var transform := basis.affine_inverse()*frame.get_global_transform_with_canvas()
	if proxy.transform!=transform:
		proxy.transform = transform
		_presentation_updates += 1
	var tint := Color.WHITE
	var z := Pointer.canvas_z(frame)-Pointer.canvas_z(native)
	var canvas := frame
	var shared: Array = []
	var ancestor := native
	while ancestor!=null:
		shared.append(ancestor)
		ancestor = ancestor.get_parent() as CanvasItem
	while canvas!=null and not shared.has(canvas):
		tint *= canvas.modulate
		canvas = canvas.get_parent() as CanvasItem
	var process_parent: Node = item.slot
	while process_parent!=null and process_parent.process_mode==Node.PROCESS_MODE_INHERIT:
		process_parent = process_parent.get_parent()
	proxy.process_mode = process_parent.process_mode if process_parent!=null else Node.PROCESS_MODE_INHERIT
	if proxy.modulate!=tint: proxy.modulate = tint
	z = clampi(z,-4096,4096)
	if proxy.z_index!=z:
		proxy.z_index = z
		var entry = item.entry.get_ref()
		if entry!=null: schedule_presentation_order(entry)

func _presentation_z(item: Dictionary) -> int:
	var node = item.node.get_ref()
	if node==null or not is_instance_valid(item.proxy): return 0
	return Pointer.canvas_z(node)

func _order_presentations(entry: Node) -> void:
	var group: Array = presentation_groups.get(entry.get_instance_id(),{}).get("items",[])
	group.sort_custom(func(a,b):
		if not is_instance_valid(a.slot) or not is_instance_valid(b.slot): return is_instance_valid(a.slot)
		var az := _presentation_z(a)
		var bz := _presentation_z(b)
		return az<bz if az!=bz else b.slot.is_greater_than(a.slot))
	var anchor: Node = null
	for index in range(group.size()-1,-1,-1):
		var current = group[index].proxy
		if not is_instance_valid(current): continue
		if anchor!=null and current.get_parent()==anchor.get_parent() and current.is_greater_than(anchor):
			current.get_parent().move_child(current,anchor.get_index())
		anchor = current

func restore_presentation(node: Node) -> void:
	_restore(node.get_instance_id())

var queued_presentation_orders := {}
func schedule_presentation_order(entry: Node) -> void:
	var id := entry.get_instance_id()
	if not presentation_groups.has(id) or queued_presentation_orders.has(id): return
	queued_presentation_orders[id] = true
	_flush_presentation_order.call_deferred(id,weakref(entry))

func _flush_presentation_order(id: int, reference: WeakRef) -> void:
	queued_presentation_orders.erase(id)
	var entry = reference.get_ref()
	if entry!=null: _order_presentations(entry)

func presentation_intercepts_scroll(scroller: Node2D, point: Vector2) -> bool:
	var entry: Node = scroller.get_layout_root()
	if entry==null: return false
	for item in presentation_groups.get(entry.get_instance_id(),{}).get("items",[]):
		var node = item.node.get_ref()
		if node==null or node==scroller or node.is_ancestor_of(scroller) or scroller.is_ancestor_of(node): continue
		if _presentation_wheel_hit(node,point): return true
	return false

func _presentation_wheel_hit(node: Node, point: Vector2) -> bool:
	if node is CanvasItem and (not node.is_visible_in_tree() or not node.can_process()): return false
	if node is Control and node.mouse_filter!=Control.MOUSE_FILTER_IGNORE and Pointer.inside_clips(node,point,false):
		var transform: Transform2D = node.get_global_transform_with_canvas()
		if absf(transform.x.cross(transform.y))>0.000001 and Rect2(Vector2.ZERO,node.size).has_point(transform.affine_inverse()*point): return true
	for child in node.get_children(true):
		if child is Viewport: continue
		if _presentation_wheel_hit(child,point): return true
	return false

func presentation_changed(node: Node) -> void:
	if presentation_groups.is_empty(): return
	var layout = _coordinator(node)
	if layout==null: return
	var root = layout.scope_root()
	if root==null: return
	root._invalidated()
	var entry = root._host.get_ref()
	if entry!=null: schedule_presentation_order(entry)
