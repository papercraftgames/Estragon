extends Node

signal target_changed(previous: Node3D, value: Node3D)
var target: Node3D = null:
    set(_gogo_incoming_target):
        if is_same(target, _gogo_incoming_target): return
        var _gogo_previous_target: Node3D = target
        target = _gogo_incoming_target
        target_changed.emit(null if typeof(_gogo_previous_target)==TYPE_OBJECT and not is_instance_valid(_gogo_previous_target) else _gogo_previous_target, _gogo_incoming_target)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"target_changed")
        return target

var _motion: Tween

func _enter_tree() -> void:
    target_changed.connect(_retarget)
    _retarget(null, target)

func _exit_tree() -> void:
    target_changed.disconnect(_retarget)
    _stop_motion()

func _retarget(_previous: Node3D, value: Node3D) -> void:
    _stop_motion()
    if value == null:
        return
    var origin := value.position.y
    _motion = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
    _motion.tween_property(value, "position:y", origin + 0.75, 0.65)
    _motion.tween_property(value, "position:y", origin, 0.65)

func _stop_motion() -> void:
    if _motion != null:
        _motion.kill()
        _motion = null

const _GOGO_RENDER_FUNCTIONS_e57bcdf3f456d14a = {
"ordinary": ["_enter_tree", "_exit_tree", "_retarget", "_stop_motion"],
"reactive": []
}
const _GOGO_BINDABLE_PROPERTIES_e57bcdf3f456d14a = {
"target": "Node3D"
}
