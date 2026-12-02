extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Rect = preload("../../../addons/estragon/runtime/node/rect.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
signal width_percent_changed(previous: float, value: float)
var width_percent: float = 50.0:
    set(_gogo_incoming_width_percent):
        if is_same(width_percent, _gogo_incoming_width_percent): return
        var _gogo_previous_width_percent: float = width_percent
        width_percent = _gogo_incoming_width_percent
        width_percent_changed.emit(_gogo_previous_width_percent, _gogo_incoming_width_percent)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"width_percent_changed")
        return width_percent

func toggle_width() -> void:
    width_percent = 25.0 if width_percent == 50.0 else 50.0
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        ("%s%%" % self.width_percent),
        (10),
        (8),
        ("%s%% width / 75%% height" % self.width_percent),
        (18),
        (1),
        (1),
        (Color(0.25,0.5,0.9)),
        (40),
        (self.toggle_width)
    )

const _GOGO_DATA_TYPES_ec997c96cc1ee973 = {"width_percent": TYPE_FLOAT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_ec997c96cc1ee973 = {
"ordinary": ["toggle_width"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_ec997c96cc1ee973 = {
"width_percent": "float"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_ec997c96cc1ee973 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: Variant,
        _gogo_value_1: Variant,
        _gogo_value_2: Variant,
        _gogo_value_3: String,
        _gogo_value_4: int,
        _gogo_value_5: float,
        _gogo_value_6: int,
        _gogo_value_7: Color,
        _gogo_value_8: Variant,
        _gogo_value_9: Callable
    ) -> _GogoElement_ec997c96cc1ee973:
        var _gogo_element_1 := _GogoElement_ec997c96cc1ee973.new(Text, {"text": _gogo_value_3, "font_size": _gogo_value_4}, {}, [], "examples/lengths/ResponsivePanel.gogo:12:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_2 := _GogoElement_ec997c96cc1ee973.new(Rect, {"name": "Color", "grow": _gogo_value_5, "stretch": _gogo_value_6, "fill": _gogo_value_7}, {}, [], "examples/lengths/ResponsivePanel.gogo:13:9", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_3 := _GogoElement_ec997c96cc1ee973.new(_GogoImport_0, {"name": "Action", "text": "Toggle 25% / 50%", "height": _gogo_value_8, "width": "100%"}, {"pressed": _gogo_value_9}, [], "examples/lengths/ResponsivePanel.gogo:14:9", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_0 := _GogoElement_ec997c96cc1ee973.new(VBox, {"name": "Panel", "width": _gogo_value_0, "height": "75%", "padding": _gogo_value_1, "gap": _gogo_value_2}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_3], "examples/lengths/ResponsivePanel.gogo:11:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
