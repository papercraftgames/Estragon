@tool
class_name EstragonButton
extends "text.gd"
## Native pointer/drawing with a transparent native GUI keyboard endpoint.
signal pressed
signal button_down
signal button_up
signal focus_entered
signal focus_exited
const FocusControl = preload("internal/focus_control.gd")
const Focus = preload("internal/focus.tres")
enum Hold { NONE, POINTER, KEYBOARD }

class RepeatTimer extends Timer:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PAUSED:
			var button = get_parent()
			if button != null and button._hold != Hold.NONE and button._hold_repeats:
				button._cancel_hold()

@export var auto_repeat: bool = false:
	set(value):
		auto_repeat = value
		if not value:
			_hold_repeats = false
			_stop_repeat()
@export var repeat_delay: float = 0.4:
	set(value):
		if is_finite(value) and value > 0.0: repeat_delay = value
@export var repeat_interval: float = 0.08:
	set(value):
		if is_finite(value) and value > 0.0: repeat_interval = value
@export_enum("None", "Click", "All") var focus_mode: int = Control.FOCUS_ALL:
	set(value):
		if value<Control.FOCUS_NONE or value>Control.FOCUS_ALL: return
		focus_mode = value
		_sync_focus()
var _focus_control: Control
var _keyboard_held: bool:
	get: return _hold == Hold.KEYBOARD
var _hold := Hold.NONE
var _hold_revision := 0
var _hold_repeats := false
var _did_repeat := false
var _emitting_hold_signal := false
var _pending_button_up := false
var _repeat_timer: Timer
const ESTRAGON_BUTTON_STYLE := true
var hover_background_color: Variant = Color("#505050"):
	set(value):
		if is_same(hover_background_color,value) or not _visual_style.assign("hover_background_color",value): return
		hover_background_color = value
		_queue_style_redraw()
var pressed_background_color: Variant = Color("#252525"):
	set(value):
		if is_same(pressed_background_color,value) or not _visual_style.assign("pressed_background_color",value): return
		pressed_background_color = value
		_queue_style_redraw()
var disabled_background_color: Variant = Color("#303030"):
	set(value):
		if is_same(disabled_background_color,value) or not _visual_style.assign("disabled_background_color",value): return
		disabled_background_color = value
		_queue_style_redraw()
func _init() -> void:
	background_color = Color("#383838")
	padding = "auto"
func _default_padding() -> Vector4:
	return Vector4(14,8,14,8)
func _get_property_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = super._get_property_list()
	result.append_array(Length.properties(["hover_background_color","pressed_background_color","disabled_background_color"]))
	return result
@export var disabled: bool = false:
	set(value):
		if disabled == value: return
		disabled = value
		_queue_style_redraw()
		var button: WeakRef = weakref(self)
		_cancel_hold()
		if button.get_ref() != null: _sync_focus()
var _router: WeakRef
var _hovered: bool = false
var _held: bool = false
func _enter_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	super._enter_tree()
	if not Engine.is_editor_hint():
		_focus_control = FocusControl.new()
		_focus_control.name = "_EstragonFocus"
		add_child(_focus_control,false,Node.INTERNAL_MODE_BACK)
		layout_applied.connect(_sync_focus)
		get_window().focus_exited.connect(_cancel_hold)
		_sync_focus()
	_layout_scope_changed()
	visibility_changed.connect(_cancel_hold)
func _layout_scope_changed() -> void:
	if is_instance_valid(_focus_control):
		_focus_control.mouse_filter = Control.MOUSE_FILTER_PASS if PresentationHosts.is_presented(self) else Control.MOUSE_FILTER_IGNORE
	var entry = get_layout_root()
	var next = entry._get_pointer_router() if entry != null and entry.has_method("_get_pointer_router") else null
	var previous = _router.get_ref() if _router != null else null
	if previous == next: return
	_hold_revision += 1
	_router = null
	if next != null:
		_router = weakref(next)
		next.register_button(self)
	if previous != null:
		var keyboard := _hold == Hold.KEYBOARD
		previous.unregister_button(self)
		if keyboard: _finish_hold(false)
func _exit_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	_hold_revision += 1
	if is_instance_valid(_focus_control):
		get_window().focus_exited.disconnect(_cancel_hold)
		layout_applied.disconnect(_sync_focus)
		remove_child(_focus_control)
		_focus_control.free()
		_focus_control = null
	if _router != null and _router.get_ref() != null: _router.get_ref().unregister_button(self)
	_router = null
	if visibility_changed.is_connected(_cancel_hold): visibility_changed.disconnect(_cancel_hold)
	_hovered = false
	_held = false
	super._exit_tree()
	_finish_hold(false)
func _composition_is_private(child: Node) -> bool:
	return child==_focus_control or child==_repeat_timer or super._composition_is_private(child)
func _input_disabled() -> bool:
	return disabled
func _sync_focus(_size: Vector2 = Vector2.ZERO) -> void:
	var control := _focus_control
	if not is_instance_valid(control): return
	control.position = Vector2.ZERO
	control.size = layout_size
	control.focus_mode = Control.FOCUS_NONE if _input_disabled() else focus_mode
	if is_instance_valid(control) and not Focus.eligible(control): control.release_focus()
func grab_focus() -> void:
	if is_instance_valid(_focus_control) and Focus.eligible(_focus_control): _focus_control.grab_focus()
func release_focus() -> void:
	if is_instance_valid(_focus_control): _focus_control.release_focus()
func has_focus() -> bool:
	return is_instance_valid(_focus_control) and _focus_control.has_focus()
func get_focus_control() -> Control:
	return _focus_control
func _cancel_hold() -> void:
	# Invalidate a pending release activation even when called from button_up.
	_hold_revision += 1
	var keyboard := _hold == Hold.KEYBOARD
	if _router != null and _router.get_ref() != null: _router.get_ref().cancel_button(self)
	else: _set_pointer_state(false,false)
	if keyboard: _finish_hold(false)

func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_DISABLED:
		_cancel_hold()

func _supports_auto_repeat() -> bool:
	return true

func _can_activate(source: Hold) -> bool:
	if not is_inside_tree() or is_queued_for_deletion() or not is_visible_in_tree() or not can_process() or _input_disabled():
		return false
	if source == Hold.KEYBOARD:
		return has_focus() and Focus.eligible(_focus_control)
	var router = _router.get_ref() if _router != null else null
	return router != null and router.is_over(self)

func _can_begin_hold(source: Hold) -> bool:
	return _hold == Hold.NONE and not _emitting_hold_signal and _can_activate(source)

func _begin_hold(source: Hold) -> void:
	_hold = source
	_hold_revision += 1
	var revision := _hold_revision
	_hold_repeats = auto_repeat and _supports_auto_repeat() and not get_tree().paused
	_did_repeat = false
	_queue_style_redraw()
	if not _emit_hold_signal(button_down) or _hold == Hold.NONE or _hold_revision != revision: return
	if not _can_activate(source) or _hold_repeats and get_tree().paused:
		_cancel_hold()
		return
	if source != Hold.POINTER or _hovered: _schedule_repeat(repeat_delay)

func _finish_hold(activate: bool) -> void:
	if _hold == Hold.NONE: return
	var source := _hold
	var revision := _hold_revision
	var should_activate := activate and not _did_repeat
	_hold = Hold.NONE
	_hold_repeats = false
	if source == Hold.KEYBOARD and is_instance_valid(_focus_control): _focus_control.held_key = 0
	_stop_repeat()
	_queue_style_redraw()
	# A callback can end the hold during down or pressed. Clear capture and
	# time immediately, then let all listeners receive the current signal
	# before any of them receive up. Native listener order can vary.
	if _emitting_hold_signal:
		_pending_button_up = true
		return
	if _emit_hold_signal(button_up) and should_activate and _hold_revision == revision and _can_activate(source):
		_emit_hold_signal(pressed)

func _emit_hold_signal(event: Signal) -> bool:
	var button: WeakRef = weakref(self)
	_emitting_hold_signal = true
	event.emit()
	if button.get_ref() == null: return false
	_emitting_hold_signal = false
	if _pending_button_up:
		_pending_button_up = false
		return _emit_hold_signal(button_up)
	return true

func _stop_repeat() -> void:
	if is_instance_valid(_repeat_timer): _repeat_timer.stop()

func _schedule_repeat(seconds: float) -> void:
	if not _hold_repeats: return
	if not is_instance_valid(_repeat_timer):
		_repeat_timer = RepeatTimer.new()
		_repeat_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
		_repeat_timer.one_shot = true
		_repeat_timer.timeout.connect(_repeat_timeout)
		add_child(_repeat_timer,false,Node.INTERNAL_MODE_BACK)
	_repeat_timer.start(seconds)

func _repeat_timeout() -> void:
	if _hold == Hold.NONE or not _hold_repeats: return
	if not _can_activate(_hold):
		_cancel_hold()
		return
	var revision := _hold_revision
	_did_repeat = true
	if not _emit_hold_signal(pressed) or _hold == Hold.NONE or _hold_revision != revision: return
	if _hold == Hold.POINTER and not _hovered: return
	if not _can_activate(_hold):
		_cancel_hold()
		return
	_schedule_repeat(repeat_interval)

func _set_pointer_state(hovered: bool, held: bool) -> void:
	if _hovered == hovered and _held == held: return
	var entered := not _hovered and hovered
	_hovered = hovered
	_held = held
	_queue_style_redraw()
	if _hold == Hold.POINTER:
		if not hovered or not held: _stop_repeat()
		elif entered: _schedule_repeat(repeat_delay)
func _pointer_contains(position_in_viewport: Vector2) -> bool:
	var transform := get_global_transform_with_canvas()
	# Transform2D.determinant() is absent from the 4.0 public API.
	if is_zero_approx(transform.x.cross(transform.y)): return false
	return Rect2(Vector2.ZERO,layout_size).has_point(transform.affine_inverse()*position_in_viewport)
func get_background_color() -> Color:
	if disabled: return _visual_style.colors.disabled_background_color
	if _held and _hovered or _keyboard_held: return _visual_style.colors.pressed_background_color
	return _visual_style.colors.hover_background_color if _hovered else super.get_background_color()
func get_label_origin() -> Vector2:
	var content := get_content_rect()
	var remaining := (content.size-_draw_label_size())*0.5
	return content.position+Vector2(maxf(0,remaining.x) if autowrap_mode==TextServer.AUTOWRAP_OFF and horizontal_alignment==HORIZONTAL_ALIGNMENT_LEFT else 0.0,maxf(0,remaining.y))
func _draw() -> void:
	if get_content_rect().size.x>0 and get_content_rect().size.y>0:
		_draw_label(get_label_origin(),Color(1,1,1,0.5) if disabled else Color.WHITE)
	if has_focus() and layout_size.x>4 and layout_size.y>4:
		draw_rect(Rect2(Vector2(2,2),layout_size-Vector2(4,4)),Color("#9cdcff"),false,2)
