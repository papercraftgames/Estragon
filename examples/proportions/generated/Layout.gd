extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const Grid = preload("../../../addons/estragon/runtime/node/grid.gd")
const Box = preload("../../../addons/estragon/runtime/node/box.gd")
const Header = preload("../../../addons/estragon/runtime/node/box.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0 = preload("Panel.gd")
@export var borrowed: Node
signal target_changed(previous: String, value: String)
var target: String = "75%":
    set(_gogo_incoming_target):
        if is_same(target, _gogo_incoming_target): return
        var _gogo_previous_target: String = target
        target = _gogo_incoming_target
        target_changed.emit(_gogo_previous_target, _gogo_incoming_target)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"target_changed")
        return target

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

var _GogoLayout_d012c9ce6856_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0, Callable(self, "_GogoLayout_d012c9ce6856_0_defaults"), {
"areas": ["Header Header", "Side Body"],
"columns": 2,
"direction": "grid",
"rows": null,
"template": ""
}, "examples/proportions/Layout.gogo:12:15")
var _GogoLayout_35fc9c57a646_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(Header, Callable(self, "_GogoLayout_35fc9c57a646_0_defaults"), {
"area": "Header"
}, "examples/proportions/Layout.gogo:13:6")
var _GogoLayout_af3b438fbe8c_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0_, Callable(self, "_GogoLayout_af3b438fbe8c_0_defaults"), {
"area": "Side"
}, "examples/proportions/Layout.gogo:14:6")
var _GogoLayout_c913d75022f1_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0_, Callable(self, "_GogoLayout_c913d75022f1_0_defaults"), {
"area": "Body"
}, "examples/proportions/Layout.gogo:14:15")
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (_GogoLayout_d012c9ce6856_0),
        (_GogoLayout_35fc9c57a646_0),
        (_GogoLayout_af3b438fbe8c_0),
        (self.target),
        (self.revision),
        (self.borrowed)
    )

const _GOGO_DATA_TYPES_97b2aa55f76156fb = {"target": TYPE_STRING,"revision": TYPE_INT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_97b2aa55f76156fb = {
"ordinary": [],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_97b2aa55f76156fb = {
"revision": "int",
"target": "String"
}

const _GogoLayout_0 = preload("../../../addons/estragon/runtime/node/grid.gd")

const _GogoLayout_0_ = preload("../../../addons/estragon/runtime/node/box.gd")

const _GogoProject_2 = preload("Panel.gd")

func _GogoLayout_d012c9ce6856_0_defaults(): return [[["columns", 2, "examples/proportions/Layout.gogo:12:32"], ["column_gap", "20px", "examples/proportions/Layout.gogo:12:44"], ["row_gap", "12px", "examples/proportions/Layout.gogo:12:62"]]]

func _GogoLayout_35fc9c57a646_0_defaults(): return [[], []]

func _GogoLayout_af3b438fbe8c_0_defaults(): return [[]]

func _GogoLayout_c913d75022f1_0_defaults(): return [[]]

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_97b2aa55f76156fb = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: Variant,
        _gogo_value_1: Variant,
        _gogo_value_2: Variant,
        _gogo_value_3: String,
        _gogo_value_4: int,
        _gogo_value_5: Variant
    ) -> _GogoElement_97b2aa55f76156fb:
        var _gogo_element_1 := _GogoElement_97b2aa55f76156fb.new(Text, {"text": "L12 / parent-owned percentage budgets"}, {}, [], "examples/proportions/Layout.gogo:18:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_4 := _GogoElement_97b2aa55f76156fb.new(Text, {"text": "Auto header spans both tracks"}, {}, [], "examples/proportions/Layout.gogo:20:21", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_3 := _GogoElement_97b2aa55f76156fb.new(preload("../../../addons/estragon/runtime/composition/preset.gd").type_of(_gogo_value_1), {}, {}, [_gogo_element_4], "examples/proportions/Layout.gogo:20:13", null, false)
        _gogo_element_3.resolve_bindings()
        _gogo_element_3 = preload("../../../addons/estragon/runtime/composition/preset.gd").apply(_gogo_value_1, _gogo_element_3)
        var _gogo_element_6 := _GogoElement_97b2aa55f76156fb.new(Text, {"text": "25%"}, {}, [], "examples/proportions/Layout.gogo:21:70", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_5 := _GogoElement_97b2aa55f76156fb.new(preload("../../../addons/estragon/runtime/composition/preset.gd").type_of(_gogo_value_2), {"name": "Side", "width": "25%", "background_color": "#453747"}, {}, [_gogo_element_6], "examples/proportions/Layout.gogo:21:13", null, false)
        _gogo_element_5.resolve_bindings()
        _gogo_element_5 = preload("../../../addons/estragon/runtime/composition/preset.gd").apply(_gogo_value_2, _gogo_element_5)
        var _gogo_element_7 := _GogoElement_97b2aa55f76156fb.new(_GogoProject_2, {"area": "Body", "name": "Panel", "width_target": _gogo_value_3, "revision": _gogo_value_4}, {}, [], "examples/proportions/Layout.gogo:22:13", null, false)
        _gogo_element_7.origins["area"] = "examples/proportions/Layout.gogo:22:20"
        _gogo_element_7.resolve_bindings()
        var _gogo_element_2 := _GogoElement_97b2aa55f76156fb.new(preload("../../../addons/estragon/runtime/composition/preset.gd").type_of(_gogo_value_0), {"name": "Grid", "width": "100%", "height": "280px"}, {}, [_gogo_element_3, _gogo_element_5, _gogo_element_7], "examples/proportions/Layout.gogo:19:9", null, false)
        _gogo_element_2.resolve_bindings()
        _gogo_element_2 = preload("../../../addons/estragon/runtime/composition/preset.gd").apply(_gogo_value_0, _gogo_element_2)
        var _gogo_element_9 := _GogoElement_97b2aa55f76156fb.new(Box, {"direction": "row", "width": "25%", "height": "40px", "background_color": "#5995b5"}, {}, [], "examples/proportions/Layout.gogo:25:13", null, false)
        _gogo_element_9.resolve_bindings()
        var _gogo_element_10 := _GogoElement_97b2aa55f76156fb.new(Box, {"direction": "row", "width": "75%", "height": "40px", "background_color": "#70ab82"}, {}, [], "examples/proportions/Layout.gogo:26:13", null, false)
        _gogo_element_10.resolve_bindings()
        var _gogo_element_8 := _GogoElement_97b2aa55f76156fb.new(Box, {"direction": "row", "name": "PlainRow", "width": "300px", "column_gap": "20px"}, {}, [_gogo_element_9, _gogo_element_10], "examples/proportions/Layout.gogo:24:9", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_11 := _GogoElement_97b2aa55f76156fb.new(Text, {"text": "Row: 70 + gap20 + 210 = 300 / Wrap keeps 25% + 75% of full content"}, {}, [], "examples/proportions/Layout.gogo:29:9", null, false)
        _gogo_element_11.resolve_bindings()
        var _gogo_element_0 := _GogoElement_97b2aa55f76156fb.new(Entry, {"name": "UI", "width": "100%", "height": "100%", "padding": "20px", "direction": "column", "gap": "12px", "background_color": "#172332"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_8, _gogo_value_5, _gogo_element_11], "examples/proportions/Layout.gogo:17:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
