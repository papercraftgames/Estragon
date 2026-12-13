extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const Toggle = preload("../../../addons/estragon/runtime/node/toggle.gd")
const NativeButton = preload("../../godot_button.gd")
const TextDelegate = preload("../TextDelegate.gd")
signal caption_changed(previous: String, value: String)
var caption: String = "Tab / Shift-Tab, Space / Enter, Escape":
    set(_gogo_incoming_caption):
        if is_same(caption, _gogo_incoming_caption): return
        var _gogo_previous_caption: String = caption
        caption = _gogo_incoming_caption
        caption_changed.emit(_gogo_previous_caption, _gogo_incoming_caption)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"caption_changed")
        return caption

signal show_first_changed(previous: bool, value: bool)
var show_first: bool = true:
    set(_gogo_incoming_show_first):
        if is_same(show_first, _gogo_incoming_show_first): return
        var _gogo_previous_show_first: bool = show_first
        show_first = _gogo_incoming_show_first
        show_first_changed.emit(_gogo_previous_show_first, _gogo_incoming_show_first)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"show_first_changed")
        return show_first

signal reversed_changed(previous: bool, value: bool)
var reversed: bool = false:
    set(_gogo_incoming_reversed):
        if is_same(reversed, _gogo_incoming_reversed): return
        var _gogo_previous_reversed: bool = reversed
        reversed = _gogo_incoming_reversed
        reversed_changed.emit(_gogo_previous_reversed, _gogo_incoming_reversed)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"reversed_changed")
        return reversed

signal selected_changed(previous: bool, value: bool)
var selected: bool = false:
    set(_gogo_incoming_selected):
        if is_same(selected, _gogo_incoming_selected): return
        var _gogo_previous_selected: bool = selected
        selected = _gogo_incoming_selected
        selected_changed.emit(_gogo_previous_selected, _gogo_incoming_selected)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"selected_changed")
        return selected

signal clicks_changed(previous: int, value: int)
var clicks: int = 0:
    set(_gogo_incoming_clicks):
        if is_same(clicks, _gogo_incoming_clicks): return
        var _gogo_previous_clicks: int = clicks
        clicks = _gogo_incoming_clicks
        clicks_changed.emit(_gogo_previous_clicks, _gogo_incoming_clicks)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"clicks_changed")
        return clicks

var native_clicks: int = 0
var hold_events: Array[String] = []
func clicked(): clicks += 1
func native_clicked(): native_clicks += 1
func hold_started(): hold_events.append("down")
func hold_ended(): hold_events.append("up")
func first() -> Element:
    return preload("../../../addons/estragon/runtime/composition/state.tres").in_slot("examples/focus/Focus.gogo:1045", "first", func(_gogo_mount_key): return _GogoFactories_0._gogo_build_0(
        ("Estragon Button: %d" % self.clicks),
        (0.25),
        (0.12),
        (self.hold_started),
        (self.hold_ended),
        (self.clicked)
    ))
func toggle() -> Element:
    return preload("../../../addons/estragon/runtime/composition/state.tres").in_slot("examples/focus/Focus.gogo:1313", "toggle", func(_gogo_mount_key): return _GogoFactories_0._gogo_build_1((preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root if _gogo_root != null else null, "selected", func(_gogo_source, _gogo_edit: bool): _gogo_source.selected = _gogo_edit, "self.selected", (self.selected) if self != null else null))))
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_2(
        (self.caption),
        (22),
        (([(preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/focus/Focus.gogo:1675", toggle, [], func(): toggle()) as Element),(preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/focus/Focus.gogo:1684", first, [], func(): first()) as Element)] if self.reversed else [(preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/focus/Focus.gogo:1716", first, [], func(): first()) as Element),(preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/focus/Focus.gogo:1724", toggle, [], func(): toggle()) as Element)]) if self.show_first else [(preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/focus/Focus.gogo:1760", toggle, [], func(): toggle()) as Element)]),
        (Vector2(300,44)),
        (native_clicked),
        (18),
        (_GogoFactories_0._gogo_build_3(self, (Vector3(0, self.clicks * 10, 0)), (BoxMesh.new())) if self.show_first else null)
    )

const _GOGO_DATA_TYPES_42c469322dc6e198 = {"caption": TYPE_STRING,"show_first": TYPE_BOOL,"reversed": TYPE_BOOL,"selected": TYPE_BOOL,"clicks": TYPE_INT,}

@warning_ignore("unused_signal")
signal render_complete

@warning_ignore("unused_signal")
signal cube_changed(previous: MeshInstance3D, value: MeshInstance3D)
var cube: MeshInstance3D = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"cube_changed")
        return cube if is_instance_valid(cube) else null

const _GOGO_COMPONENT_IDSOBSERVED_42c469322dc6e198 = true
const _GOGO_COMPONENT_IDS_42c469322dc6e198 = {"cube": "MeshInstance3D",}

const _GOGO_RENDER_FUNCTIONS_42c469322dc6e198 = {
"ordinary": ["clicked", "native_clicked", "hold_started", "hold_ended"],
"reactive": ["first", "toggle", "build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_42c469322dc6e198 = {
"caption": "String",
"clicks": "int",
"reversed": "bool",
"selected": "bool",
"show_first": "bool"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_42c469322dc6e198 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: String,
        _gogo_value_1: float,
        _gogo_value_2: float,
        _gogo_value_3: Callable,
        _gogo_value_4: Callable,
        _gogo_value_5: Callable
    ) -> _GogoElement_42c469322dc6e198:
        var _gogo_element_0 := _GogoElement_42c469322dc6e198.new(_GogoImport_0, {"name": "First", "text": _gogo_value_0, "width": "300px", "auto_repeat": true, "repeat_delay": _gogo_value_1, "repeat_interval": _gogo_value_2}, {"button_down": _gogo_value_3, "button_up": _gogo_value_4, "pressed": _gogo_value_5}, [], "examples/focus/Focus.gogo:22:12", "first", true, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1045,21,11|1275,21,241|examples/focus/Focus.gogo")
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_1(_gogo_value_0: Variant) -> _GogoElement_42c469322dc6e198:
        var _gogo_element_0 := _GogoElement_42c469322dc6e198.new(Toggle, {"name": "Toggle", "text": "Estragon Toggle", "width": "300px", "value": _gogo_value_0}, {}, [], "examples/focus/Focus.gogo:24:12", "toggle", true, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1313,23,11|1409,23,107|examples/focus/Focus.gogo")
        _gogo_element_0.origins["value"] = "examples/focus/Focus.gogo:24:84"
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_2(
        _gogo_value_0: String,
        _gogo_value_1: int,
        _gogo_value_2: Variant,
        _gogo_value_3: Vector2,
        _gogo_value_4: Callable,
        _gogo_value_5: int,
        _gogo_value_6: Variant
    ) -> _GogoElement_42c469322dc6e198:
        var _gogo_element_1 := _GogoElement_42c469322dc6e198.new(Text, {"text": _gogo_value_0, "font_size": _gogo_value_1}, {}, [], "examples/focus/Focus.gogo:27:9", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1576,26,8|1619,26,51|examples/focus/Focus.gogo")
        _gogo_element_1.resolve_bindings()
        var _gogo_element_3 := _GogoElement_42c469322dc6e198.new(_GogoImport_0, {"name": "Disabled", "text": "Disabled — skipped by Tab", "disabled": true, "width": "300px"}, {}, [], "examples/focus/Focus.gogo:30:13", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1783,29,12|1865,29,94|examples/focus/Focus.gogo")
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_42c469322dc6e198.new(NativeButton, {"name": "Native", "text": "Godot native Button", "custom_minimum_size": _gogo_value_3}, {"pressed": _gogo_value_4}, [], "examples/focus/Focus.gogo:31:13", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1878,30,12|1998,30,132|examples/focus/Focus.gogo")
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_42c469322dc6e198.new(TextDelegate, {"name": "Prototype", "width": "360px", "height": "44px"}, {}, [], "examples/focus/Focus.gogo:32:13", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|2011,31,12|2072,31,73|examples/focus/Focus.gogo")
        _gogo_element_5.resolve_bindings()
        var _gogo_element_2 := _GogoElement_42c469322dc6e198.new(VBox, {"name": "Actions", "gap": "8px"}, {}, [_gogo_value_2, _gogo_element_3, _gogo_element_4, _gogo_element_5], "examples/focus/Focus.gogo:28:9", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1628,27,8|2088,32,15|examples/focus/Focus.gogo")
        _gogo_element_2.resolve_bindings()
        var _gogo_element_6 := _GogoElement_42c469322dc6e198.new(Text, {"text": "The text delegate is a bounded prototype, not Input.", "font_size": _gogo_value_5}, {}, [], "examples/focus/Focus.gogo:34:9", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|2097,33,8|2180,33,91|examples/focus/Focus.gogo")
        _gogo_element_6.resolve_bindings()
        var _gogo_element_0 := _GogoElement_42c469322dc6e198.new(Entry, {"name": "UI", "width": "100%", "height": "100%", "direction": "column", "gap": "12px", "padding": "20px", "background_color": "#172332"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_6, _gogo_value_6], "examples/focus/Focus.gogo:26:12", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|1451,25,11|2333,35,12|examples/focus/Focus.gogo")
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_3(_gogo_id_owner: Object, _gogo_value_0: Vector3, _gogo_value_1: Mesh) -> _GogoElement_42c469322dc6e198:
        var _gogo_element_0 := _GogoElement_42c469322dc6e198.new("MeshInstance3D", {"rotation_degrees": _gogo_value_0, "mesh": _gogo_value_1}, {}, [], "examples/focus/Focus.gogo:35:10", null, false, "fb1eed420107f7855b1102e5e21d1545352153069ad192f6400263574715f32e|2190,34,9|2290,34,109|examples/focus/Focus.gogo")
        _gogo_element_0.component_id = "cube"
        _gogo_element_0.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
