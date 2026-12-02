extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const Rect = preload("../../../addons/estragon/runtime/node/rect.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const Model = preload("res://examples/composition/generated/Model.gd")
signal count_changed(previous: int, value: int)
var count: int = 0:
    set(_gogo_incoming_count):
        if is_same(count, _gogo_incoming_count): return
        var _gogo_previous_count: int = count
        count = _gogo_incoming_count
        count_changed.emit(_gogo_previous_count, _gogo_incoming_count)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"count_changed")
        return count

signal unused_changed(previous: int, value: int)
var unused: int = 0:
    set(_gogo_incoming_unused):
        if is_same(unused, _gogo_incoming_unused): return
        var _gogo_previous_unused: int = unused
        unused = _gogo_incoming_unused
        unused_changed.emit(_gogo_previous_unused, _gogo_incoming_unused)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"unused_changed")
        return unused

signal model_changed(previous: Model, value: Model)
var model: Model = Model.new():
    set(_gogo_incoming_model):
        if is_same(model, _gogo_incoming_model): return
        var _gogo_previous_model: Model = model
        model = _gogo_incoming_model
        model_changed.emit(_gogo_previous_model, _gogo_incoming_model)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"model_changed")
        return model

func heading(title: String) -> String:
    return title
func build_view() -> Element:
    var caption: String = "Count: %d" % count
    return _GogoFactories_0._gogo_build_0(
        (Vector2(24,24)),
        (12.0),
        ((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/composition/Counter.gogo:936", heading, [model.title], func(): heading(model.title)) as String)),
        (Color(0.74,0.64,0.94)),
        (caption),
        (model.width + count * 10.0),
        (10.0),
        (Color(0.2,0.8,0.6)),
        (increment),
        (count == 0),
        (reset_count)
    )
func increment() -> void:
    count += 1
func reset_count() -> void:
    count = 0
func _ready() -> void:
    if OS.get_environment("ESTRAGON_COMPOSITION_PROOF") == "1": write_proof.call_deferred()
func write_proof() -> void:
    for index in range(5): await get_tree().process_frame
    var file := FileAccess.open("res://.godot/composition-play.json",FileAccess.WRITE)
    file.store_string(JSON.stringify({"count":count,"text":get_node("UI/Panel/Count").text}))

const _GOGO_DATA_TYPES_70451cf5811f7ff4 = {"count": TYPE_INT,"unused": TYPE_INT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_70451cf5811f7ff4 = {
"ordinary": ["heading", "increment", "reset_count", "_ready", "write_proof"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_70451cf5811f7ff4 = {
"count": "int",
"model": "Model",
"unused": "int"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_70451cf5811f7ff4 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: Vector2,
        _gogo_value_1: Variant,
        _gogo_value_2: String,
        _gogo_value_3: Color,
        _gogo_value_4: String,
        _gogo_value_5: Variant,
        _gogo_value_6: Variant,
        _gogo_value_7: Color,
        _gogo_value_8: Callable,
        _gogo_value_9: bool,
        _gogo_value_10: Callable
    ) -> _GogoElement_70451cf5811f7ff4:
        var _gogo_element_2 := _GogoElement_70451cf5811f7ff4.new(Text, {"name": "Title", "text": _gogo_value_2, "color": _gogo_value_3}, {}, [], "examples/composition/Counter.gogo:18:13", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_3 := _GogoElement_70451cf5811f7ff4.new(Text, {"name": "Count", "text": _gogo_value_4}, {}, [], "examples/composition/Counter.gogo:19:13", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_70451cf5811f7ff4.new(Rect, {"name": "Bar", "width": _gogo_value_5, "height": _gogo_value_6, "fill": _gogo_value_7}, {}, [], "examples/composition/Counter.gogo:20:13", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_70451cf5811f7ff4.new(_GogoImport_0, {"name": "Increment", "text": "+"}, {"pressed": _gogo_value_8}, [], "examples/composition/Counter.gogo:21:13", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_6 := _GogoElement_70451cf5811f7ff4.new(_GogoImport_0, {"name": "Reset", "text": "Reset", "disabled": _gogo_value_9}, {"pressed": _gogo_value_10}, [], "examples/composition/Counter.gogo:22:13", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_1 := _GogoElement_70451cf5811f7ff4.new(VBox, {"name": "Panel", "width": "100%", "gap": _gogo_value_1}, {}, [_gogo_element_2, _gogo_element_3, _gogo_element_4, _gogo_element_5, _gogo_element_6], "examples/composition/Counter.gogo:17:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_0 := _GogoElement_70451cf5811f7ff4.new(Entry, {"direction": "row", "name": "UI", "position": _gogo_value_0, "width": "90vw"}, {}, [_gogo_element_1], "examples/composition/Counter.gogo:16:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
