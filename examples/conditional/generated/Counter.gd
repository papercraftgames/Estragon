
extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const Rect = preload("../../../addons/estragon/runtime/node/rect.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const Child = preload("res://examples/conditional/generated/Child.gd")
const Model = preload("res://examples/composition/generated/Model.gd")
signal count_changed(previous: int, value: int)
var count: int = 0:
    set(_gogo_incoming_count):
        if is_same(count, _gogo_incoming_count): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_count): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_count: int = count
        count = _gogo_incoming_count
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            count_changed.emit(_gogo_previous_count, _gogo_incoming_count)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"count_changed")
        return count

signal show_bonus_changed(previous: bool, value: bool)
var show_bonus: bool = false:
    set(_gogo_incoming_show_bonus):
        if is_same(show_bonus, _gogo_incoming_show_bonus): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_show_bonus): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_show_bonus: bool = show_bonus
        show_bonus = _gogo_incoming_show_bonus
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            show_bonus_changed.emit(_gogo_previous_show_bonus, _gogo_incoming_show_bonus)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"show_bonus_changed")
        return show_bonus

signal show_child_changed(previous: bool, value: bool)
var show_child: bool = true:
    set(_gogo_incoming_show_child):
        if is_same(show_child, _gogo_incoming_show_child): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_show_child): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_show_child: bool = show_child
        show_child = _gogo_incoming_show_child
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            show_child_changed.emit(_gogo_previous_show_child, _gogo_incoming_show_child)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"show_child_changed")
        return show_child

signal model_changed(previous: Model, value: Model)
var model: Model = Model.new():
    set(_gogo_incoming_model):
        if is_same(model, _gogo_incoming_model): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_model): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_model: Model = model
        model = _gogo_incoming_model
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            model_changed.emit(_gogo_previous_model, _gogo_incoming_model)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"model_changed")
        return model

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (Vector2(24,24)),
        (12.0),
        ("Count: %d" % count),
        (_GogoFactories_0._gogo_build_1((increment)) if count > 2 else _GogoFactories_0._gogo_build_2((model.title))),
        (_GogoFactories_0._gogo_build_3((4.0), ((_GogoFactories_0._gogo_build_4((model.width), (8.0)) if model.width < 160.0 else _GogoFactories_0._gogo_build_5((model.width), (8.0))) if count > 4 else _GogoFactories_0._gogo_build_6())) if show_bonus else null),
        (_GogoFactories_0._gogo_build_7((model)) if show_child else null),
        (increment),
        (toggle_bonus),
        (toggle_child)
    )
func increment() -> void:
    count += 1
func toggle_bonus() -> void:
    show_bonus = not show_bonus
func toggle_child() -> void:
    show_child = not show_child
func _ready() -> void:
    if OS.get_environment("ESTRAGON_CONDITIONAL_PROOF") == "1": write_proof.call_deferred()
func write_proof() -> void:
    for index in range(5): await get_tree().process_frame
    var file := FileAccess.open("res://.godot/conditional-play.json",FileAccess.WRITE)
    file.store_string(JSON.stringify({"count":count,"text":get_node("UI/Panel/Always").text}))

signal unobserved_changed(previous: int, value: int)
var unobserved: int = 0:
    set(_gogo_incoming_unobserved):
        if is_same(unobserved, _gogo_incoming_unobserved): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_unobserved): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_unobserved: int = unobserved
        unobserved = _gogo_incoming_unobserved
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            unobserved_changed.emit(_gogo_previous_unobserved, _gogo_incoming_unobserved)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"unobserved_changed")
        return unobserved

signal _gogo_data_changed

const _GOGO_DATA_SHAPE_931a37ec9eea88a3 = true

func to_data():
    return preload("../../../addons/estragon/runtime/data/state.tres").to_data(self)

const _GOGO_DATA_TYPES_931a37ec9eea88a3 = {"count": TYPE_INT,"show_bonus": TYPE_BOOL,"show_child": TYPE_BOOL,"unobserved": TYPE_INT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_931a37ec9eea88a3 = {
"ordinary": ["increment", "toggle_bonus", "toggle_child", "_ready", "write_proof"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_931a37ec9eea88a3 = {
"count": "int",
"model": "Model",
"show_bonus": "bool",
"show_child": "bool",
"unobserved": "int"
}

const _GogoProject_0 = preload("Child.gd")

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)
    if _gogo_what==NOTIFICATION_PREDELETE: preload("../../../addons/estragon/runtime/data/state.tres").prune()

const _GogoElement_931a37ec9eea88a3 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: Vector2,
        _gogo_value_1: Variant,
        _gogo_value_2: String,
        _gogo_value_3: Variant,
        _gogo_value_4: Variant,
        _gogo_value_5: Variant,
        _gogo_value_6: Callable,
        _gogo_value_7: Callable,
        _gogo_value_8: Callable
    ) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_2 := _GogoElement_931a37ec9eea88a3.new(Text, {"name": "Always", "text": _gogo_value_2}, {}, [], "examples/conditional/Counter.gogo:18:13", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_3 := _GogoElement_931a37ec9eea88a3.new(Text, {"name": "After", "text": "Stable sibling after optional slot"}, {}, [], "examples/conditional/Counter.gogo:23:13", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_931a37ec9eea88a3.new(_GogoImport_0, {"name": "Increment", "text": "+"}, {"pressed": _gogo_value_6}, [], "examples/conditional/Counter.gogo:25:13", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_931a37ec9eea88a3.new(_GogoImport_0, {"name": "Toggle", "text": "Toggle bonus"}, {"pressed": _gogo_value_7}, [], "examples/conditional/Counter.gogo:26:13", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_6 := _GogoElement_931a37ec9eea88a3.new(_GogoImport_0, {"name": "ToggleChild", "text": "Toggle nested component"}, {"pressed": _gogo_value_8}, [], "examples/conditional/Counter.gogo:27:13", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_1 := _GogoElement_931a37ec9eea88a3.new(VBox, {"name": "Panel", "width": "100%", "gap": _gogo_value_1}, {}, [_gogo_element_2, _gogo_value_3, _gogo_value_4, _gogo_element_3, _gogo_value_5, _gogo_element_4, _gogo_element_5, _gogo_element_6], "examples/conditional/Counter.gogo:17:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(Entry, {"direction": "row", "name": "UI", "position": _gogo_value_0, "width": "90vw"}, {}, [_gogo_element_1], "examples/conditional/Counter.gogo:16:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_1(_gogo_value_0: Callable) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(_GogoImport_0, {"name": "Action", "text": "Ready"}, {"pressed": _gogo_value_0}, [], "examples/conditional/Counter.gogo:19:14", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_2(_gogo_value_0: String) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(Text, {"name": "Prompt", "text": _gogo_value_0}, {}, [], "examples/conditional/Counter.gogo:19:90", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_3(_gogo_value_0: Variant, _gogo_value_1: Variant) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(VBox, {"name": "Bonus", "gap": _gogo_value_0}, {}, [_gogo_value_1], "examples/conditional/Counter.gogo:20:14", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_4(_gogo_value_0: Variant, _gogo_value_1: Variant) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(Rect, {"name": "Deep", "width": _gogo_value_0, "height": _gogo_value_1}, {}, [], "examples/conditional/Counter.gogo:21:19", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_5(_gogo_value_0: Variant, _gogo_value_1: Variant) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(Rect, {"name": "Wide", "width": _gogo_value_0, "height": _gogo_value_1}, {}, [], "examples/conditional/Counter.gogo:21:101", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_6() -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(Text, {"name": "Wait", "text": "Keep counting"}, {}, [], "examples/conditional/Counter.gogo:21:174", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_7(_gogo_value_0: _GogoProject_0.Model) -> _GogoElement_931a37ec9eea88a3:
        var _gogo_element_0 := _GogoElement_931a37ec9eea88a3.new(_GogoProject_0, {"name": "Nested", "model": _gogo_value_0}, {}, [], "examples/conditional/Counter.gogo:24:14", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
