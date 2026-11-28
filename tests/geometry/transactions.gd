extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
const State=preload("res://addons/estragon/runtime/composition/state.tres")
var checks:=0
var failed:=false
var serial:=0
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02A_TRANSACTION ",label,": ",ok)
func frames():
    for i in range(8): await process_frame
func compile_host(body: String, extra: String=""):
    var source='extends Node2D\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n'+extra+'func build_view() -> Element:\n    return '+body+'\n'
    serial+=1
    var output="res://tests/geometry/generated/Boundary"+str(serial)+".gd"
    var result=Compiler.compile(source,"tests/geometry/Dynamic.gogo",output)
    var script=GDScript.new()
    script.resource_path=output
    script.source_code=result.code
    check(result.ok and script.reload()==OK,"actual-path retained boundary fixture")
    return script.new()
func _initialize(): run.call_deferred()
func run():
    var source='extends Node2D\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\nconst Grid=preload("res://addons/estragon/runtime/node/grid.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n@bindable var props: Dictionary={}\n@bindable var direction: String="grid"\n@bindable var angle: float=0.0\nfunc build_view() -> Element:\n    return <Entry name="UI" width="600px" height="400px"><Grid name="Grid" direction={self.direction} rotation={self.angle} columns={2} rows={["1fr"]} width="400px" height="160px"><Box name="A" width="40px" height="30px"/><Box name="B" {...self.props}/></Grid></Entry>\n'
    var result=Compiler.compile(source,"tests/geometry/Dynamic.gogo","res://tests/geometry/generated/Dynamic.gd")
    var script=GDScript.new()
    script.resource_path="res://tests/geometry/generated/Dynamic.gd"
    script.source_code=result.code
    check(result.ok and script.reload()==OK,"native actual-path semantics")
    var host=script.new()
    root.add_child(host)
    await frames()
    var grid=host.get_node("UI/Grid")
    var b=grid.get_node("B")
    var id=b.get_instance_id()
    host.props={"x":20,"row":0,"column":1}
    await frames()
    check(b.x==20 and b.y=="auto" and grid.layout.model.flow_indices==[0,1],"partial position keeps explicit cell")
    host.props={"x":"@50%","y":10,"width":"25%","height":30}
    await frames()
    check(grid.layout.model.flow_indices==[0] and b.layout_size.x==100,"full detachment removes cell and uses final local size reference")
    for props in [{"absolute":true},{"x":"@@20px"},{"x":true},{"x":20,"y":10,"column":1},{"x":20,"position":Vector2.ZERO},{"x":"@20px","top_level":true},{"x":10,"y":20,"stretch":1}]:
        print("LAYOUT02A_EXPECTED_BEGIN")
        host.props=props
        await frames()
        print("LAYOUT02A_EXPECTED_END")
        check(b.get_instance_id()==id and b.x=="@50%" and b.y==10,"invalid final geometry preserves whole prior view")
    print("LAYOUT02A_EXPECTED_BEGIN")
    host.props={"x":"@50%","y":10,"width":"25%","height":30}
    await frames()
    host.angle=PI/2
    await frames()
    print("LAYOUT02A_EXPECTED_END")
    check(grid.rotation==0 and b.x=="@50%","singular mixed desired transform rejects whole view before commit")
    host.angle=0.2
    await frames()
    check(absf(grid.rotation-0.2)<0.001 and absf(host.get_node("UI").to_local(b.global_position).x-300)<0.02 and b.get_instance_id()==id,"repaired desired affine constraint recovers retained target")
    host.angle=0.0
    host.props={"row":0,"column":1}
    await frames()
    check(b.x=="auto" and b.y=="auto" and b.get_instance_id()==id and grid.layout.model.flow_indices==[0,1],"omission restores authority and placement atomically")
    host.props={"y":0,"width":"@20%"}
    await frames()
    check(b.x=="auto" and b.y==0 and b.layout_size.x==120,"zero cross and app scalar do not detach other coordinate")
    host.props={}
    await frames()
    check(b.width=="auto" and b.y=="auto","omitted owned sizing/coordinate returns to auto")
    for direction in ["row","column","none","grid"]:
        host.direction=direction
        await frames()
        check(b.get_instance_id()==id and grid.direction==direction and b.x=="auto" and b.y=="auto","atomic direction switch retains geometry "+direction)
    host.direction="row"
    await frames()
    print("LAYOUT02A_EXPECTED_BEGIN")
    host.props={"x":20,"grow":1.0}
    await frames()
    print("LAYOUT02A_EXPECTED_END")
    check(b.x=="auto" and b.grow==0,"grow without a real main slot rejects atomically")
    host.props={"y":20,"grow":1.0}
    await frames()
    check(b.x=="auto" and b.y==20 and b.grow==1,"cross authored item keeps eligible main growth")
    host.free()
    await frames()
    for parent_type in ["Node2D","Node3D","Control","StaticBody2D"]:
        var boundary=compile_host('<Entry name="UI">{<'+parent_type+' name="Boundary"><Box x={0}/></'+parent_type+'> if self.invalid else <Box name="Valid"/>}</Entry>','@bindable var invalid: bool=false\n')
        root.add_child(boundary)
        await frames()
        var valid=boundary.get_node("UI/Valid")
        print("LAYOUT02A_EXPECTED_BEGIN")
        boundary.invalid=true
        await frames()
        print("LAYOUT02A_EXPECTED_END")
        check(boundary.get_node("UI/Valid")==valid and not boundary.has_node("UI/Boundary"),"native boundary retains prior tree "+parent_type)
        boundary.invalid=false
        await frames()
        check(boundary.get_node("UI/Valid")==valid,"boundary repair retains identity "+parent_type)
        boundary.free()
    var keyed=compile_host('<Entry name="UI"><Box name="Parent" direction="row" width="200px">{[<Box key="b" name="B" x={0 if self.floating else "auto"} width="30px"/>,<Box key="a" name="A" width="20px"/>] if self.reverse else [<Box key="a" name="A" width="20px"/>,<Box key="b" name="B" x={0 if self.floating else "auto"} width="30px"/>]}</Box></Entry>','@bindable var reverse: bool=false\n@bindable var floating: bool=true\n')
    root.add_child(keyed)
    await frames()
    var a=keyed.get_node("UI/Parent/A")
    var kb=keyed.get_node("UI/Parent/B")
    for mode in [false,true,false,true]:
        keyed.reverse=not keyed.reverse
        keyed.floating=mode
        await frames()
        check(keyed.get_node("UI/Parent/A")==a and keyed.get_node("UI/Parent/B")==kb and a.position.x==(30 if not mode and keyed.reverse else 0) and kb.position.x==(0 if mode or keyed.reverse else 20),"keyed reorder plus explicit/auto retains Nodes and exact slots")
    keyed.free()
    await frames()
    var scoped_source='extends Node2D\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n@bindable var props: Dictionary={"width":"@50%"}\nfunc build_view() -> Element:\n    return <Box {...self.props}/>\n'
    var scoped_result=Compiler.compile(scoped_source,"tests/geometry/Scope.gogo","res://tests/geometry/generated/Scope.gd")
    var scoped_script=GDScript.new()
    scoped_script.resource_path="res://tests/geometry/generated/Scope.gd"
    scoped_script.source_code=scoped_result.code
    check(scoped_result.ok and scoped_script.reload()==OK,"scope probe actual-path semantics")
    var scope_host=scoped_script.new()
    print("LAYOUT02A_EXPECTED_BEGIN")
    root.add_child(scope_host)
    await frames()
    print("LAYOUT02A_EXPECTED_END")
    check(scope_host.get_child_count()==0,"unsupported app scalar scope rejects without mounting local fallback")
    scope_host.props={"width":100}
    await frames()
    check(scope_host.get_child_count()==1 and scope_host.get_child(0).width==100,"scope rejection repairs through existing reactive queue")
    scope_host.free()
    await frames()
    check(State.records.is_empty(),"teardown releases all computations")
    print("LAYOUT02A_TRANSACTION_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02A_TRANSACTIONS_OK")
    quit(1 if failed else 0)
