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
func _initialize(): run.call_deferred()
func run():
    var source='extends Node2D\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\nconst Grid=preload("res://addons/estragon/runtime/node/grid.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n@bindable var props: Dictionary={}\nfunc build_view() -> Element:\n    return <Entry name="UI" width="600px" height="400px"><Grid name="Grid" columns={2} rows={["1fr"]} width="400px" height="160px"><Box name="A" width="40px" height="30px"/><Box name="B" {...self.props}/></Grid></Entry>\n'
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
    for props in [{"absolute":true},{"x":"@@20px"},{"x":true},{"x":20,"y":10,"column":1},{"x":20,"position":Vector2.ZERO},{"x":"@20px","top_level":true}]:
        print("LAYOUT02A_EXPECTED_BEGIN")
        host.props=props
        await frames()
        print("LAYOUT02A_EXPECTED_END")
        check(b.get_instance_id()==id and b.x=="@50%" and b.y==10,"invalid final geometry preserves whole prior view")
    host.props={"row":0,"column":1}
    await frames()
    check(b.x=="auto" and b.y=="auto" and b.get_instance_id()==id and grid.layout.model.flow_indices==[0,1],"omission restores authority and placement atomically")
    host.props={"y":0,"width":"@20%"}
    await frames()
    check(b.x=="auto" and b.y==0 and b.layout_size.x==120,"zero cross and app scalar do not detach other coordinate")
    host.props={}
    await frames()
    check(b.width=="auto" and b.y=="auto","omitted owned sizing/coordinate returns to auto")
    host.free()
    await frames()
    check(State.records.is_empty(),"teardown releases all computations")
    print("LAYOUT02A_TRANSACTION_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02A_TRANSACTIONS_OK")
    quit(1 if failed else 0)
