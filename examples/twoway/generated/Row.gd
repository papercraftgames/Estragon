
extends "../../../addons/estragon/runtime/node/hbox.gd"
const Model = preload("res://examples/twoway/generated/Model.gd")
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Box = preload("../../../addons/estragon/runtime/node/hbox.gd")
const Toggle = preload("../../../addons/estragon/runtime/node/toggle.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
signal model_changed(previous: Model, value: Model)
var model: Model = preload("../../../addons/estragon/runtime/data/state.tres").value(Model.new(), Model, null, "examples/twoway/Row.gogo:8:5"):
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
    return _GogoFactories_0._gogo_build_0((12.0), (preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root.model if _gogo_root != null and _gogo_root.model != null else null, "enabled", func(_gogo_source, _gogo_edit: bool): _gogo_source.enabled = _gogo_edit, "self.model.enabled", (self.model.enabled) if self != null and self.model != null else null)), ("Enabled" if self.model.enabled else "Disabled"))
signal _gogo_data_changed

const _GOGO_DATA_SHAPE_6f60bddb445a41db = true

func to_data():
    return preload("../../../addons/estragon/runtime/data/state.tres").to_data(self)

const _GOGO_DATA_TYPES_6f60bddb445a41db = {"model": Model,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_6f60bddb445a41db = {
"ordinary": [],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_6f60bddb445a41db = {
"model": "Model"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)
    if _gogo_what==NOTIFICATION_PREDELETE: preload("../../../addons/estragon/runtime/data/state.tres").prune()

const _GogoElement_6f60bddb445a41db = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_value_0: Variant, _gogo_value_1: Variant, _gogo_value_2: String) -> _GogoElement_6f60bddb445a41db:
        var _gogo_element_1 := _GogoElement_6f60bddb445a41db.new(Toggle, {"name": "Edit", "text": "Enabled", "value": _gogo_value_1}, {}, [], "examples/twoway/Row.gogo:11:9", null, false)
        _gogo_element_1.origins["value"] = "examples/twoway/Row.gogo:11:44"
        _gogo_element_1.resolve_bindings()
        var _gogo_element_2 := _GogoElement_6f60bddb445a41db.new(Text, {"name": "Status", "text": _gogo_value_2}, {}, [], "examples/twoway/Row.gogo:12:9", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_0 := _GogoElement_6f60bddb445a41db.new(Box, {"name": "RowView", "gap": _gogo_value_0}, {}, [_gogo_element_1, _gogo_element_2], "examples/twoway/Row.gogo:10:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
