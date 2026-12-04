@tool
extends RefCounted
const Profile = preload("../../composition/profile.tres")
## Native event/lifetime adapter shared by both spatial branches. No layout math.
const Core = preload("layout_core.gd")
const CompositionHosts = preload("composition_hosts.tres")
const META := "_estragon_b2_coordinator"
enum Mode { PROOF, PARTICIPANT, ENTRY, COMPOSITION, CONTROL }
var control_adapter
var managed_root: WeakRef
var _mode: int
var model := Core.new()
var active: bool = false
var flush_count: int = 0
var _host: WeakRef
var _dimension: int
var _queued: bool = false
var _viewport: Viewport
var _root_offset := Vector3.ZERO
var _placing := false
# Keep omitted children in the model so all recipes retain the same placement
# indices. Native visibility suppresses drawing and GUI input for the subtree.
var _omitted_children := {}
var _updating_omissions := false
var context_owner: WeakRef
var geometry_source := ""
var _last_context: Array = []
var _last_geometry: Array = []
var _placement_error := ""
var _presentation_error := ""
var _presentation_pending := false

func _init(host: Node, dimension: int, mode: int = Mode.PROOF) -> void:
	_mode = mode
	_host = weakref(host)
	_dimension = dimension
	model.dimension_budget_enabled = dimension==2
	model.application_root = dimension==2 and mode==Mode.ENTRY
	if _mode == Mode.PROOF: host.set_meta(META, weakref(self))
	model.invalidated.connect(_invalidated)
	model.placed.connect(_place)
	model.arranged.connect(_arranged)
	model.grid_omissions.connect(_set_grid_omissions)
	model.intrinsic_requested.connect(_measure_intrinsic)

func parent_coordinator():
	var host = _host.get_ref()
	if host == null or _mode == Mode.ENTRY: return null
	var projected = CompositionHosts.projected_parent(host)
	return participant(projected if projected != null else CompositionHosts.normal_parent(host))

func participant(node: Node, acquire_control := false):
	if node == null: return null
	if node is Control and CompositionHosts.control_exiting(node): return null
	var found
	if _mode == Mode.PROOF:
		if not node.has_meta(META): return null
		found = node.get_meta(META).get_ref()
	else:
		# Runtime references must never be serialized as Node metadata.
		found = node._get_layout_coordinator() if node.has_method("_get_layout_coordinator") else CompositionHosts.find(node)
		if found == null and acquire_control and _dimension == 2 and node is Control and node.is_inside_tree():
			found = get_script().new(node,2,Mode.CONTROL)
			CompositionHosts.add_control(node,found)
			found.start()
	return found if found != null and found.active and found._dimension == _dimension else null

func scope_root():
	if not active: return null
	var current = self
	while current != null:
		if current._mode == Mode.ENTRY: return current
		var parent = current.parent_coordinator()
		if current._mode == Mode.PROOF and parent == null: return current
		current = parent
	return null

func root_host() -> Node:
	var found = scope_root()
	return found._host.get_ref() if found != null else null

func start() -> void:
	active = true
	_last_context=[]
	_last_geometry=[]
	var host: Node = _host.get_ref()
	if _mode == Mode.CONTROL:
		control_adapter = preload("control_participant.gd").new(host,self)
		control_adapter.start()
		return
	# PackedScene restores metadata after construction. Refresh the proof-only
	# weak registry at entry; C1 resolves the live script field instead.
	if _mode == Mode.PROOF: host.set_meta(META, weakref(self))
	if _dimension==2 and host is Node2D: host.set_notify_transform(true)
	if _dimension==2 and host is CanvasItem: host.visibility_changed.connect(_visibility_changed)
	host.child_entered_tree.connect(_child_entered)
	host.child_exiting_tree.connect(_child_exiting)
	if host.has_signal("child_order_changed"): host.connect("child_order_changed", _sync)
	if _mode in [Mode.PROOF,Mode.ENTRY]:
		_viewport = host.get_viewport()
		_viewport.size_changed.connect(_viewport_changed)
	_sync()
	var parent = parent_coordinator()
	if parent != null: parent._sync()
	if _dimension==2 and _mode!=Mode.ENTRY and model.application_position!=Vector3.ZERO: CompositionHosts.add_application(self)
	_refresh_edge_basis()
	model.invalidate()

func stop() -> void:
	active = false
	for id in _omitted_children.keys(): _release_omission(id)
	CompositionHosts.remove_application(self)
	var host: Node = _host.get_ref()
	if _mode == Mode.CONTROL:
		if control_adapter != null: control_adapter.stop()
		model.set_children([])
		return
	if _dimension==2 and host is CanvasItem and host.visibility_changed.is_connected(_visibility_changed): host.visibility_changed.disconnect(_visibility_changed)
	if host.child_entered_tree.is_connected(_child_entered): host.child_entered_tree.disconnect(_child_entered)
	if host.child_exiting_tree.is_connected(_child_exiting): host.child_exiting_tree.disconnect(_child_exiting)
	if host.has_signal("child_order_changed") and host.is_connected("child_order_changed", _sync): host.disconnect("child_order_changed", _sync)
	if _viewport != null and _viewport.size_changed.is_connected(_viewport_changed): _viewport.size_changed.disconnect(_viewport_changed)
	_viewport = null
	model.set_children([])
	var parent = parent_coordinator()
	if parent != null: parent._sync()

func _visibility_changed() -> void:
	var parent = parent_coordinator()
	while parent!=null:
		parent._sync()
		if parent._mode!=Mode.COMPOSITION: break
		parent = parent.parent_coordinator()

func participates() -> bool:
	var host = _host.get_ref()
	if host==null or _dimension==2 and host is CanvasItem and not host.is_visible_in_tree(): return false
	if _mode==Mode.ENTRY: return false
	if _mode==Mode.CONTROL: return control_adapter.participates()
	if _mode==Mode.COMPOSITION:
		var root = managed_root.get_ref() if managed_root!=null else null
		var target = participant(root)
		return target!=null and target.participates()
	return true

func _child_entered(child: Node) -> void:
	if CompositionHosts.in_presentation_move(child): return
	if child is Control: CompositionHosts.enter_control(child)
	_sync()

func _child_exiting(child: Node) -> void:
	if CompositionHosts.in_presentation_move(child): return
	if child is Control: CompositionHosts.block_control(child)
	var logical: Node = CompositionHosts.logical_child(child)
	if logical!=null: _release_omission(logical.get_instance_id())
	_sync()

func order_moved() -> void:
	var parent = parent_coordinator()
	if parent != null: parent._sync()
	if _dimension==2 and active: CompositionHosts.presentation_changed(_host.get_ref())

func _logical_children(host: Node) -> Array:
	var children: Array = (host._layout_children() if host.has_method("_layout_children") else host.get_children()) if _mode != Mode.COMPOSITION else []
	if _mode == Mode.COMPOSITION and managed_root != null and managed_root.get_ref() != null: children.append(managed_root.get_ref())
	return CompositionHosts.children(host,children)

func _release_omission(id: int) -> void:
	var entry: Array = _omitted_children.get(id,[])
	if entry.is_empty(): return
	_omitted_children.erase(id)
	var child = entry[0].get_ref()
	if child==null: return
	var found = participant(child)
	if found!=null: found.model._arrange_dirty = true
	child.visible = entry[1]

func is_grid_omitted(child: Node) -> bool:
	return not _omitted_children.is_empty() and _omitted_children.has(child.get_instance_id())

func authored_visibility(child: CanvasItem) -> bool:
	var entry: Array = _omitted_children.get(child.get_instance_id(),[])
	return child.visible if entry.is_empty() else entry[1]

func set_omitted_visibility(child: CanvasItem, value: bool) -> bool:
	var entry: Array = _omitted_children.get(child.get_instance_id(),[])
	if entry.is_empty(): return false
	entry[1] = value
	return true

func _set_grid_omissions(areas: Dictionary) -> void:
	var host: Node = _host.get_ref()
	var retained := {}
	var changed := false
	_updating_omissions = true
	if not areas.is_empty():
		for child in _logical_children(host):
			if not child is CanvasItem or not areas.has(CompositionHosts.get_placement(child).get("area")): continue
			var id: int = child.get_instance_id()
			retained[id] = true
			if not _omitted_children.has(id):
				_omitted_children[id] = [weakref(child),child.visible]
				changed = true
			child.hide()
	for id in _omitted_children.keys():
		if retained.has(id): continue
		_release_omission(id)
		changed = true
	_updating_omissions = false
	# Visibility callbacks may fire during arrange. Reconcile participation only
	# after the core has finished walking its current child slots.
	if changed: _sync.call_deferred()

func grid_placements() -> Array:
	var values: Array = []
	for child in model.children:
		if model.participates(child): values.append(child.placement)
	return values

func _sync() -> void:
	if not active or _mode == Mode.CONTROL or _updating_omissions: return
	var values: Array = []
	var host: Node = _host.get_ref()
	var children := _logical_children(host)
	for id in _omitted_children.keys():
		if not children.has(_omitted_children[id][0].get_ref()): _release_omission(id)
	for child in children:
		# Native child-entered signals can precede internal-child bookkeeping.
		# Runtime GUI endpoints/decorations never become layout participants.
		if host.has_method("_composition_is_private") and host._composition_is_private(child): continue
		var omitted := is_grid_omitted(child)
		if omitted and child.visible:
			_updating_omissions = true
			set_omitted_visibility(child,true)
			child.hide()
			_updating_omissions = false
		if not omitted and _dimension==2 and child is CanvasItem and not child.is_visible_in_tree(): continue
		var found = participant(child,true)
		if found != null and found._mode != Mode.ENTRY:
			if not omitted and _dimension==2 and not found.participates(): continue
			found.model.set_placement(CompositionHosts.get_placement(child))
			values.append(found.model)
	var participation_changed := model.children != values
	var error := model.set_children(values)
	if error != OK: push_error("Estragon layout model ownership: " + error_string(error))
	if participation_changed and _mode==Mode.COMPOSITION:
		var parent = parent_coordinator()
		if parent!=null: parent._sync()

func _measure_intrinsic(content_width: float) -> void:
	var host = _host.get_ref()
	if host == null or not host.has_method("_measure_constrained_native"): return
	var extent: Vector2 = host._measure_constrained_native(content_width)
	model.intrinsic = Vector3(extent.x,extent.y,0)

func changed() -> void:
	var host = _host.get_ref()
	if host == null: return
	if host.has_method("_layout_options"):
		var options: Dictionary = host._layout_options()
		var dependent: bool = options.get("width_dependent",false)
		if model.width_dependent != dependent:
			model.width_dependent = dependent
			model.invalidate()
		model.set_scroll_axes(options.get("scroll_axes",Vector2.ZERO) if _dimension==2 else Vector2.ZERO)
		model.set_strategy(options.get("strategy","stack") if _dimension==2 else "stack",options.get("align_content","start"),options.get("grid",{}))
		model.set_policy(options.get("alignment",["start","start","start"]))
		model.set_align_self(host.align_self if _dimension==2 and "align_self" in host else "auto")
		if "_visual_style" in host:
			var style_axes:=Vector3.ZERO
			for spec in host._visual_style.radii.values():
				if spec.get("application",false) and spec.unit=="%": style_axes=Vector3(1,1,0)
			model.set_application_styles(style_axes)
		if "lengths" in host:
			for property in host._get_property_list():
				if not property.name in Core.Length.VisualStyle.RADII and not Core.Length.domain(property.name).is_empty() and not host.lengths.specs.has(property.name): host.lengths.assign(property.name,host.get(property.name),Core.Length.domain(property.name,host.get_script()))
			model.set_lengths(host.lengths.specs,host.grow,host.stretch,host.pixels_per_unit if _dimension==3 else 1.0,options.axis,host._default_padding() if host.has_method("_default_padding") else Vector4.ZERO)
		model.configure(host.requested_extent(),model.gap,host.center,options.axis,options.fill,options.intrinsic,model.padding if "lengths" in host else options.get("padding",Vector4.ZERO),model.margin if "lengths" in host else options.get("margin",Vector4.ZERO))
	else: model.configure(host.requested_extent(), host.gap, host.center)
	if active:
		_refresh_edge_basis()
		_sync()

func _viewport_changed() -> void:
	var host = _host.get_ref()
	if host == null or parent_coordinator() != null: return
	model.invalidate()

func _invalidated() -> void:
	if Profile.is_enabled(): Profile.add("layout_invalidations")
	if not active or _queued or parent_coordinator() != null or _mode in [Mode.PARTICIPANT,Mode.COMPOSITION,Mode.CONTROL]: return
	_queued = true
	call_deferred("_flush")

func _flush() -> void:
	_queued = false
	if not active or parent_coordinator() != null or _mode in [Mode.PARTICIPANT,Mode.COMPOSITION,Mode.CONTROL]: return
	var host = _host.get_ref()
	if host == null or host.is_queued_for_deletion(): return
	if not model.is_layout_dirty():
		CompositionHosts.refresh_positions(self)
		CompositionHosts.refresh_application_positions(self)
		return
	flush_count += 1
	if Profile.is_enabled(): Profile.add("layout_flushes")
	var visible := _viewport.get_visible_rect().size if _viewport!=null else Vector2.ZERO
	# An independent 2D Entry has a native containing rectangle even without
	# an Estragon parent. Use the visible logical viewport for every eligible
	# root percentage, including insets/gap/offsets; child preparation remains
	# exclusively the core's immediate-content responsibility. No 3D Z inference.
	var reference := Vector3(visible.x,visible.y,-1) if _mode==Mode.ENTRY and _dimension==2 else Vector3(-1,-1,-1)
	if model.application_root: model.set_application(reference,Vector3(-1,-1,-1))
	model.prepare(reference,visible)
	var available: Vector3 = model.measure()
	model.arrange(available)
	if host is Node2D:
		host.position += Vector2(model.length_offset.x-_root_offset.x,model.length_offset.y-_root_offset.y)
	elif host is Node3D: host.position += model.length_offset-_root_offset
	_root_offset = model.length_offset
	CompositionHosts.refresh_positions(self)
	CompositionHosts.refresh_application_positions(self)

func _frame() -> CanvasItem:
	var node: Node = _host.get_ref()
	var projected: Node = CompositionHosts.projected_parent(node)
	return projected if projected is CanvasItem else CompositionHosts.normal_parent(node) as CanvasItem

func _edge_transform_error(affine: Transform2D) -> String:
	if model.pair_owned*model.application_position!=Vector3.ZERO and absf(affine.x.cross(affine.y))<0.000001: return "singular containing transform"
	for axis in range(2):
		if model.pair_owned[axis]>0 and model.application_position[axis]>0 and (affine[axis][axis]<=0.000001 or absf(affine[axis][1-axis])>0.000001 or absf(affine[1-axis][axis])>0.000001): return "paired application edges require a positive axis-aligned containing basis"
	return ""
func _refresh_edge_basis() -> void:
	if _dimension!=2 or model.pair_owned*model.application_position==Vector3.ZERO or not active: return
	var root=root_host()
	var frame=_frame()
	if not root is Node2D or frame==null: return
	var transform: Transform2D=root.get_global_transform_with_canvas()
	if absf(transform.x.cross(transform.y))<0.000001: return
	var affine: Transform2D=transform.affine_inverse()*frame.get_global_transform_with_canvas()
	if not _edge_transform_error(affine).is_empty() or solve_application(affine,Vector2.ZERO,Vector2(model.application_position.x,model.application_position.y)).has("error"): return
	var basis:=Vector2(affine.x.x,affine.y.y)
	if model.application_basis==basis and _placement_error.is_empty(): return
	model.application_basis=basis
	model.invalidate()

func _context() -> Array:
	var frame = _frame()
	var root = root_host()
	var node = _host.get_ref()
	return [frame.get_global_transform_with_canvas() if frame!=null else Transform2D.IDENTITY,root.get_global_transform_with_canvas() if root is CanvasItem else Transform2D.IDENTITY,node.get_parent().get_global_transform_with_canvas() if node.get_parent() is CanvasItem else Transform2D.IDENTITY,node.is_set_as_top_level() if node is Node2D else false]

func transform_changed() -> void:
	if not active or _dimension!=2: return
	var node = _host.get_ref()
	# Consume the native dirty transform even for our own placement. Otherwise
	# Godot coalesces later ancestor changes behind that unread notification.
	if node is CanvasItem: node.get_global_transform()
	if _placing: return
	if model.application_position==Vector3.ZERO and CompositionHosts.projected_parent(node)==null and context_owner==null: return
	if _last_context==_context(): return
	_refresh_edge_basis()
	if context_owner!=null and context_owner.get_ref()!=null:
		_last_context=_context()
		context_owner.get_ref().schedule()
	var root = scope_root()
	if root!=null: root._invalidated()

func _can_escape() -> bool:
	var parent = parent_coordinator()
	return _dimension==2 and _mode!=Mode.ENTRY and model.application_position!=Vector3.ZERO and parent!=null and parent._mode!=Mode.COMPOSITION

func _place(offset: Vector3) -> void:
	if _mode==Mode.CONTROL:
		control_adapter.place(offset)
		return
	var host = _host.get_ref()
	if host==null: return
	var point := Vector2(offset.x,offset.y)
	var parent = parent_coordinator()
	var forwarded: bool = parent!=null and parent._mode==Mode.COMPOSITION
	_last_context = _context() if _dimension==2 and host.is_inside_tree() else []
	if _dimension==2 and model.position_owned!=Vector3.ZERO and _mode!=Mode.ENTRY and host.is_set_as_top_level():
		if _placement_error!="top_level": push_error("Estragon geometry: authored x/y conflict with top_level; previous native placement retained")
		_placement_error="top_level"
		return
	if _dimension==2 and model.application_position!=Vector3.ZERO and not forwarded:
		var root = root_host()
		var frame = _frame()
		var problem := ""
		var solved := {}
		if not root is Node2D or frame==null or root.get_viewport()!=host.get_viewport(): problem = "application coordinates require one containing 2D Entry/Viewport"
		elif absf(root.get_global_transform_with_canvas().x.cross(root.get_global_transform_with_canvas().y))<0.000001: problem = "singular application transform"
		else:
			var affine: Transform2D = root.get_global_transform_with_canvas().affine_inverse()*frame.get_global_transform_with_canvas()
			problem=_edge_transform_error(affine)
			if problem.is_empty():
				for axis in range(2):
					if model.end_owned[axis]>0 and model.pair_owned[axis]==0 and model.application_position[axis]>0: point[axis]=maxf(0,model.application_reference[axis])-model.edge_end[axis]-model.trailing(model.margin)[axis]-affine[axis][axis]*model.size[axis]
				solved = solve_application(affine,point,Vector2(model.application_position.x,model.application_position.y))
				problem = solved.get("error","")
		if not problem.is_empty():
			if _placement_error!=problem: push_error((geometry_source+": " if not geometry_source.is_empty() else "Estragon geometry: ")+problem+"; previous native placement retained")
			_placement_error=problem
			return
		_placement_error=""
		point=solved.point
	_placement_error=""
	_placing=true
	if host is Node2D and host.is_inside_tree() and (model.application_position!=Vector3.ZERO or CompositionHosts.logical_slot(host)!=host):
		CompositionHosts.refresh_presentation(self,_frame(),root_host(),_can_escape())
	if host.has_method("apply_layout_position"): host.apply_layout_position(Vector3(point.x,point.y,offset.z))
	elif _dimension==2: host.position=point
	else: host.position=offset
	var projected = CompositionHosts.projected_parent(host)
	if projected!=null:
		if host is Node2D and projected is Node2D: host.global_position=projected.to_global(host.position)
		elif host is Node3D and projected is Node3D: host.global_position=projected.to_global(host.position)
	if host is Node2D and CompositionHosts.logical_slot(host)!=host: _last_context = _context()
	_placing=false

static func solve_application(affine: Transform2D, target: Vector2, axes: Vector2) -> Dictionary:
	var point := target
	if absf(affine.x.cross(affine.y))<0.000001: return {"error":"singular containing transform"}
	if axes==Vector2.ONE: point=affine.affine_inverse()*target
	elif axes.x>0:
		if absf(affine.x.x)<0.000001: return {"error":"mixed application X/local Y has no unique affine solution"}
		point.x=(target.x-affine.origin.x-affine.y.x*target.y)/affine.x.x
	elif axes.y>0:
		if absf(affine.y.y)<0.000001: return {"error":"mixed local X/application Y has no unique affine solution"}
		point.y=(target.y-affine.origin.y-affine.x.y*target.x)/affine.y.y
	return {"point":point}

func _arranged(size: Vector3) -> void:
	if _dimension==2 and _mode!=Mode.ENTRY:
		var parent=parent_coordinator()
		if model.application_position!=Vector3.ZERO and parent!=null and parent._mode!=Mode.COMPOSITION: CompositionHosts.add_application(self)
		else: CompositionHosts.remove_application(self)
		var geometry := [model.position_owned,model.application_position,model.end_owned,model.pair_owned]
		if geometry!=_last_geometry: _place(model.offset)
		_last_geometry=geometry
	if _mode == Mode.CONTROL:
		control_adapter.arrange(size)
		return
	var host = _host.get_ref()
	if host != null and _mode != Mode.COMPOSITION:
		if model.application_position!=Vector3.ZERO:
			var root=root_host()
			var frame=_frame()
			if root is Node2D and model.pair_owned*model.application_position!=Vector3.ZERO and absf(root.get_global_transform_with_canvas().x.cross(root.get_global_transform_with_canvas().y))<=0.000001: return
			if root is Node2D and frame!=null and absf(root.get_global_transform_with_canvas().x.cross(root.get_global_transform_with_canvas().y))>0.000001:
				if not _edge_transform_error(root.get_global_transform_with_canvas().affine_inverse()*frame.get_global_transform_with_canvas()).is_empty(): return
		host.apply_layout_size(size)
