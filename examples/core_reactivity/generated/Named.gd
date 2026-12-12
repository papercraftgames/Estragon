extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const HBox = preload("../../../addons/estragon/runtime/node/hbox.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const _GogoImport_1 = preload("../../../addons/estragon/runtime/node/input.gd")
signal query_changed(previous: String, value: String)
var query: String = "Named native input":
    set(_gogo_incoming_query):
        if is_same(query, _gogo_incoming_query): return
        var _gogo_previous_query: String = query
        query = _gogo_incoming_query
        query_changed.emit(_gogo_previous_query, _gogo_incoming_query)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"query_changed")
        return query

signal items_changed(previous: Array, value: Array)
var items: Array = [1, 2, 3]:
    set(_gogo_incoming_items):
        if is_same(items, _gogo_incoming_items): return
        var _gogo_previous_items: Array = items
        items = _gogo_incoming_items
        items_changed.emit(_gogo_previous_items, _gogo_incoming_items)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"items_changed")
        return items

signal details_changed(previous: bool, value: bool)
var details: bool = true:
    set(_gogo_incoming_details):
        if is_same(details, _gogo_incoming_details): return
        var _gogo_previous_details: bool = details
        details = _gogo_incoming_details
        details_changed.emit(_gogo_previous_details, _gogo_incoming_details)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"details_changed")
        return details

var commits: int = 0
func _ready() -> void:
    render_complete.connect(initialize_controls)
func initialize_controls() -> void:
    if commits == 0 and self.search_input != null:
        self.search_input.get_focus_control().tooltip_text = "Ready after composition"
        self.search_input.get_focus_control().grab_focus()
    commits += 1
func focus_search() -> void:
    if self.search_input != null:
        self.search_input.get_focus_control().grab_focus()
func focus_last() -> void:
    if self.item_button != null:
        self.item_button.get_focus_control().grab_focus()
func reverse_items() -> void:
    var next: Array = self.items.duplicate()
    next.reverse()
    self.items = next
func toggle_items() -> void:
    self.items = [1, 2, 3] if self.items.is_empty() else []
func toggle_details() -> void:
    self.details = not self.details
func row(item: int) -> Element:
    return preload("../../../addons/estragon/runtime/composition/state.tres").in_slot("examples/core_reactivity/Named.gogo:1555", item, func(_gogo_mount_key): return _GogoFactories_0._gogo_build_0(self, (_gogo_mount_key), ("Item " + str(item))))
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_1(self,
        (Color.BLACK),
        (preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root if _gogo_root != null else null, "query", func(_gogo_source, _gogo_edit: String): _gogo_source.query = _gogo_edit, "self.query", (self.query) if self != null else null, TYPE_STRING)),
        (focus_search),
        (focus_last),
        (reverse_items),
        (toggle_items),
        (toggle_details),
        (self.items.map(func(item): return (preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/core_reactivity/Named.gogo:2536", row, [item], func(): row(item)) as Element))),
        (_GogoFactories_0._gogo_build_2(self, (Color.BLACK)) if self.details else null)
    )

const _GOGO_DATA_TYPES_88f0043d948a2fa2 = {"query": TYPE_STRING,"items": TYPE_ARRAY,"details": TYPE_BOOL,}

signal render_complete

signal item_button_changed(previous: _GogoImport_0, value: _GogoImport_0)
var item_button: _GogoImport_0 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"item_button_changed")
        return item_button if is_instance_valid(item_button) else null

signal search_input_changed(previous: _GogoImport_1, value: _GogoImport_1)
var search_input: _GogoImport_1 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"search_input_changed")
        return search_input if is_instance_valid(search_input) else null

signal focus_button_changed(previous: _GogoImport_0, value: _GogoImport_0)
var focus_button: _GogoImport_0 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"focus_button_changed")
        return focus_button if is_instance_valid(focus_button) else null

signal last_button_changed(previous: _GogoImport_0, value: _GogoImport_0)
var last_button: _GogoImport_0 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"last_button_changed")
        return last_button if is_instance_valid(last_button) else null

signal reverse_button_changed(previous: _GogoImport_0, value: _GogoImport_0)
var reverse_button: _GogoImport_0 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"reverse_button_changed")
        return reverse_button if is_instance_valid(reverse_button) else null

signal clear_button_changed(previous: _GogoImport_0, value: _GogoImport_0)
var clear_button: _GogoImport_0 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"clear_button_changed")
        return clear_button if is_instance_valid(clear_button) else null

signal details_button_changed(previous: _GogoImport_0, value: _GogoImport_0)
var details_button: _GogoImport_0 = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"details_button_changed")
        return details_button if is_instance_valid(details_button) else null

signal detail_label_changed(previous: Text, value: Text)
var detail_label: Text = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"detail_label_changed")
        return detail_label if is_instance_valid(detail_label) else null

const _GOGO_COMPONENT_IDSOBSERVED_88f0043d948a2fa2 = true
const _GOGO_COMPONENT_IDS_88f0043d948a2fa2 = {"item_button": _GogoImport_0,"search_input": _GogoImport_1,"focus_button": _GogoImport_0,"last_button": _GogoImport_0,"reverse_button": _GogoImport_0,"clear_button": _GogoImport_0,"details_button": _GogoImport_0,"detail_label": Text,}

const _GOGO_RENDER_FUNCTIONS_88f0043d948a2fa2 = {
"ordinary": ["_ready", "initialize_controls", "focus_search", "focus_last", "reverse_items", "toggle_items", "toggle_details"],
"reactive": ["row", "build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_88f0043d948a2fa2 = {
"details": "bool",
"items": "Array",
"query": "String"
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_88f0043d948a2fa2 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_id_owner: Object, _gogo_value_0: Variant, _gogo_value_1: String) -> _GogoElement_88f0043d948a2fa2:
        var _gogo_element_0 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_0, {"text": _gogo_value_1, "width": "200px"}, {}, [], "examples/core_reactivity/Named.gogo:35:12", _gogo_value_0, true, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1555,34,11|1634,34,90|examples/core_reactivity/Named.gogo")
        _gogo_element_0.component_id = "item_button"
        _gogo_element_0.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_1(_gogo_id_owner: Object,
        _gogo_value_0: Color,
        _gogo_value_1: Variant,
        _gogo_value_2: Callable,
        _gogo_value_3: Callable,
        _gogo_value_4: Callable,
        _gogo_value_5: Callable,
        _gogo_value_6: Callable,
        _gogo_value_7: Variant,
        _gogo_value_8: Variant
    ) -> _GogoElement_88f0043d948a2fa2:
        var _gogo_element_2 := _GogoElement_88f0043d948a2fa2.new(Text, {"text": "Named native components", "color": _gogo_value_0}, {}, [], "examples/core_reactivity/Named.gogo:39:13", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1791,38,12|1850,38,71|examples/core_reactivity/Named.gogo")
        _gogo_element_2.resolve_bindings()
        var _gogo_element_3 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_1, {"value": _gogo_value_1, "width": "320px"}, {}, [], "examples/core_reactivity/Named.gogo:40:13", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1863,39,12|1923,39,72|examples/core_reactivity/Named.gogo")
        _gogo_element_3.component_id = "search_input"
        _gogo_element_3.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_3.origins["value"] = "examples/core_reactivity/Named.gogo:40:38"
        _gogo_element_3.resolve_bindings()
        var _gogo_element_5 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_0, {"text": "Focus input"}, {"pressed": _gogo_value_2}, [], "examples/core_reactivity/Named.gogo:42:17", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1969,41,16|2039,41,86|examples/core_reactivity/Named.gogo")
        _gogo_element_5.component_id = "focus_button"
        _gogo_element_5.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_6 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_0, {"text": "Focus last item"}, {"pressed": _gogo_value_3}, [], "examples/core_reactivity/Named.gogo:43:17", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2056,42,16|2127,42,87|examples/core_reactivity/Named.gogo")
        _gogo_element_6.component_id = "last_button"
        _gogo_element_6.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_4 := _GogoElement_88f0043d948a2fa2.new(HBox, {"gap": "8px"}, {}, [_gogo_element_5, _gogo_element_6], "examples/core_reactivity/Named.gogo:41:13", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1936,40,12|2147,43,19|examples/core_reactivity/Named.gogo")
        _gogo_element_4.resolve_bindings()
        var _gogo_element_8 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_0, {"text": "Reverse keyed items"}, {"pressed": _gogo_value_4}, [], "examples/core_reactivity/Named.gogo:46:17", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2193,45,16|2274,45,97|examples/core_reactivity/Named.gogo")
        _gogo_element_8.component_id = "reverse_button"
        _gogo_element_8.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_9 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_0, {"text": "Clear / restore"}, {"pressed": _gogo_value_5}, [], "examples/core_reactivity/Named.gogo:47:17", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2291,46,16|2365,46,90|examples/core_reactivity/Named.gogo")
        _gogo_element_9.component_id = "clear_button"
        _gogo_element_9.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_9.resolve_bindings()
        var _gogo_element_10 := _GogoElement_88f0043d948a2fa2.new(_GogoImport_0, {"text": "Details"}, {"pressed": _gogo_value_6}, [], "examples/core_reactivity/Named.gogo:48:17", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2382,47,16|2452,47,86|examples/core_reactivity/Named.gogo")
        _gogo_element_10.component_id = "details_button"
        _gogo_element_10.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_10.resolve_bindings()
        var _gogo_element_7 := _GogoElement_88f0043d948a2fa2.new(HBox, {"gap": "8px"}, {}, [_gogo_element_8, _gogo_element_9, _gogo_element_10], "examples/core_reactivity/Named.gogo:45:13", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2160,44,12|2472,48,19|examples/core_reactivity/Named.gogo")
        _gogo_element_7.resolve_bindings()
        var _gogo_element_11 := _GogoElement_88f0043d948a2fa2.new(VBox, {"gap": "4px"}, {}, [_gogo_value_7], "examples/core_reactivity/Named.gogo:50:13", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2485,49,12|2554,49,81|examples/core_reactivity/Named.gogo")
        _gogo_element_11.resolve_bindings()
        var _gogo_element_1 := _GogoElement_88f0043d948a2fa2.new(VBox, {"padding": "16px", "gap": "10px"}, {}, [_gogo_element_2, _gogo_element_3, _gogo_element_4, _gogo_element_7, _gogo_element_11, _gogo_value_8], "examples/core_reactivity/Named.gogo:38:9", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1746,37,8|2716,51,15|examples/core_reactivity/Named.gogo")
        _gogo_element_1.resolve_bindings()
        var _gogo_element_0 := _GogoElement_88f0043d948a2fa2.new(Entry, {"width": "100%", "height": "100%", "background_color": "#ecf0f3"}, {}, [_gogo_element_1], "examples/core_reactivity/Named.gogo:37:12", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|1676,36,11|2729,52,12|examples/core_reactivity/Named.gogo")
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_2(_gogo_id_owner: Object, _gogo_value_0: Color) -> _GogoElement_88f0043d948a2fa2:
        var _gogo_element_0 := _GogoElement_88f0043d948a2fa2.new(Text, {"text": "item_button always refers to the last mounted item.", "color": _gogo_value_0}, {}, [], "examples/core_reactivity/Named.gogo:51:14", null, false, "4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1|2568,50,13|2673,50,118|examples/core_reactivity/Named.gogo")
        _gogo_element_0.component_id = "detail_label"
        _gogo_element_0.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
