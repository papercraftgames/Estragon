extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
var checks:=0
var failed:=false
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02A_FRONTEND ",label,": ",ok)
func _initialize():
    var header='extends Node2D\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\nconst Spatial=preload("res://addons/estragon/runtime/node/component_3d.gd")\n@bindable var props: Dictionary={}\n'
    for body in ['<Box/>','<Box direction="none" wrap gap="10px"/>','<Box x="auto" y={0} width="@50%"/>','<Box x="@-2.5in" y="@1e2px" padding="@10%" corner_radius="@2%"/>','<Box x="@10vw" {...self.props}/>']:
        var result=Compiler.compile(header+'func view(): return '+body+'\n',"tests/geometry/Probe.gogo","res://tests/geometry/generated/Probe.gd")
        check(result.ok,"typed sole grammar "+body)
        if not result.ok:
            for d in result.diagnostics: print(d.format())
    for body in ['<Box absolute/>','<Box x="@@10px"/>','<Box y="@ 10px"/>','<Box width="@auto"/>','<Box width="@1fr"/>','<Spatial width="@50%"/>','<Spatial x="@2px"/>','<Box x={0} position={Vector2.ZERO}/>','<Box x={0} y={0} area="cell"/>','<Node2D x="@20px"/>']:
        var result=Compiler.compile(header+'func view(): return '+body+'\n',"tests/geometry/Bad.gogo","res://tests/geometry/generated/Bad.gd")
        check(not result.ok and not result.diagnostics.is_empty() and result.diagnostics[0].span.start.line==5,"mapped unsupported "+body)
    print("LAYOUT02A_FRONTEND_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02A_FRONTEND_OK")
    quit(1 if failed else 0)
