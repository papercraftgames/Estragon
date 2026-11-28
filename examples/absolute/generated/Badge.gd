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
var offset: float=110.0:
    set(_gogo_incoming_offset):
        if is_same(offset, _gogo_incoming_offset): return
        var _gogo_previous_offset: float = offset
        offset = _gogo_incoming_offset
        offset_changed.emit(_gogo_previous_offset, _gogo_incoming_offset)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"offset_changed")
        return offset

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0((self.floating), (self.offset))

const _GOGO_DATA_TYPES_4914bc8e4a149f60 = {"floating": TYPE_BOOL,"offset": TYPE_FLOAT,}

const _GOGO_RENDER_FUNCTIONS_4914bc8e4a149f60 = {
"ordinary": [],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_4914bc8e4a149f60 = {
"floating": "bool",
"offset": "float"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)


class _GogoFactories_0:
    const _GogoElement_0 = preload("../../../addons/estragon/runtime/composition/element.gd")


    static func _gogo_build_0(_gogo_value_0: bool, _gogo_value_1: Variant) -> _GogoElement_0:
        var _gogo_element_0 := _GogoElement_0.new(_GogoImport_0, {"name": "Button", "absolute": _gogo_value_0, "x": _gogo_value_1, "y": "12px", "width": "90px", "height": "32px", "text": "Badge"}, {}, [], "examples/absolute/Badge.gogo:7:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
