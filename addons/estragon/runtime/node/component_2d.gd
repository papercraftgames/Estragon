@icon("internal/component_2d_icon.tres")
@tool
class_name EstragonComponent2D
extends Node2D
## Native C1 participant. Needs a contiguous same-dimensional chain to an entry.
signal layout_applied(size: Vector2)
signal _layout_children_changed
const Coordinator = preload("internal/coordinator.gd")
const ESTRAGON_LENGTHS := true
const ESTRAGON_GEOMETRY_2D := true
const GeometryContract=preload("internal/geometry_contract.gd")
var _geometry_commit := false
func _apply_geometry(values: Dictionary) -> void:
	_geometry_commit=true
	for key in GeometryContract.FIELDS:
		if values.has(key): set(key,values[key])
	_geometry_commit=false
	_changed()
func _allocation_allowed(key: String, value) -> bool:
	if _geometry_commit or not is_inside_tree() or _is_layout_entry(): return true
	var parent=layout.parent_coordinator()
	while parent!=null and parent._mode==Coordinator.Mode.COMPOSITION: parent=parent.parent_coordinator()
	if parent==null: return true
	var values={}
	for field in GeometryContract.FIELDS: values[field]=get(field)
	values[key]=value
	var direction: String="grid" if parent.model.strategy=="grid" else ("none" if parent.model.strategy=="none" else ("row" if parent.model.axis==0 else "column"))
	var problem:=GeometryContract.allocation(values,direction)
	if problem.is_empty(): return true
	push_error("Estragon geometry: "+problem.error)
	return false
func _assign_length(name: String, value, kind: String = "") -> bool:
	if name in GeometryContract.COORDINATES+["width","height"] and not _geometry_commit:
		var values={}
		for field in GeometryContract.FIELDS: values[field]=get(field)
		values[name]=value
		var problem:=GeometryContract.error(values,{},_is_layout_entry())
		if not problem.is_empty():
			push_error("Estragon geometry: "+problem.error)
			return false
		if not _allocation_allowed(name,value): return false
	if is_inside_tree() and not Engine.is_editor_hint() and not _is_layout_entry():
		if (name in GeometryContract.COORDINATES and not is_same(value,"auto")) or value is String and value.strip_edges().begins_with("@"):
			if layout.scope_root()==null or is_set_as_top_level():
				push_error("Estragon geometry: property "+name+" requires a compatible containing Entry/transform")
				return false
	return lengths.assign(name,value,kind)
const ESTRAGON_MINIMUMS_2D := true
const ESTRAGON_GAPS_2D := true
const ESTRAGON_SCROLL_2D := true
const PresentationHosts = preload("internal/composition_hosts.tres")
const Scroll = preload("internal/scroll_2d.gd")
const ScrollbarStyle = preload("internal/scrollbar_style.gd")
var scrollbar_size = 12:
	set(value):
		if is_same(scrollbar_size,value) or not _assign_length("scrollbar_size",value): return
		scrollbar_size = value
		_changed()
var vertical_scrollbar_width = "auto":
	set(value):
		if is_same(vertical_scrollbar_width,value) or not _assign_length("vertical_scrollbar_width",value): return
		vertical_scrollbar_width = value
		_changed()
var horizontal_scrollbar_height = "auto":
	set(value):
		if is_same(horizontal_scrollbar_height,value) or not _assign_length("horizontal_scrollbar_height",value): return
		horizontal_scrollbar_height = value
		_changed()
@export var scrollbar_style: Dictionary = {}:
	set(value):
		var problem := ScrollbarStyle.error(value)
		if not problem.is_empty():
			push_error("Estragon "+problem)
			return
		if scrollbar_style==value: return
		scrollbar_style = value.duplicate(true)
		if _scroll!=null: _scroll.refresh_style()
var _scroll
@export var clip_content: bool = false:
	set(value):
		if clip_content==value: return
		clip_content = value
		_clip_changed()
@export var horizontal_scroll: bool = false:
	set(value):
		if horizontal_scroll==value: return
		horizontal_scroll = value
		_scroll_changed()
@export var vertical_scroll: bool = false:
	set(value):
		if vertical_scroll==value: return
		vertical_scroll = value
		_scroll_changed()
@export var scroll_offset := Vector2.ZERO:
	set(value):
		if not Scroll.valid_offset(value):
			push_error("Estragon scrolling scroll_offset requires a finite nonnegative Vector2")
			return
		scroll_offset = value
		if _scroll!=null: _scroll.offset_changed()
		elif not horizontal_scroll and not vertical_scroll: scroll_offset = Vector2.ZERO
var scroll_range: Vector2:
	get: return _scroll_range
	set(_value): push_error("Estragon scrolling scroll_range is read-only")
var content_extent: Vector2:
	get: return _content_extent
	set(_value): push_error("Estragon scrolling content_extent is read-only")
var _scroll_range := Vector2.ZERO
var _content_extent := Vector2.ZERO

var row_gap: Variant = "auto":
	set(value):
		if is_same(row_gap,value) or not _assign_length("row_gap",value): return
		row_gap = value
		_changed()
var column_gap: Variant = "auto":
	set(value):
		if is_same(column_gap,value) or not _assign_length("column_gap",value): return
		column_gap = value
		_changed()
const ESTRAGON_ALIGN_SELF_2D := true
const AlignmentContract = preload("internal/stack_contract.gd")
const VisualStyle = preload("internal/visual_style_2d.gd")
var _visual_style = VisualStyle.new()
const Length = preload("internal/length.gd")
var lengths = Length.new()
const ESTRAGON_VISUAL_STYLE := true
@export var background_texture: Texture2D:
	set(value):
		if value==background_texture: return
		background_texture = value
		_visual_style.set_texture(value)
		_queue_style_redraw()
@export_enum("stretch", "tile") var background_texture_mode: String = "stretch":
	set(value):
		if value==background_texture_mode: return
		var message := VisualStyle.surface_error("background_texture_mode",value)
		if not message.is_empty():
			push_error("Estragon surface: "+message)
			return
		background_texture_mode = value
		_visual_style.set_texture_mode(value)
		_queue_style_redraw()
var corner_radius: Variant = 0.0:
	set(value):
		if is_same(corner_radius,value) or not _assign_radius("corner_radius",value): return
		corner_radius = value
		_queue_style_redraw()
var corner_radius_top_left: Variant = "auto":
	set(value):
		if is_same(corner_radius_top_left,value) or not _assign_radius("corner_radius_top_left",value): return
		corner_radius_top_left = value
		_queue_style_redraw()
var corner_radius_top_right: Variant = "auto":
	set(value):
		if is_same(corner_radius_top_right,value) or not _assign_radius("corner_radius_top_right",value): return
		corner_radius_top_right = value
		_queue_style_redraw()
var corner_radius_bottom_right: Variant = "auto":
	set(value):
		if is_same(corner_radius_bottom_right,value) or not _assign_radius("corner_radius_bottom_right",value): return
		corner_radius_bottom_right = value
		_queue_style_redraw()
var corner_radius_bottom_left: Variant = "auto":
	set(value):
		if is_same(corner_radius_bottom_left,value) or not _assign_radius("corner_radius_bottom_left",value): return
		corner_radius_bottom_left = value
		_queue_style_redraw()
func _assign_radius(name: String, value) -> bool:
	if value is String and value.strip_edges().begins_with("@") and is_inside_tree() and not Engine.is_editor_hint() and not _is_layout_entry() and layout.scope_root()==null:
		push_error("Estragon geometry: property "+name+" requires a containing Entry")
		return false
	var parsed := Length.parse(value,Length.domain(name))
	_visual_style.parse_count += 1
	if parsed.has("error"):
		push_error("Estragon surface '"+name+"': "+parsed.error)
		return false
	_visual_style.radii[name] = parsed
	_changed()
	_visual_style.sync_viewport()
	return true
var background_color: Variant = "transparent":
	set(value):
		if is_same(background_color,value) or not _style_supported() or not _visual_style.assign("background_color",value): return
		background_color = value
		_queue_style_redraw()
var border_color: Variant = "transparent":
	set(value):
		if is_same(border_color,value) or not _style_supported() or not _visual_style.assign("border_color",value): return
		border_color = value
		_queue_style_redraw()
var border_width: Variant = 0.0:
	set(value):
		if is_same(border_width,value) or not _style_supported() or not _assign_length("border_width",value): return
		border_width = value
		_changed()
		_queue_style_redraw()
var border_top_width: Variant = "auto":
	set(value):
		if is_same(border_top_width,value) or not _style_supported() or not _assign_length("border_top_width",value): return
		border_top_width = value
		_changed()
		_queue_style_redraw()
var border_right_width: Variant = "auto":
	set(value):
		if is_same(border_right_width,value) or not _style_supported() or not _assign_length("border_right_width",value): return
		border_right_width = value
		_changed()
		_queue_style_redraw()
var border_bottom_width: Variant = "auto":
	set(value):
		if is_same(border_bottom_width,value) or not _style_supported() or not _assign_length("border_bottom_width",value): return
		border_bottom_width = value
		_changed()
		_queue_style_redraw()
var border_left_width: Variant = "auto":
	set(value):
		if is_same(border_left_width,value) or not _style_supported() or not _assign_length("border_left_width",value): return
		border_left_width = value
		_changed()
		_queue_style_redraw()
var padding: Variant = 0.0:
	set(value):
		if is_same(padding,value) or not _assign_length("padding",value,Length.domain("padding",get_script())): return
		padding = value
		_changed()
var padding_top: Variant = "auto":
	set(value):
		if is_same(padding_top,value) or not _assign_length("padding_top",value): return
		padding_top = value
		_changed()
var padding_right: Variant = "auto":
	set(value):
		if is_same(padding_right,value) or not _assign_length("padding_right",value): return
		padding_right = value
		_changed()
var padding_bottom: Variant = "auto":
	set(value):
		if is_same(padding_bottom,value) or not _assign_length("padding_bottom",value): return
		padding_bottom = value
		_changed()
var padding_left: Variant = "auto":
	set(value):
		if is_same(padding_left,value) or not _assign_length("padding_left",value): return
		padding_left = value
		_changed()
var max_width: Variant = "auto":
	set(value):
		if is_same(max_width,value) or not _assign_length("max_width",value): return
		max_width = value
		_changed()
var max_height: Variant = "auto":
	set(value):
		if is_same(max_height,value) or not _assign_length("max_height",value): return
		max_height = value
		_changed()
var min_width: Variant = 0.0:
	set(value):
		if is_same(min_width,value) or not _assign_length("min_width",value): return
		min_width = value
		_changed()
var min_height: Variant = 0.0:
	set(value):
		if is_same(min_height,value) or not _assign_length("min_height",value): return
		min_height = value
		_changed()
var width: Variant = "auto":
	set(value):
		if is_same(width,value) or not _assign_length("width",value): return
		width = value
		_changed()
var height: Variant = "auto":
	set(value):
		if is_same(height,value) or not _assign_length("height",value): return
		height = value
		_changed()
var x: Variant = "auto":
	set(value):
		if is_same(x,value) or not _assign_length("x",value): return
		x = value
		_changed()
var y: Variant = "auto":
	set(value):
		if is_same(y,value) or not _assign_length("y",value): return
		y = value
		_changed()
var top: Variant = "auto":
	set(value):
		if is_same(top,value) or not _assign_length("top",value): return
		top=value
		_changed()
var right: Variant = "auto":
	set(value):
		if is_same(right,value) or not _assign_length("right",value): return
		right=value
		_changed()
var bottom: Variant = "auto":
	set(value):
		if is_same(bottom,value) or not _assign_length("bottom",value): return
		bottom=value
		_changed()
var left: Variant = "auto":
	set(value):
		if is_same(left,value) or not _assign_length("left",value): return
		left=value
		_changed()
var gap: Variant = 0.0:
	set(value):
		if is_same(gap,value) or not _assign_length("gap",value): return
		gap = value
		_changed()
var margin: Variant = 0.0:
	set(value):
		if is_same(margin,value) or not _assign_length("margin",value): return
		margin = value
		_changed()
var margin_top: Variant = "auto":
	set(value):
		if is_same(margin_top,value) or not _assign_length("margin_top",value): return
		margin_top = value
		_changed()
var margin_right: Variant = "auto":
	set(value):
		if is_same(margin_right,value) or not _assign_length("margin_right",value): return
		margin_right = value
		_changed()
var margin_bottom: Variant = "auto":
	set(value):
		if is_same(margin_bottom,value) or not _assign_length("margin_bottom",value): return
		margin_bottom = value
		_changed()
var margin_left: Variant = "auto":
	set(value):
		if is_same(margin_left,value) or not _assign_length("margin_left",value): return
		margin_left = value
		_changed()
@export var grow: float = 0.0:
	set(value):
		if not is_finite(value) or value<0 or value==grow or not _allocation_allowed("grow",value): return
		grow = value
		_changed()
@export_enum("Natural", "Stretch") var stretch: int = 0:
	set(value):
		if value not in [0,1] or value==stretch or not _allocation_allowed("stretch",value): return
		stretch = value
		_changed()
@export_enum("auto", "start", "center", "end", "stretch") var align_self: String = "auto":
	set(value):
		if value==align_self or not _allocation_allowed("align_self",value): return
		var message := AlignmentContract.error("align_self",value,"")
		if not message.is_empty():
			push_error("Estragon alignment: "+message)
			return
		align_self = value
		_changed()
@export var center: bool = false:
	set(value):
		if center == value: return
		center = value
		_changed()
var layout_size: Vector2:
	get: return _layout_size
var _layout_size := Vector2.ZERO
var layout = Coordinator.new(self, 2, Coordinator.Mode.ENTRY if _is_layout_entry() else Coordinator.Mode.PARTICIPANT)
func _get_property_list() -> Array[Dictionary]:
	var properties := Length.properties(["width","height","min_width","min_height","max_width","max_height","x","y","top","right","bottom","left","gap","padding","padding_top","padding_right","padding_bottom","padding_left","margin","margin_top","margin_right","margin_bottom","margin_left"])
	properties.append_array(Length.properties(["row_gap","column_gap"]))
	properties.append_array(Length.properties(Length.SCROLLBAR_SIZES))
	if VisualStyle.supported(get_script()): properties.append_array(Length.properties(["border_width","border_top_width","border_right_width","border_bottom_width","border_left_width","background_color","border_color"]))
	if VisualStyle.supported(get_script()): properties.append_array(Length.properties(VisualStyle.RADII))
	return properties
static func valid_length(value) -> bool:
	return Length.valid(value,"extent")

func set_extent(value: Vector2) -> Error:
	for axis in range(2):
		if not valid_length(value[axis]): return ERR_INVALID_PARAMETER
	width = value[0]
	height = value[1]
	return OK

func requested_extent() -> Vector3:
	return layout.model.requested

func _layout_axis() -> int:
	return 0

func _measure_native() -> Vector2:
	return Vector2.ZERO

func _default_padding() -> Vector4:
	return Vector4.ZERO

func _padding_insets() -> Vector4:
	layout.model.prepare(layout.model.parent_reference,layout.model.viewport_size,layout.model.dimension_reference)
	return layout.model.padding

func get_content_rect() -> Rect2:
	var insets: Vector4 = layout.model.padding+layout.model.border
	return Rect2(Vector2(insets.x,insets.y),Vector2(maxf(0,layout_size.x-insets.x-insets.z),maxf(0,layout_size.y-insets.y-insets.w)))

func _layout_options() -> Dictionary:
	var natural := _measure_native()
	return {"axis":_layout_axis(),"fill":Vector3.ZERO,"intrinsic":Vector3(natural.x,natural.y,0),"scroll_axes":Vector2(1 if horizontal_scroll else 0,1 if vertical_scroll else 0)}

func _is_layout_entry() -> bool:
	return false

func _scroll_changed() -> void:
	if _scroll==null and (horizontal_scroll or vertical_scroll): _scroll = Scroll.new(self)
	_changed()
	if _scroll!=null and is_inside_tree(): _scroll.start()
func _clip_changed() -> void:
	if _scroll==null and clip_content: _scroll = Scroll.new(self)
	if layout==null: return
	layout.model.clips_content = clip_content
	if _scroll!=null and is_inside_tree(): _scroll.start()
	# Only overflow observers need a refresh, not the existing layout slots.
	var coordinator = layout.parent_coordinator()
	while coordinator!=null:
		var node = coordinator._host.get_ref()
		if node!=null and "_scroll" in node and node._scroll!=null: node._scroll.refresh()
		coordinator = coordinator.parent_coordinator()
func _composition_child_parent() -> Node:
	return _scroll.child_parent() if _scroll!=null and is_instance_valid(_scroll.child_parent()) else self
func _composition_is_private(child: Node) -> bool:
	return _scroll!=null and _scroll.is_private(child)
func _layout_children() -> Array:
	var values: Array = []
	for child in (_scroll.children() if _scroll!=null else get_children()):
		var logical: Node = PresentationHosts.logical_child(child)
		if logical!=null and not values.has(logical): values.append(logical)
	return values
func get_layout_children() -> Array:
	return _layout_children()
func get_layout_child(child_name: StringName) -> Node:
	for child in _layout_children():
		if child.name==child_name: return child
	return null
func _content_pointer_allowed(point: Vector2) -> bool:
	return _scroll==null or _scroll.pointer_allowed(point)
func _input(event: InputEvent) -> void:
	if _scroll!=null: _scroll.input(event)

func _changed() -> void:
	if layout != null and not _geometry_commit: layout.changed()

func _notification(what: int) -> void:
	# 4.0 MOVED_IN_PARENT; newer engines use child_order_changed.
	if what == 12 and layout != null: layout.order_moved()
	if what == 2000 and layout!=null: layout.transform_changed()

func _enter_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	# Native draw signal precedes script _draw, so derived Box foreground hooks
	# cannot accidentally bypass the shared style. Legacy widget painters
	# explicitly opt out of S01 styles and remain untouched until S02.
	if VisualStyle.supported(get_script()) and not draw.is_connected(_paint_visual_style): draw.connect(_paint_visual_style)
	_visual_style.start(self)
	layout.model.clips_content = clip_content
	if _scroll==null and (clip_content or horizontal_scroll or vertical_scroll or get_node_or_null("_EstragonViewport")!=null): _scroll = Scroll.new(self)
	if _scroll!=null: _scroll.start()
	layout.changed()
	layout.start()
	_validate_geometry_context.call_deferred()

func _validate_geometry_context() -> void:
	if not is_inside_tree(): return
	var application: bool=false
	for spec in lengths.specs.values()+_visual_style.radii.values(): application=application or spec.get("application",false)
	application=application or layout.model.application_tracks
	if GeometryContract.owned({"x":x,"y":y,"left":left,"right":right,"top":top,"bottom":bottom})==Vector3.ZERO and not application: return
	var problem:=GeometryContract.context(self)
	if not problem.is_empty(): push_error("Estragon geometry: "+problem)

func _exit_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	_visual_style.stop()
	if _scroll!=null: _scroll.stop()
	if draw.is_connected(_paint_visual_style): draw.disconnect(_paint_visual_style)
	layout.stop()

func invalidate_layout() -> void:
	layout.model.invalidate()

func _get_layout_coordinator():
	return layout

func get_layout_root() -> Node:
	return layout.root_host()

func get_layout_stats() -> Dictionary:
	return {"measure": layout.model.measure_count, "arrange": layout.model.arrange_count, "flush": layout.flush_count, "active": get_layout_root() != null}

func apply_layout_position(offset: Vector3) -> void:
	var next := Vector2(offset.x,offset.y)
	if position!=next: position = next

func apply_layout_size(size: Vector3) -> void:
	var next := Vector2(size.x,size.y)
	var size_changed := next!=_layout_size
	_layout_size = next
	var surface_changed := _prepare_surface()
	if size_changed or surface_changed: _queue_style_redraw()
	_content_extent = layout.model.content_extent()
	# Explicit invalidation also restores a native position edited externally.
	if layout.parent_coordinator() != null: layout._place(layout.model.offset)
	if _scroll!=null: _scroll.refresh()
	layout_applied.emit(_layout_size)

func _margin_insets() -> Vector4:
	layout.model.prepare(layout.model.parent_reference,layout.model.viewport_size,layout.model.dimension_reference)
	return layout.model.margin

func _queue_style_redraw() -> void:
	if layout!=null: _prepare_surface()
	_visual_style.redraw_count += 1
	queue_redraw()
func _prepare_surface() -> bool:
	var resolved := Vector4.ZERO
	var viewport: Vector2 = get_viewport_rect().size if is_inside_tree() else layout.model.viewport_size
	for index in range(4):
		var spec: Dictionary = _visual_style.radii.get(VisualStyle.RADII[index+1],{"unit":"auto","value":0.0})
		if spec.unit=="auto": spec = _visual_style.radii.get("corner_radius",{"unit":"native","value":0.0})
		resolved[index] = Length.resolve(spec,minf(layout_size.x,layout_size.y),viewport,1.0,minf(layout.model.application_reference.x,layout.model.application_reference.y))
	return _visual_style.prepare(layout_size,layout.model.border,resolved)
func _paint_visual_style() -> void:
	_visual_style.paint(self,layout_size,layout.model.border,get_background_color())
func get_background_color() -> Color:
	return _visual_style.colors.background_color
func get_visual_style_stats() -> Dictionary:
	return {"parse":_visual_style.parse_count,"draw":_visual_style.draw_count,"commands":_visual_style.command_count,"redraw":_visual_style.redraw_count}

func _style_supported() -> bool:
	if VisualStyle.supported(get_script()): return true
	push_error("Estragon style: shared visual styling is unsupported on this participant")
	return false
