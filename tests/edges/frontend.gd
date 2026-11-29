extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
var checks:=0
var failed:=false
func check(ok:bool,label:String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02B_FRONTEND ",label,": ",ok)
func _initialize():
    var header='extends Node2D\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\nconst Spatial=preload("res://addons/estragon/runtime/node/component_3d.gd")\n'
    for body in ['<Box right="20px" bottom="@16px"/>','<Box left={0} right={0} top="10%" bottom="10%"/>','<Box x={0} right="20px"/>','<Box y={0} bottom="@20px"/>','<Box left="auto" right="@-1e2px"/>']:
        var result=Compiler.compile(header+'func view(): return '+body+'\n',"tests/edges/Probe.gogo","res://tests/edges/generated/Probe.gd")
        # y/local plus app bottom is the intentional same-axis mixed-space rejection.
        check(result.ok if not body.contains('y={0}') else not result.ok,"literal contract "+body)
    for body in ['<Box x={0} left={0}/>','<Box y={0} top={0}/>','<Box left={0} right={0} width="10px"/>','<Box top={0} bottom={0} height="10px"/>','<Box left="@0px" right={0}/>','<Box right="@auto"/>','<Box bottom="@@10px"/>','<Box right={true}/>','<Spatial right={0}/>','<Control left="20px"/>','<Entry right={0}/>','<Box right={0} bottom={0} column={0}/>']:
        var result=Compiler.compile(header+'func view(): return '+body+'\n',"tests/edges/Bad.gogo","res://tests/edges/generated/Bad.gd")
        check(not result.ok and not result.diagnostics.is_empty() and result.diagnostics[0].span.start.line==5,"mapped conflict/context "+body)
    print("LAYOUT02B_FRONTEND_ASSERTIONS ",checks," failed=",failed)
    if not failed:print("LAYOUT02B_FRONTEND_OK")
    quit(1 if failed else 0)
