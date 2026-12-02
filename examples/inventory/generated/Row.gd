
extends "../../../addons/estragon/runtime/node/hbox.gd"
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const Item = preload("res://examples/inventory/generated/Item.gd")
signal item_changed(previous: Item, value: Item)
var item: Item = preload("../../../addons/estragon/runtime/data/state.tres").value(null, Item, null, "examples/inventory/Row.gogo:7:5"):
    set(_gogo_incoming_item):
        if is_same(item, _gogo_incoming_item): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_item): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_item: Item = item
        item = _gogo_incoming_item
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            item_changed.emit(_gogo_previous_item, _gogo_incoming_item)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"item_changed")
        return item

signal clicks_changed(previous: int, value: int)
var clicks: int = 0:
    set(_gogo_incoming_clicks):
        if is_same(clicks, _gogo_incoming_clicks): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_clicks): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_clicks: int = clicks
        clicks = _gogo_incoming_clicks
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            clicks_changed.emit(_gogo_previous_clicks, _gogo_incoming_clicks)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"clicks_changed")
        return clicks

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(("%s | row state: %d" % [item.title,clicks] if item != null else "Empty"))
func increment() -> void:
    clicks += 1
signal _gogo_data_changed

const _GOGO_DATA_SHAPE_0103e967c87ce820 = true

func to_data():
    return preload("../../../addons/estragon/runtime/data/state.tres").to_data(self)

const _GOGO_DATA_TYPES_0103e967c87ce820 = {"item": Item,"clicks": TYPE_INT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_0103e967c87ce820 = {
"ordinary": ["increment"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_0103e967c87ce820 = {
"clicks": "int",
"item": "Item"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)
    if _gogo_what==NOTIFICATION_PREDELETE: preload("../../../addons/estragon/runtime/data/state.tres").prune()

const _GogoElement_0103e967c87ce820 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_value_0: String) -> _GogoElement_0103e967c87ce820:
        var _gogo_element_0 := _GogoElement_0103e967c87ce820.new(Text, {"name": "Caption", "text": _gogo_value_0}, {}, [], "examples/inventory/Row.gogo:10:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
