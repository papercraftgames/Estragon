extends Node3D

const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Anim = preload("Anim.gd")

func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(self,
        (BoxMesh.new()),
        (self.cube),
        (Vector3(0, 0.65, 4)),
        (Vector3(-40, -25, 0))
    )

signal render_complete

signal cube_changed(previous: MeshInstance3D, value: MeshInstance3D)
var cube: MeshInstance3D = null:
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"cube_changed")
        return cube if is_instance_valid(cube) else null

const _GOGO_COMPONENT_IDSOBSERVED_a073caa638ff69fb = true
const _GOGO_COMPONENT_IDS_a073caa638ff69fb = {"cube": "MeshInstance3D",}

const _GOGO_RENDER_FUNCTIONS_a073caa638ff69fb = {
"ordinary": [],
"reactive": ["build_view"]
}

const _GogoProject_0 = preload("Anim.gd")

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_a073caa638ff69fb = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_id_owner: Object,
        _gogo_value_0: Mesh,
        _gogo_value_1: Node3D,
        _gogo_value_2: Vector3,
        _gogo_value_3: Vector3
    ) -> _GogoElement_a073caa638ff69fb:
        var _gogo_element_1 := _GogoElement_a073caa638ff69fb.new("MeshInstance3D", {"mesh": _gogo_value_0}, {}, [], "examples/core_reactivity/AnimatedTarget.gogo:8:9", null, false, "a2be014274ed78cee361d6914309ba5419a774c17c7fb411d41a85e47681abc1|190,7,8|239,7,57|examples/core_reactivity/AnimatedTarget.gogo")
        _gogo_element_1.component_id = "cube"
        _gogo_element_1.declaration_owner = weakref(_gogo_id_owner)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_2 := _GogoElement_a073caa638ff69fb.new(_GogoProject_0, {"target": _gogo_value_1}, {}, [], "examples/core_reactivity/AnimatedTarget.gogo:9:9", null, false, "a2be014274ed78cee361d6914309ba5419a774c17c7fb411d41a85e47681abc1|248,8,8|275,8,35|examples/core_reactivity/AnimatedTarget.gogo")
        _gogo_element_2.resolve_bindings()
        var _gogo_element_3 := _GogoElement_a073caa638ff69fb.new("Camera3D", {"position": _gogo_value_2, "current": true}, {}, [], "examples/core_reactivity/AnimatedTarget.gogo:10:9", null, false, "a2be014274ed78cee361d6914309ba5419a774c17c7fb411d41a85e47681abc1|284,9,8|335,9,59|examples/core_reactivity/AnimatedTarget.gogo")
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_a073caa638ff69fb.new("DirectionalLight3D", {"rotation_degrees": _gogo_value_3}, {}, [], "examples/core_reactivity/AnimatedTarget.gogo:11:9", null, false, "a2be014274ed78cee361d6914309ba5419a774c17c7fb411d41a85e47681abc1|344,10,8|406,10,70|examples/core_reactivity/AnimatedTarget.gogo")
        _gogo_element_4.resolve_bindings()
        var _gogo_element_0 := _GogoElement_a073caa638ff69fb.new("Node3D", {}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_3, _gogo_element_4], "examples/core_reactivity/AnimatedTarget.gogo:7:12", null, false, "a2be014274ed78cee361d6914309ba5419a774c17c7fb411d41a85e47681abc1|173,6,11|420,11,13|examples/core_reactivity/AnimatedTarget.gogo")
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
