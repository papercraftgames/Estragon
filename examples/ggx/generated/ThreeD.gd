extends "res://examples/ggx/base.gd"
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_3d.gd")
const Native = preload("../../../addons/estragon/runtime/node/native_3d.gd")
const Custom = preload("res://examples/ggx/probe_3d.gd")

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (1),
        (Vector3((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/ggx/ThreeD.gogo:432", value, ["root", 0], func(): value("root",0)) as float),0,0)),
        ((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/ggx/ThreeD.gogo:459", value, ["gap", 0.5], func(): value("gap",0.5)) as float)),
        (1),
        ((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/ggx/ThreeD.gogo:534", value, ["first", 2.0], func(): value("first",2.0)) as float)),
        (1.2),
        (1.0),
        ((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/ggx/ThreeD.gogo:628", make_mesh, [], func(): make_mesh()) as BoxMesh)),
        ((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/ggx/ThreeD.gogo:741", make_mesh, [Color(0.55,0.35,0.9)], func(): make_mesh(Color(0.55,0.35,0.9))) as BoxMesh)),
        (true),
        (on_timeout),
        ((preload("../../../addons/estragon/runtime/composition/state.tres").call_at("examples/ggx/ThreeD.gogo:936", value, ["custom", 7], func(): value("custom",7)) as float)),
        (palette),
        (Vector3(10,20,30)),
        (Vector3(1,2,3))
    )

func _enter_tree() -> void:
    dimension = 3
    palette.changed.connect(on_palette_changed)

func _exit_tree() -> void:
    if palette.changed.is_connected(on_palette_changed): palette.changed.disconnect(on_palette_changed)


signal render_complete

const _GOGO_RENDER_FUNCTIONS_f2dfb42d514ba240 = {
"ordinary": ["_enter_tree", "_exit_tree"],
"reactive": ["build_view"]
}

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_f2dfb42d514ba240 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: float,
        _gogo_value_1: Vector3,
        _gogo_value_2: Variant,
        _gogo_value_3: float,
        _gogo_value_4: Variant,
        _gogo_value_5: Variant,
        _gogo_value_6: Variant,
        _gogo_value_7: Mesh,
        _gogo_value_8: Mesh,
        _gogo_value_9: bool,
        _gogo_value_10: Callable,
        _gogo_value_11: float,
        _gogo_value_12: Gradient,
        _gogo_value_13: Vector3,
        _gogo_value_14: Vector3
    ) -> _GogoElement_f2dfb42d514ba240:
        var _gogo_element_2 := _GogoElement_f2dfb42d514ba240.new("MeshInstance3D", {"name": "Visual", "mesh": _gogo_value_7}, {}, [], "examples/ggx/ThreeD.gogo:10:13", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_1 := _GogoElement_f2dfb42d514ba240.new(Native, {"pixels_per_unit": _gogo_value_3, "name": "First", "width": _gogo_value_4, "height": _gogo_value_5, "depth": _gogo_value_6}, {}, [_gogo_element_2], "examples/ggx/ThreeD.gogo:9:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_4 := _GogoElement_f2dfb42d514ba240.new("MeshInstance3D", {"name": "Visual", "mesh": _gogo_value_8}, {}, [], "examples/ggx/ThreeD.gogo:13:13", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_3 := _GogoElement_f2dfb42d514ba240.new(Native, {"name": "Second"}, {}, [_gogo_element_4], "examples/ggx/ThreeD.gogo:12:9", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_5 := _GogoElement_f2dfb42d514ba240.new("Timer", {"name": "Pulse", "one_shot": _gogo_value_9}, {"timeout": _gogo_value_10}, [], "examples/ggx/ThreeD.gogo:15:9", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_8 := _GogoElement_f2dfb42d514ba240.new("Node3D", {"name": "Nested", "position": _gogo_value_14}, {}, [], "examples/ggx/ThreeD.gogo:18:17", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_7 := _GogoElement_f2dfb42d514ba240.new(Custom, {"name": "Custom", "amount": _gogo_value_11, "palette": _gogo_value_12, "position": _gogo_value_13}, {}, [_gogo_element_8], "examples/ggx/ThreeD.gogo:17:13", null, false)
        _gogo_element_7.resolve_bindings()
        var _gogo_element_6 := _GogoElement_f2dfb42d514ba240.new("Node", {"name": "Boundary"}, {}, [_gogo_element_7], "examples/ggx/ThreeD.gogo:16:9", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_0 := _GogoElement_f2dfb42d514ba240.new(Entry, {"pixels_per_unit": _gogo_value_0, "name": "Entry", "position": _gogo_value_1, "gap": _gogo_value_2}, {}, [_gogo_element_1, _gogo_element_3, _gogo_element_5, _gogo_element_6], "examples/ggx/ThreeD.gogo:8:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
