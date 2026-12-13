@tool
class_name Estragon2D
extends "box.gd"
const ESTRAGON_ENTRY_2D := true
## Explicit independent layout scope; does not assign native scene owner.
func _is_layout_entry() -> bool:
	return true

const Pointer = preload("internal/pointer_2d.gd")
const Focus = preload("internal/focus.tres")
var _pointer = Pointer.new(self)

func _get_pointer_router():
	return _pointer

func _enter_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	_pointer.start()
	super._enter_tree()
	Focus.add(self)

func _exit_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	Focus.remove(self)
	_pointer.stop()
	super._exit_tree()

func _input(event: InputEvent) -> void:
	super._input(event)
	if get_viewport().is_input_handled(): return
	if Focus.key(get_viewport(),event): get_viewport().set_input_as_handled()
	_pointer.before_gui(event)
func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or get_viewport().is_input_handled(): return
	var viewport := get_viewport()
	if event is InputEventKey and event.is_action_pressed("ui_cancel") and _pointer.has_capture():
		viewport.set_input_as_handled()
		_pointer.cancel()
		return
	if event is InputEventMouse and Focus.pointer_entry(viewport,event.position)!=self:
		if event is InputEventMouseMotion: _pointer.cancel()
		return
	if _pointer.input(event) and is_instance_valid(viewport): viewport.set_input_as_handled()
func _shortcut_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and Focus.native_key(get_viewport(),event): get_viewport().set_input_as_handled()
