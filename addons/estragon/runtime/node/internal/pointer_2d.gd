@tool
extends RefCounted
## Entry-scoped event routing/capture. Weak participants; no frame polling.
var _host: WeakRef
var _buttons: Array[WeakRef] = []
var _captured: WeakRef
var _window: Window
var _point := Vector2.ZERO
var _motion_sequence := 0
func _init(host: Node) -> void:
	_host = weakref(host)
func start() -> void:
	var host = _host.get_ref()
	_window = host.get_window()
	_window.focus_exited.connect(cancel)
func stop() -> void:
	cancel()
	if is_instance_valid(_window) and _window.focus_exited.is_connected(cancel): _window.focus_exited.disconnect(cancel)
	_window = null
	_buttons.clear()
func register_button(button: Node2D) -> void:
	for ref in _buttons:
		if ref.get_ref() == button: return
	_buttons.append(weakref(button))
func unregister_button(button: Node2D) -> void:
	for index in range(_buttons.size()-1,-1,-1):
		if _buttons[index].get_ref() == null or _buttons[index].get_ref() == button: _buttons.remove_at(index)
	if _captured != null and _captured.get_ref() == button: cancel()
func cancel() -> void:
	var held = _captured.get_ref() if _captured != null else null
	_captured = null
	for ref in _buttons:
		var button = ref.get_ref()
		if button != null and button != held: button._set_pointer_state(false,false)
	if held != null:
		held._set_pointer_state(false,false)
		held._finish_hold(false)
func cancel_button(button: Node2D) -> void:
	if _captured != null and _captured.get_ref() == button:
		cancel()
	else:
		button._set_pointer_state(false,false)
func has_capture() -> bool:
	return _captured!=null and _captured.get_ref()!=null
func before_gui(event: InputEvent) -> void:
	if not has_capture(): return
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cancel_if_capture.call_deferred(_captured)
	elif event is InputEventMouseMotion:
		# If native GUI intercepts the motion, the previous hover is no longer
		# authoritative. Normal unhandled or presented routing advances the token.
		_motion_sequence += 1
		_check_motion.call_deferred(_captured,_motion_sequence)
func _cancel_if_capture(capture: WeakRef) -> void:
	if _captured == capture: cancel()
func _check_motion(capture: WeakRef, sequence: int) -> void:
	if _motion_sequence == sequence: _cancel_if_capture(capture)
static func canvas_z(button: CanvasItem) -> int:
	var result: int = button.z_index
	var parent := button.get_parent()
	while not button.is_set_as_top_level() and button.z_as_relative and parent is CanvasItem:
		result += parent.z_index
		button = parent
		parent = button.get_parent()
	return result
func _layer(item: CanvasItem) -> int:
	var parent := item.get_parent()
	while parent!=null and not parent is Viewport:
		if parent is CanvasLayer: return parent.layer
		parent = parent.get_parent()
	return 0
func above(item: CanvasItem, other: CanvasItem) -> bool:
	if _layer(item)!=_layer(other): return _layer(item)>_layer(other)
	if canvas_z(item)!=canvas_z(other): return canvas_z(item)>canvas_z(other)
	return item.is_greater_than(other)
static func inside_clips(item: CanvasItem, position: Vector2, exclude_bars: bool = true) -> bool:
	var parent := item.get_parent()
	while parent!=null:
		if parent.is_queued_for_deletion(): return false
		if exclude_bars and parent.has_method("_content_pointer_allowed") and not parent._content_pointer_allowed(position): return false
		if parent is Control and parent.clip_contents:
			var point: Vector2 = parent.get_global_transform_with_canvas().affine_inverse()*position
			if not Rect2(Vector2.ZERO,parent.size).has_point(point): return false
		parent = parent.get_parent()
	return true

func pick(position: Vector2):
	var found
	for ref in _buttons:
		var button = ref.get_ref()
		if button == null or button.is_queued_for_deletion() or not button.is_inside_tree() or not button.is_visible_in_tree() or not button.can_process() or not button._pointer_contains(position) or not inside_clips(button,position): continue
		if found == null or above(button,found): found = button
	return found
func input(event: InputEvent) -> bool:
	if not event is InputEventMouse: return false
	var hovered = pick(event.position)
	if event is InputEventMouseMotion:
		return motion(hovered,event.position)
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return false
	return button_event(hovered,event.pressed,event.position)

func is_over(button: Node2D) -> bool:
	if not button.get_viewport_rect().has_point(_point): return false
	if is_instance_valid(button._focus_control) and button._focus_control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return button._pointer_contains(_point) and inside_clips(button,_point)
	return pick(_point) == button

func motion(hovered, point: Vector2) -> bool:
	_point = point
	_motion_sequence += 1
	var held = _captured.get_ref() if _captured!=null else null
	for ref in _buttons:
		var button = ref.get_ref()
		if button != null: button._set_pointer_state(button==hovered,button==held)
	return held!=null

func button_event(hovered, pressed: bool, point: Vector2) -> bool:
	_point = point
	var held = _captured.get_ref() if _captured!=null else null
	if pressed:
		var hit: bool = hovered != null
		if held == null and hovered != null and hovered._hold == hovered.Hold.NONE and hovered._can_activate(hovered.Hold.POINTER):
			var capture: WeakRef = weakref(hovered)
			_captured = capture
			hovered.grab_focus()
			if _captured == capture and capture.get_ref() != null and hovered._hold == hovered.Hold.NONE and hovered._can_activate(hovered.Hold.POINTER):
				hovered._set_pointer_state(true,true)
				hovered._begin_hold(hovered.Hold.POINTER)
			elif _captured == capture:
				cancel()
		return hit
	if held == null: return hovered != null
	_captured = null
	held._set_pointer_state(held==hovered,false)
	held._finish_hold(held==hovered)
	return true
