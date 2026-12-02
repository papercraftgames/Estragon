extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
func build_view() -> Element: return _GogoFactories_0._gogo_build_0()

signal render_complete

const _GOGO_RENDER_FUNCTIONS_e96cd02527e9924b = {
"ordinary": [],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_e96cd02527e9924b = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0() -> _GogoElement_e96cd02527e9924b:
		var _gogo_element_0 := _GogoElement_e96cd02527e9924b.new(Text, {"text": "Rose"}, {}, [], "examples/ux01/UXRose.gogo:4:38", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
