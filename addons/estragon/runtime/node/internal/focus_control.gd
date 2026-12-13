@tool
extends Control
## Transparent native keyboard/focus endpoint, never a layout or mouse owner.
const Focus = preload("focus.tres")
const Pointer = preload("pointer_2d.gd")
var held_key := 0
func _estragon_focus_host(): return get_parent()
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_entered.connect(_entered)
	focus_exited.connect(_exited)
	visibility_changed.connect(_visibility)
func _entered() -> void:
	var host = _estragon_focus_host()
	# Native focus_entered is still inside Godot's focus transition.
	# Synchronous release here can repeatedly reenter native focus acquisition.
	if not Focus.eligible(self): Focus.refresh()
	host._queue_style_redraw()
	host.focus_entered.emit()
func _exited() -> void:
	var host = _estragon_focus_host()
	if host == null: return
	var button: WeakRef = weakref(host)
	host._cancel_hold()
	if button.get_ref() == null: return
	host._queue_style_redraw()
	host.focus_exited.emit()
func _visibility() -> void:
	if not is_visible_in_tree(): cancel()
func cancel() -> void:
	var host = _estragon_focus_host()
	if host != null: host._cancel_hold()
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and mouse_filter!=Control.MOUSE_FILTER_IGNORE:
		var host = _estragon_focus_host()
		var router = host._router.get_ref() if host._router!=null else null
		if router==null: return
		var point: Vector2 = get_global_transform_with_canvas()*event.position
		var hovered = host if host._pointer_contains(point) and Pointer.inside_clips(host,point) else null
		if event is InputEventMouseMotion:
			accept_event()
			router.motion(hovered,point)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			accept_event()
			router.button_event(hovered,event.pressed,point)
		return
	if not event is InputEventKey: return
	if not Focus.eligible(self):
		release_focus()
		return
	var target = _estragon_focus_host()
	if target.has_method("_focus_key") and target._focus_key(event):
		accept_event()
		return
	if event.is_action("ui_cancel"):
		accept_event()
		cancel()
		return
	if not event.is_action("ui_accept"): return
	accept_event()
	var host = _estragon_focus_host()
	if event.echo: return
	if event.pressed:
		if host._hold == host.Hold.NONE and host._can_activate(host.Hold.KEYBOARD):
			held_key = event.keycode
			host._begin_hold(host.Hold.KEYBOARD)
	elif host._hold == host.Hold.KEYBOARD and held_key == event.keycode:
		host._finish_hold(true)
