extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
var failed:=false
var checks:=0
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02_FRONTEND ",label,": ",ok)
func _initialize():
    var header='extends Node2D\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\n@bindable var floating: bool=true\n'
    for expression in ['<Box absolute/>','<Box absolute={self.floating} x="50%" width="25%"/>','<Box absolute grow={1.0} {...{"absolute":false}}/>']:
        var result=Compiler.compile(header+'func view(): return '+expression+'\n',"tests/absolute/Probe.gogo","res://tests/absolute/generated/Probe.gd")
        check(result.ok,"lexical Bool "+expression)
        if not result.ok:
            for d in result.diagnostics: print(d.format())
    for expression in ['<Box absolute="true"/>','<Box absolute={2}/>','<Box absolute grow={1.0}/>','<Box stretch={1} absolute/>','<Box absolute align_self="end"/>','<Box absolute position={Vector2.ZERO}/>','<Box absolute area="main"/>','<Entry absolute/>','<Node2D absolute/>','<Node3D absolute/>','<Control absolute/>']:
        var result=Compiler.compile(header+'func view(): return '+expression+'\n',"tests/absolute/Bad.gogo","res://tests/absolute/generated/Bad.gd")
        check(not result.ok and not result.diagnostics.is_empty() and result.diagnostics[0].span.start.line==5,"mapped rejection "+expression)
    print("LAYOUT02_FRONTEND_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02_FRONTEND_OK")
    quit(1 if failed else 0)
