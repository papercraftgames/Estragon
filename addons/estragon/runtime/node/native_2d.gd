@tool
class_name EstragonNative2D
extends "component_2d.gd"
## C1 bounded native visual participant; allocation never stretches geometry.
const Bounds = preload("internal/native_bounds.gd")
@export var observe_native: bool = false:
	set(value):
		observe_native = value
		if bounds != null: bounds.invalidate()
var bounds = Bounds.new(self, 2)

func _enter_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	bounds.start()
	super._enter_tree()

func _exit_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	bounds.stop()
	super._exit_tree()

func invalidate_native() -> void:
	bounds.invalidate()

func _measure_native() -> Vector2:
	var natural: Vector3 = bounds.extent if bounds != null else Vector3.ZERO
	return Vector2(natural.x,natural.y)

func apply_layout_position(offset: Vector3) -> void:
	var value: Vector3 = offset - bounds.origin
	position = Vector2(value.x, value.y)

func apply_layout_size(size: Vector3) -> void:
	# Preserve bounds-aware placement through the inherited native size/redraw hook.
	super.apply_layout_size(size)

func get_native_bounds() -> Rect2:
	return Rect2(Vector2(bounds.origin.x, bounds.origin.y), Vector2(bounds.extent.x, bounds.extent.y))

func get_native_bounds_status() -> Error:
	return bounds.status
