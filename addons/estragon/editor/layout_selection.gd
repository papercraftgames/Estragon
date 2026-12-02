@tool
extends RefCounted
## The stock canvas receives every event. Only an unclaimed stationary click
## in Select mode can select a scene-owned Estragon rectangle on release.
const Component = preload("../runtime/node/component_2d.gd")
var _editor: EditorInterface
var _viewport: WeakRef
var _tool: WeakRef
var _gesture := {}
var _serial := 0

func start(editor: EditorInterface) -> void:
	_editor = editor

func stop() -> void:
	var viewport = _viewport.get_ref() if _viewport!=null else null
	if viewport!=null: _unbind(viewport)
	_viewport = null
	_tool = null
	_editor = null
	_cancel()

func bind_viewport(viewport: Control) -> void:
	if _editor==null or _viewport!=null and _viewport.get_ref()==viewport: return
	var previous = _viewport.get_ref() if _viewport!=null else null
	if previous!=null: _unbind(previous)
	_viewport = weakref(viewport)
	_tool = null
	_cancel()
	var canvas := viewport.get_parent()
	while canvas!=null and canvas.get_class()!="CanvasItemEditor": canvas = canvas.get_parent()
	if canvas==null: return
	# These supported editor builds expose the stock Select button as a public
	# Button with a Shortcut. Fail closed if the stock control cannot be found.
	var matches: Array = []
	for button in canvas.find_children("*","Button",true,false):
		if not button.toggle_mode or button.shortcut==null: continue
		for event in button.shortcut.get_meta("original",[]):
			if event is InputEventKey and (event.keycode==KEY_Q or event.physical_keycode==KEY_Q) and not _modified(event):
				matches.append(button)
				break
	if matches.size()!=1: return
	_tool = weakref(matches[0])
	viewport.gui_input.connect(_input)
	viewport.mouse_exited.connect(_cancel)

func _unbind(viewport: Control) -> void:
	if viewport.gui_input.is_connected(_input): viewport.gui_input.disconnect(_input)
	if viewport.mouse_exited.is_connected(_cancel): viewport.mouse_exited.disconnect(_cancel)

func _cancel() -> void:
	_gesture.clear()
	_serial += 1

static func _modified(event: InputEventWithModifiers) -> bool:
	return event.shift_pressed or event.alt_pressed or event.ctrl_pressed or event.meta_pressed

func _select_tool() -> bool:
	var tool = _tool.get_ref() if _tool!=null else null
	return tool!=null and tool.is_visible_in_tree() and tool.button_pressed and not Input.is_physical_key_pressed(KEY_SPACE)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not _gesture.is_empty() and (event.position.distance_squared_to(_gesture.point)>9.0 or _modified(event)): _cancel()
		return
	if event is InputEventKey:
		_cancel()
		return
	if not event is InputEventMouseButton: return
	if event.button_index!=MOUSE_BUTTON_LEFT or event.double_click or _modified(event) or not _select_tool():
		_cancel()
		return
	var root := _editor.get_edited_scene_root()
	if event.pressed:
		_cancel()
		if root!=null:
			_gesture = {"point":event.position,"root":weakref(root),"canvas":root.get_viewport().get_global_canvas_transform()}
		return
	if _gesture.is_empty(): return
	var gesture := _gesture.duplicate()
	_cancel()
	if event.position.distance_squared_to(gesture.point)<=9.0: _complete.call_deferred(gesture,_serial)

func _complete(gesture: Dictionary, serial: int) -> void:
	if serial!=_serial or _editor==null or not _select_tool(): return
	var root := _editor.get_edited_scene_root()
	if root==null or gesture.root.get_ref()!=root or gesture.canvas!=root.get_viewport().get_global_canvas_transform(): return
	var selection := _editor.get_selection()
	if not selection.get_selected_nodes().is_empty(): return
	var canvas: Transform2D = gesture.canvas
	if is_zero_approx(canvas.x.cross(canvas.y)): return
	var point: Vector2 = canvas.affine_inverse()*gesture.point
	var hits: Array[Node2D] = []
	_collect(root,root,point,hits)
	if hits.is_empty(): return
	var best := hits[0]
	for candidate in hits:
		if _draws_above(candidate,best): best = candidate
	selection.add_node(best)
	_editor.edit_node(best)

static func _collect(node: Node, root: Node, point: Vector2, hits: Array[Node2D]) -> void:
	if node is Viewport or node is CanvasLayer: return
	if node is CanvasItem and (not node.is_visible_in_tree() or node.y_sort_enabled): return
	if node.has_meta("_edit_group_") or node.get_meta("_edit_lock_",false): return
	if node!=root and node.owner!=root and (node.owner==null or not root.is_editable_instance(node.owner)): return
	if node is Component and node.get_layout_root()!=null:
		var transform: Transform2D = node.get_global_transform_with_canvas()
		if not is_zero_approx(transform.x.cross(transform.y)) and Rect2(Vector2.ZERO,node.layout_size).has_point(transform.affine_inverse()*point) and _inside_scene_clips(node,point):
			hits.append(node)
	# Native mask geometry is opaque to GDScript. Let stock selection handle
	# masked branches. Estragon's scroll clipping uses a native Control rect.
	if node is CanvasItem and node.clip_children!=CanvasItem.CLIP_CHILDREN_DISABLED: return
	for child in node.get_children(true): _collect(child,root,point,hits)

static func _inside_scene_clips(node: CanvasItem, point: Vector2) -> bool:
	var parent := node.get_parent()
	# The edited scene lives inside a viewport embedded in editor UI. Those
	# outer Control clips are in editor coordinates and are handled by Godot.
	while parent!=null and not parent is Viewport:
		if parent is Control and parent.clip_contents:
			var transform: Transform2D = parent.get_global_transform_with_canvas()
			if is_zero_approx(transform.x.cross(transform.y)) or not Rect2(Vector2.ZERO,parent.size).has_point(transform.affine_inverse()*point): return false
		parent = parent.get_parent()
	return true

static func _draws_above(candidate: Node2D, other: Node2D) -> bool:
	if candidate==other: return false
	var first := _z(candidate)
	var second := _z(other)
	if first!=second: return first>second
	if other.is_ancestor_of(candidate): return not _behind_ancestor(candidate,other)
	if candidate.is_ancestor_of(other): return _behind_ancestor(other,candidate)
	return candidate.is_greater_than(other)

static func _z(node: CanvasItem) -> int:
	var z := node.z_index
	while node.z_as_relative and not node.is_set_as_top_level() and node.get_parent() is CanvasItem:
		node = node.get_parent()
		z += node.z_index
	return clampi(z,RenderingServer.CANVAS_ITEM_Z_MIN,RenderingServer.CANVAS_ITEM_Z_MAX)

static func _behind_ancestor(node: CanvasItem, ancestor: CanvasItem) -> bool:
	while node.get_parent() is CanvasItem:
		if node.is_set_as_top_level(): return false
		if node.get_parent()==ancestor: return node.show_behind_parent
		node = node.get_parent()
	return false
