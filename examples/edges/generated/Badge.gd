extends Node2D
const Element=preload("../../../addons/estragon/runtime/composition/element.gd")
const _GogoImport_0=preload("../../../addons/estragon/runtime/node/button.gd")
signal label_changed(previous: String, value: String)
var label: String="Badge":
    set(_gogo_incoming_label):
        if is_same(label, _gogo_incoming_label): return
        var _gogo_previous_label: String = label
        label = _gogo_incoming_label
        label_changed.emit(_gogo_previous_label, _gogo_incoming_label)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"label_changed")
        return label

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0((self.label))

const _GOGO_DATA_TYPES_13a4a7a451b9f757 = {"label": TYPE_STRING,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_13a4a7a451b9f757 = {
"ordinary": [],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_13a4a7a451b9f757 = {
"label": "String"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_13a4a7a451b9f757 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_value_0: String) -> _GogoElement_13a4a7a451b9f757:
        var _gogo_element_0 := _GogoElement_13a4a7a451b9f757.new(_GogoImport_0, {"name": "Button", "right": "12px", "bottom": "8px", "margin": "3px", "text": _gogo_value_0}, {}, [], "examples/edges/Badge.gogo:6:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
