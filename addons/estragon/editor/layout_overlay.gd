@tool
extends RefCounted
## Display native layout from the edited scene. This overlay never owns nodes,
## positions, selection, input, or serialization.
const Component = preload("../runtime/node/component_2d.gd")
const OUTLINE := Color("#75e5bc")
var _plugin: EditorPlugin
var _selection: EditorSelection
var _target: WeakRef

func start(plugin: EditorPlugin, selection: EditorSelection) -> void:
	_plugin = plugin
	_selection = selection
	_selection.selection_changed.connect(refresh)
	_plugin.set_force_draw_over_forwarding_enabled()
	refresh()

func stop() -> void:
	if _selection != null and _selection.selection_changed.is_connected(refresh):
		_selection.selection_changed.disconnect(refresh)
	_disconnect()
	_plugin = null
	_selection = null

func _disconnect() -> void:
	var node = _target.get_ref() if _target != null else null
	_target = null
	if node == null: return
	node.layout_applied.disconnect(_layout_applied)
	node.visibility_changed.disconnect(_redraw)
	node.tree_exiting.disconnect(_target_exiting)

func refresh() -> void:
	if _plugin==null: return
	_disconnect()
	var selected := _selection.get_selected_nodes()
	var root := _plugin.get_editor_interface().get_edited_scene_root()
	if root != null and selected.size()==1:
		var node = selected[0]
		if node is Component and node.is_inside_tree() and node.get_viewport()==root.get_viewport() and (node==root or node.owner!=null and root.is_ancestor_of(node)):
			_target = weakref(node)
			node.layout_applied.connect(_layout_applied)
			node.visibility_changed.connect(_redraw)
			node.tree_exiting.connect(_target_exiting)
	_redraw()

func _target_exiting() -> void:
	_disconnect()
	refresh.call_deferred()

func _layout_applied(_size: Vector2) -> void:
	_redraw()

func _redraw() -> void:
	if _plugin != null: _plugin.update_overlays()

func geometry() -> Dictionary:
	var node = _target.get_ref() if _target != null else null
	if node==null or not node.is_visible_in_tree() or node.get_layout_root()==null: return {}
	var size: Vector2 = node.layout_size
	if size.x<=0 or size.y<=0: return {}
	# Godot applies the 2D editor camera through the viewport’s global
	# canvas transform, outside the item’s own canvas transform.
	var transform: Transform2D = node.get_viewport().get_global_canvas_transform()*node.get_global_transform_with_canvas()
	var corners := PackedVector2Array([
		transform.origin, transform*Vector2(size.x,0), transform*size,
		transform*Vector2(0,size.y), transform.origin,
	])
	var layout = node._get_layout_coordinator()
	var parent = layout.parent_coordinator()
	var managed: bool = parent!=null and parent.model.children.has(layout.model)
	return {"corners":corners,"size":size,"parent_layout":managed}

func draw(overlay: Control) -> void:
	var data := geometry()
	if data.is_empty(): return
	var corners: PackedVector2Array = data.corners
	overlay.draw_polyline(corners,Color(0,0,0,0.8),5.0,true)
	overlay.draw_polyline(corners,OUTLINE,2.0,true)
	var caption := "Layout bounds  %s × %s" % [str(snappedf(data.size.x,0.1)),str(snappedf(data.size.y,0.1))]
	if data.parent_layout: caption += "  ·  Parent layout"
	var font := overlay.get_theme_default_font()
	var font_size := overlay.get_theme_default_font_size()
	var extent := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)+Vector2(12,6)
	var origin := corners[0]+Vector2(0,-extent.y-4)
	var available := overlay.size-extent
	origin.x = clampf(origin.x,0,maxf(0,available.x))
	origin.y = clampf(origin.y,0,maxf(0,available.y))
	overlay.draw_rect(Rect2(origin,extent),Color("#152a26"))
	overlay.draw_string(font,origin+Vector2(6,3+font.get_ascent(font_size)),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,OUTLINE)
