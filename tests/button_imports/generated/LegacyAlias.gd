extends Node2D
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const UiButton = preload("../../../addons/estragon/runtime/node/button.gd")
# Compatibility proof only: an old user's explicit alias remains an ordinary import.
var clicks: int = 0
func pressed(): clicks += 1
func build_view() -> Element:
	return _GogoFactories_0._gogo_build_0((pressed))

signal render_complete

const _GOGO_RENDER_FUNCTIONS_891f68c764b86035 = {
"ordinary": ["pressed"],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
	preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_891f68c764b86035 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

	static func _gogo_build_0(_gogo_value_0: Callable) -> _GogoElement_891f68c764b86035:
		var _gogo_element_0 := _GogoElement_891f68c764b86035.new(UiButton, {"name": "OldUserAlias", "text": "Explicit old alias"}, {"pressed": _gogo_value_0}, [], "tests/button_imports/LegacyAlias.gogo:8:9", null, false)
		_gogo_element_0.resolve_bindings()
		return _gogo_element_0
