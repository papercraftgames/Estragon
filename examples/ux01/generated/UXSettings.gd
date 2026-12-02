extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
func build_view() -> Element: return _GogoFactories_0._gogo_build_0()

signal render_complete

const _GOGO_RENDER_FUNCTIONS_73855df720f92c2f = {
"ordinary": [],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_73855df720f92c2f = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0() -> _GogoElement_73855df720f92c2f:
		var _gogo_element_0 := _GogoElement_73855df720f92c2f.new(Text, {"text": "Settings"}, {}, [], "examples/ux01/UXSettings.gogo:4:38", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
