extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
const State=preload("res://addons/estragon/runtime/composition/state.tres")
var serial:=0
var checks:=0
var failed:=false
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02_TRANSACTION ",label,": ",ok)
func frames():
    for i in range(8): await process_frame
func compile_host(body: String,extra: String=""):
    var source='extends Node2D\nconst Badge=preload("res://examples/absolute/generated/Badge.gd")\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\nconst Grid=preload("res://addons/estragon/runtime/node/grid.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n@bindable var props: Dictionary={"absolute":true}\n'+extra+'func build_view() -> Element:\n    return '+body+'\n'
    serial+=1
    var output="res://tests/absolute/generated/Dynamic"+str(serial)+".gd"
    var result=Compiler.compile(source,"tests/absolute/Dynamic.gogo",output)
    var script=GDScript.new()
    script.resource_path=output
    script.source_code=result.code
    check(result.ok and script.reload()==OK,"actual-path dynamic desired fixture")
    return script.new()
func _initialize(): run.call_deferred()
func run():
    var host=compile_host('<Entry name="UI"><Grid name="Grid" columns={["1fr"]} rows={["auto"]} width="200px"><Box name="Flow" width="30px" height="20px"/><Box name="Floating" width="40px" height="30px" {...self.props}/></Grid></Entry>')
    root.add_child(host)
    await frames()
    var grid=host.get_node("UI/Grid")
    var child=grid.get_node("Floating")
    check(grid.layout.model.grid_definition.placements.size()==1 and child.absolute,"absolute does not consume bounded Grid reservation")
    for props in [{"absolute":true,"column":0},{"absolute":true,"row_span":2},{"absolute":true,"area":"main"}]:
        print("LAYOUT02_EXPECTED_BEGIN")
        host.props=props
        await frames()
        print("LAYOUT02_EXPECTED_END")
        check(child.absolute and grid.layout.model.grid_definition.placements.size()==1,"atomic absolute/Grid placement conflict")
    host.props={"absolute":false,"column":0,"row":1}
    await frames()
    # This bounded Grid rejects a second row independently of absolute mode.
    check(child.absolute,"bounded Grid rejection preserves mode too")
    host.props={"absolute":true}
    await frames()
    host.free()
    for parent_type in ["Node2D","Node3D","Control","StaticBody2D"]:
        host=compile_host('<Entry name="UI">{<'+parent_type+' name="Boundary"><Box absolute/></'+parent_type+'> if self.invalid else <Box name="Valid"/>}</Entry>','@bindable var invalid: bool=false\n')
        root.add_child(host)
        await frames()
        var valid=host.get_node("UI/Valid")
        print("LAYOUT02_EXPECTED_BEGIN")
        host.invalid=true
        await frames()
        print("LAYOUT02_EXPECTED_END")
        check(host.get_node("UI/Valid")==valid and not host.has_node("UI/Boundary"),"plain/free/native Control/dimension boundary retains prior tree "+parent_type)
        host.invalid=false
        await frames()
        check(host.get_node("UI/Valid")==valid,"scope repair retains identity")
        host.free()
    host=compile_host('<Entry name="UI"><Box name="Parent" width="200px">{[<Box key="b" name="B" absolute={self.floating} width="30px"/>,<Box key="a" name="A" width="20px"/>] if self.reverse else [<Box key="a" name="A" width="20px"/>,<Box key="b" name="B" absolute={self.floating} width="30px"/>]}</Box></Entry>','@bindable var reverse: bool=false\n@bindable var floating: bool=true\n')
    root.add_child(host)
    await frames()
    var a=host.get_node("UI/Parent/A")
    var b=host.get_node("UI/Parent/B")
    for mode in [false,true,false,true]:
        host.reverse=not host.reverse
        host.floating=mode
        await frames()
        check(host.get_node("UI/Parent/A")==a and host.get_node("UI/Parent/B")==b and b.absolute==mode,"keyed reorder and mode retain both native identities")
    host.free()
    host=compile_host('<Entry name="UI"><Grid name="Grid" columns={["1fr"]} rows={["auto"]} width="250px"><Box name="Flow" width="40px" height="20px"/><Badge name="Badge" floating={self.floating}/></Grid></Entry>','@bindable var floating: bool=true\n')
    root.add_child(host)
    await frames()
    var badge=host.get_node("UI/Grid/Badge")
    var button=badge.get_node("Button")
    check(button.absolute and host.get_node("UI/Grid").layout.model.flow_indices==[0],"fresh transparent absolute root consumes no bounded Grid cell")
    print("LAYOUT02_EXPECTED_BEGIN")
    host.floating=false
    await frames()
    print("LAYOUT02_EXPECTED_END")
    check(badge.get_node("Button")==button and button.absolute,"transparent root transition rejects finite Grid overflow before commit")
    host.floating=true
    await frames()
    check(badge.get_node("Button")==button and button.absolute,"transparent root repairs without remount")
    host.free()
    await frames()
    check(State.records.is_empty(),"all scope subscriptions released")
    print("LAYOUT02_TRANSACTION_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02_TRANSACTIONS_OK")
    quit(1 if failed else 0)
