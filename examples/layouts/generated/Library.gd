extends RefCounted
# Exported bindings belong to this ordinary value instance, never a global registry.
var _GogoLayout_0c0e9d382a8d_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0, Callable(self, "_GogoLayout_0c0e9d382a8d_0_defaults"), {
"areas": ["upper upper", "lowerLeft lowerRight"],
"columns": 2,
"direction": "grid",
"rows": null,
"template": ""
}, "examples/layouts/Library.gogo:3:22")
var _GogoLayout_2d214de8aa6b_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0_, Callable(self, "_GogoLayout_2d214de8aa6b_0_defaults"), {
"area": "upper"
}, "examples/layouts/Library.gogo:4:6")
var _GogoLayout_722c300dfe03_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0_, Callable(self, "_GogoLayout_722c300dfe03_0_defaults"), {
"area": "lowerLeft"
}, "examples/layouts/Library.gogo:5:6")
var _GogoLayout_5a29790a1e16_0 = preload("../../../addons/estragon/runtime/composition/preset.gd").new(_GogoLayout_0_, Callable(self, "_GogoLayout_5a29790a1e16_0_defaults"), {
"area": "lowerRight"
}, "examples/layouts/Library.gogo:5:47")

const _GOGO_RENDER_FUNCTIONS_0b3222551b69a269 = {
"ordinary": [],
"reactive": []
}

var Shared:
	get: return _GogoLayout_0c0e9d382a8d_0

var upper:
	get: return _GogoLayout_2d214de8aa6b_0

var lowerLeft:
	get: return _GogoLayout_722c300dfe03_0

var lowerRight:
	get: return _GogoLayout_5a29790a1e16_0

const _GogoLayout_0 = preload("../../../addons/estragon/runtime/node/grid.gd")

const _GogoLayout_0_ = preload("../../../addons/estragon/runtime/node/box.gd")

func _GogoLayout_0c0e9d382a8d_0_defaults(): return [[["rows", ["1fr","1fr"], "examples/layouts/Library.gogo:3:29"], ["gap", "4px", "examples/layouts/Library.gogo:3:50"], ["padding", "4px", "examples/layouts/Library.gogo:3:60"], ["background_color", "#24364a", "examples/layouts/Library.gogo:3:74"]]]

func _GogoLayout_2d214de8aa6b_0_defaults(): return [[["background_color", "#385975", "examples/layouts/Library.gogo:4:12"]], []]

func _GogoLayout_722c300dfe03_0_defaults(): return [[["background_color", "#49754f", "examples/layouts/Library.gogo:5:16"]]]

func _GogoLayout_5a29790a1e16_0_defaults(): return [[["background_color", "#735f48", "examples/layouts/Library.gogo:5:58"]]]
