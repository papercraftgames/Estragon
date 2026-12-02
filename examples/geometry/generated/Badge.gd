extends Node2D
const Element=preload("../../../addons/estragon/runtime/composition/element.gd")
const _GogoImport_0=preload("../../../addons/estragon/runtime/node/button.gd")
signal floating_changed(previous: bool, value: bool)
var floating: bool=true:
    set(_gogo_incoming_floating):
        if is_same(floating, _gogo_incoming_floating): return
        var _gogo_previous_floating: bool = floating
        floating = _gogo_incoming_floating
        floating_changed.emit(_gogo_previous_floating, _gogo_incoming_floating)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"floating_changed")
        return floating

signal offset_changed(previous: float, value: float)
var offset: float=150.0:
    set(_gogo_incoming_offset):
        if is_same(offset, _gogo_incoming_offset): return
        var _gogo_previous_offset: float = offset
        offset = _gogo_incoming_offset
        offset_changed.emit(_gogo_previous_offset, _gogo_incoming_offset)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"offset_changed")
        return offset

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0((self.offset if self.floating else "auto"), ("18px" if self.floating else "auto"))

const _GOGO_DATA_TYPES_948001d21efcee9c = {"floating": TYPE_BOOL,"offset": TYPE_FLOAT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_948001d21efcee9c = {
"ordinary": [],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_948001d21efcee9c = {
"floating": "bool",
"offset": "float"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_948001d21efcee9c = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_value_0: Variant, _gogo_value_1: Variant) -> _GogoElement_948001d21efcee9c:
        var _gogo_element_0 := _GogoElement_948001d21efcee9c.new(_GogoImport_0, {"name": "Button", "x": _gogo_value_0, "y": _gogo_value_1, "width": "110px", "height": "40px", "text": "Badge"}, {}, [], "examples/geometry/Badge.gogo:7:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
