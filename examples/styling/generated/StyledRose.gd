extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const VBox = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
func build_view() -> Element:
	return _GogoFactories_0._gogo_build_0((Color("#ffcc66")))

signal render_complete

const _GOGO_RENDER_FUNCTIONS_fbf19920f1bd6529 = {
"ordinary": [],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_fbf19920f1bd6529 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0(_gogo_value_0: Color) -> _GogoElement_fbf19920f1bd6529:
		var _gogo_element_1 := _GogoElement_fbf19920f1bd6529.new(Text, {"name": "Caption", "text": "Rose — local Text color", "color": _gogo_value_0}, {}, [], "examples/styling/StyledRose.gogo:8:3", null, false)
		_gogo_element_1.resolve_bindings()
		var _gogo_element_0 := _GogoElement_fbf19920f1bd6529.new(VBox, {"name": "Rose", "width": "100%", "padding": "8px", "background_color": "#344139", "border_color": "#83b698", "border_width": "1px", "border_left_width": "4px"}, {}, [_gogo_element_1], "examples/styling/StyledRose.gogo:6:9", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
