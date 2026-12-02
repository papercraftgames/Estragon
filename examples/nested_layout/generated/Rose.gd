extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const HBox = preload("../../../addons/estragon/runtime/node/hbox.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
func build_view() -> Element:
	return _GogoFactories_0._gogo_build_0()

signal render_complete

const _GOGO_RENDER_FUNCTIONS_b5a543e4c12eafd5 = {
"ordinary": [],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_b5a543e4c12eafd5 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0() -> _GogoElement_b5a543e4c12eafd5:
		var _gogo_element_1 := _GogoElement_b5a543e4c12eafd5.new(Text, {"text": "Rose is cute!"}, {}, [], "examples/nested_layout/Rose.gogo:6:15", null, false)
		_gogo_element_1.resolve_bindings()
		var _gogo_element_0 := _GogoElement_b5a543e4c12eafd5.new(HBox, {}, {}, [_gogo_element_1], "examples/nested_layout/Rose.gogo:6:9", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
