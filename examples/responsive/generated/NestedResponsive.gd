extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const HBox = preload("../../../addons/estragon/runtime/node/hbox.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
var clicks: int = 0
func pressed() -> void: clicks += 1
func build_view() -> Element:
	return _GogoFactories_0._gogo_build_0((true), (pressed), (pressed))

signal render_complete

const _GOGO_RENDER_FUNCTIONS_bfbe39799fc3148d = {
"ordinary": ["pressed"],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_bfbe39799fc3148d = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0(_gogo_value_0: bool, _gogo_value_1: Callable, _gogo_value_2: Callable) -> _GogoElement_bfbe39799fc3148d:
		var _gogo_element_1 := _GogoElement_bfbe39799fc3148d.new(Text, {"text": "Nested", "width": "96px", "height": "26px"}, {}, [], "examples/responsive/NestedResponsive.gogo:10:3", null, false)
		_gogo_element_1.resolve_bindings()
		var _gogo_element_2 := _GogoElement_bfbe39799fc3148d.new(_GogoImport_0, {"name": "NestedAction", "text": "Action", "width": "96px", "height": "32px"}, {"pressed": _gogo_value_1}, [], "examples/responsive/NestedResponsive.gogo:11:3", null, false)
		_gogo_element_2.resolve_bindings()
		var _gogo_element_3 := _GogoElement_bfbe39799fc3148d.new(_GogoImport_0, {"name": "More", "text": "More", "width": "96px", "height": "32px"}, {"pressed": _gogo_value_2}, [], "examples/responsive/NestedResponsive.gogo:12:3", null, false)
		_gogo_element_3.resolve_bindings()
		var _gogo_element_0 := _GogoElement_bfbe39799fc3148d.new(HBox, {"name": "Body", "wrap": _gogo_value_0, "width": "auto", "gap": "8px", "row_gap": "10px", "padding": "8px", "background_color": "#30394d"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_3], "examples/responsive/NestedResponsive.gogo:9:9", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
