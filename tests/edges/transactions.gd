extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
const State=preload("res://addons/estragon/runtime/composition/state.tres")
var checks:=0
var failed:=false
func check(ok:bool,label:String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02B_TRANSACTION ",label,": ",ok)
func frames():
    for i in range(8): await process_frame
func _initialize():run.call_deferred()
func run():
    var source='extends Node2D\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")\nconst Grid=preload("res://addons/estragon/runtime/node/grid.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n@bindable var props: Dictionary={"right":20,"bottom":10,"width":80,"height":40}\nfunc build_view() -> Element:\n    return <Entry name="UI" width="600px" height="400px"><Grid name="Grid" columns={2} rows={["1fr"]} width="400px" height="160px"><Box name="A" width="40px" height="30px"/><Box name="B" {...self.props}/></Grid></Entry>\n'
    var result=Compiler.compile(source,"tests/edges/Dynamic.gogo","res://tests/edges/generated/Dynamic.gd")
    var script=GDScript.new()
    script.resource_path="res://tests/edges/generated/Dynamic.gd"
    script.source_code=result.code
    check(result.ok and script.reload()==OK,"actual-path typed edge host")
    var host=script.new()
    root.add_child(host)
    await frames()
    var grid=host.get_node("UI/Grid")
    var b=grid.get_node("B")
    var id=b.get_instance_id()
    check(b.position==Vector2(300,110) and grid.layout.model.flow_indices==[0],"end-only removes actual Grid cell")
    host.props={"left":10,"right":20,"top":5,"bottom":10}
    await frames()
    check(b.position==Vector2(10,5) and b.layout_size==Vector2(370,145) and b.width=="auto","owned width omission plus pair switches atomically")
    for props in [{"left":0,"x":0},{"top":0,"y":0},{"left":0,"right":0,"width":80},{"top":0,"bottom":0,"height":40},{"left":0,"right":"@20px"},{"right":true},{"bottom":"@@10px"},{"right":20,"bottom":10,"column":1},{"right":20,"position":Vector2.ZERO},{"right":20,"top_level":true},{"right":20,"bottom":10,"stretch":1}]:
        print("LAYOUT02B_EXPECTED_BEGIN")
        host.props=props
        await frames()
        print("LAYOUT02B_EXPECTED_END")
        check(b.get_instance_id()==id and b.left==10 and b.right==20 and b.position==Vector2(10,5),"invalid edge transaction retains previous whole view")
    for props in [{"x":0,"right":20,"y":0,"bottom":10},{"left":0,"right":20,"top":0,"bottom":10},{"right":"@20px","bottom":"@16px","width":80,"height":40},{"left":12,"bottom":"@16px","width":80,"height":40},{"row":0,"column":1},{}]:
        host.props=props
        await frames()
        check(b.get_instance_id()==id,"alias/local/app/auto preserves identity")
    check(b.left=="auto" and b.right=="auto" and b.top=="auto" and b.bottom=="auto" and b.x=="auto" and grid.layout.model.flow_indices==[0,1],"omission restores each owned edge and cell")
    host.free()
    await frames()
    check(State.records.is_empty(),"edge computations tear down")
    print("LAYOUT02B_TRANSACTION_ASSERTIONS ",checks," failed=",failed)
    if not failed:print("LAYOUT02B_TRANSACTIONS_OK")
    quit(1 if failed else 0)
