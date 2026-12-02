extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Grid = preload("../../../addons/estragon/runtime/node/grid.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const Checkbox = preload("../../../addons/estragon/runtime/node/checkbox.gd")
const _GogoImport_1 = preload("../../../addons/estragon/runtime/node/input.gd")
signal scale_size_changed(previous: int, value: int)
var scale_size: int = 20:
    set(_gogo_incoming_scale_size):
        if is_same(scale_size, _gogo_incoming_scale_size): return
        var _gogo_previous_scale_size: int = scale_size
        scale_size = _gogo_incoming_scale_size
        scale_size_changed.emit(_gogo_previous_scale_size, _gogo_incoming_scale_size)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"scale_size_changed")
        return scale_size

signal revision_changed(previous: int, value: int)
var revision: int = 0:
    set(_gogo_incoming_revision):
        if is_same(revision, _gogo_incoming_revision): return
        var _gogo_previous_revision: int = revision
        revision = _gogo_incoming_revision
        revision_changed.emit(_gogo_previous_revision, _gogo_incoming_revision)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"revision_changed")
        return revision

signal value_changed(previous: String, value: String)
var value: String = "Ada — مرحبا":
    set(_gogo_incoming_value):
        if is_same(value, _gogo_incoming_value): return
        var _gogo_previous_value: String = value
        value = _gogo_incoming_value
        value_changed.emit(_gogo_previous_value, _gogo_incoming_value)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"value_changed")
        return value

var activations: int = 0
func activate() -> void:
    activations += 1
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (26),
        (3),
        (self.scale_size),
        (Color("#dce8ef")),
        (preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root if _gogo_root != null else null, "value", func(_gogo_source, _gogo_edit: String): _gogo_source.value = _gogo_edit, "self.value", (self.value) if self != null else null, TYPE_STRING)),
        (["1fr","1fr"]),
        (2),
        (2),
        (3),
        (self.scale_size),
        (Color("#9cdbff")),
        (3),
        (self.scale_size),
        (3),
        (self.scale_size),
        ("A long multiline section within a scrolling viewport. Text measures against the real content width, including the reserved scrollbar gutter.\n\nAn explicit blank line separates this second paragraph. More content demonstrates actual overflow and native scrolling."),
        (3),
        (3),
        (1),
        (self.activate),
        (str(self.revision)),
        (14)
    )

const _GOGO_DATA_TYPES_37c8d9bbe0663101 = {"scale_size": TYPE_INT,"revision": TYPE_INT,"value": TYPE_STRING,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_37c8d9bbe0663101 = {
"ordinary": ["activate"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_37c8d9bbe0663101 = {
"revision": "int",
"scale_size": "int",
"value": "String"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_37c8d9bbe0663101 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: int,
        _gogo_value_1: int,
        _gogo_value_2: int,
        _gogo_value_3: Color,
        _gogo_value_4: Variant,
        _gogo_value_5: Variant,
        _gogo_value_6: int,
        _gogo_value_7: int,
        _gogo_value_8: int,
        _gogo_value_9: int,
        _gogo_value_10: Color,
        _gogo_value_11: int,
        _gogo_value_12: int,
        _gogo_value_13: int,
        _gogo_value_14: int,
        _gogo_value_15: String,
        _gogo_value_16: int,
        _gogo_value_17: int,
        _gogo_value_18: int,
        _gogo_value_19: Callable,
        _gogo_value_20: String,
        _gogo_value_21: int
    ) -> _GogoElement_37c8d9bbe0663101:
        var _gogo_element_1 := _GogoElement_37c8d9bbe0663101.new(Text, {"name": "Title", "text": "Native text • forms and languages", "font_size": _gogo_value_0}, {}, [], "examples/text/TextLayout.gogo:18:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_2 := _GogoElement_37c8d9bbe0663101.new(Text, {"name": "Intro", "width": "100%", "autowrap_mode": _gogo_value_1, "font_size": _gogo_value_2, "color": _gogo_value_3}, {}, [], "examples/text/TextLayout.gogo:19:9", null, false)
        _gogo_element_2.resolve_bindings()
        _gogo_element_2.set_text_body([["Long field descriptions wrap to the available width. Resize this window: the next form control follows the measured text, while native Nodes keep their identity.", "examples/text/TextLayout.gogo:19:112"]])
        var _gogo_element_3 := _GogoElement_37c8d9bbe0663101.new(_GogoImport_1, {"name": "Input", "value": _gogo_value_4, "width": "100%"}, {}, [], "examples/text/TextLayout.gogo:20:9", null, false)
        _gogo_element_3.origins["value"] = "examples/text/TextLayout.gogo:20:29"
        _gogo_element_3.resolve_bindings()
        var _gogo_element_5 := _GogoElement_37c8d9bbe0663101.new(Text, {"name": "RTL", "text": "مرحبا بالعالم — نموذج عربي 123", "text_direction": _gogo_value_6, "language": "ar", "horizontal_alignment": _gogo_value_7, "autowrap_mode": _gogo_value_8, "font_size": _gogo_value_9, "color": _gogo_value_10}, {}, [], "examples/text/TextLayout.gogo:22:13", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_6 := _GogoElement_37c8d9bbe0663101.new(Text, {"name": "Unicode", "text": "Café • Ελληνικά • Кириллица • שלום • 日本語", "autowrap_mode": _gogo_value_11, "font_size": _gogo_value_12}, {}, [], "examples/text/TextLayout.gogo:23:13", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_4 := _GogoElement_37c8d9bbe0663101.new(Grid, {"name": "Languages", "columns": _gogo_value_5, "width": "100%", "column_gap": "16px"}, {}, [_gogo_element_5, _gogo_element_6], "examples/text/TextLayout.gogo:21:9", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_8 := _GogoElement_37c8d9bbe0663101.new(Text, {"name": "Multiline", "width": "100%", "autowrap_mode": _gogo_value_13, "font_size": _gogo_value_14, "text": _gogo_value_15}, {}, [], "examples/text/TextLayout.gogo:26:13", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_7 := _GogoElement_37c8d9bbe0663101.new(VBox, {"name": "Scroll", "width": "100%", "height": "100px", "vertical_scroll": true, "padding": "8px", "border_width": "1px", "border_color": "#777777"}, {}, [_gogo_element_8], "examples/text/TextLayout.gogo:25:9", null, false)
        _gogo_element_7.resolve_bindings()
        var _gogo_element_9 := _GogoElement_37c8d9bbe0663101.new(Checkbox, {"name": "Consent", "width": "100%", "autowrap_mode": _gogo_value_16, "text": "I can read this wrapped label and reach the form using the keyboard."}, {}, [], "examples/text/TextLayout.gogo:28:9", null, false)
        _gogo_element_9.resolve_bindings()
        var _gogo_element_10 := _GogoElement_37c8d9bbe0663101.new(_GogoImport_0, {"name": "Submit", "width": "100%", "autowrap_mode": _gogo_value_17, "horizontal_alignment": _gogo_value_18, "text": "Submit this form — keyboard and pointer"}, {"pressed": _gogo_value_19}, [], "examples/text/TextLayout.gogo:29:9", null, false)
        _gogo_element_10.resolve_bindings()
        var _gogo_element_11 := _GogoElement_37c8d9bbe0663101.new(_GogoImport_0, {"name": "Disabled", "text": "Unavailable action", "disabled": true}, {}, [], "examples/text/TextLayout.gogo:30:9", null, false)
        _gogo_element_11.resolve_bindings()
        var _gogo_element_12 := _GogoElement_37c8d9bbe0663101.new("Label", {"name": "Native", "text": "Godot Label: native shaping / native accessibility API"}, {}, [], "examples/text/TextLayout.gogo:31:9", null, false)
        _gogo_element_12.resolve_bindings()
        var _gogo_element_13 := _GogoElement_37c8d9bbe0663101.new(Text, {"name": "Revision", "text": _gogo_value_20, "font_size": _gogo_value_21}, {}, [], "examples/text/TextLayout.gogo:32:9", null, false)
        _gogo_element_13.resolve_bindings()
        var _gogo_element_0 := _GogoElement_37c8d9bbe0663101.new(Entry, {"name": "UI", "width": "100%", "height": "100%", "direction": "column", "padding": "18px", "gap": "10px", "background_color": "#202020"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_3, _gogo_element_4, _gogo_element_7, _gogo_element_9, _gogo_element_10, _gogo_element_11, _gogo_element_12, _gogo_element_13], "examples/text/TextLayout.gogo:17:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
