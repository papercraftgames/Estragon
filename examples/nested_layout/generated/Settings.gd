extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const HBox = preload("../../../addons/estragon/runtime/node/hbox.gd")
const _GogoImport_0 = preload("../../../addons/estragon/runtime/node/button.gd")
func exit() -> void:
	get_tree().quit()
func build_view() -> Element:
	return _GogoFactories_0._gogo_build_0((self.exit))

signal render_complete

const _GOGO_RENDER_FUNCTIONS_a6e4eef21bad2300 = {
"ordinary": ["exit"],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_a6e4eef21bad2300 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0(_gogo_value_0: Callable) -> _GogoElement_a6e4eef21bad2300:
		var _gogo_element_1 := _GogoElement_a6e4eef21bad2300.new(_GogoImport_0, {"text": "Exit"}, {"pressed": _gogo_value_0}, [], "examples/nested_layout/Settings.gogo:8:15", null, false)
		_gogo_element_1.resolve_bindings()
		var _gogo_element_0 := _GogoElement_a6e4eef21bad2300.new(HBox, {}, {}, [_gogo_element_1], "examples/nested_layout/Settings.gogo:8:9", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
