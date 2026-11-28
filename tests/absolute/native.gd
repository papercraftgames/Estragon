extends SceneTree
const Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")
const Box=preload("res://addons/estragon/runtime/node/box.gd")
const Grid=preload("res://addons/estragon/runtime/node/grid.gd")
const Rect=preload("res://addons/estragon/runtime/node/rect.gd")
var checks:=0
var failed:=false
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02_NATIVE ",label,": ",ok)
func frames():
    for i in range(8): await process_frame
func _initialize(): run.call_deferred()
func run():
    var entry=Entry.new()
    entry.width=800
    entry.height=600
    root.add_child(entry)
    for direction in ["row","column","grid"]:
        var parent=Grid.new() if direction=="grid" else Box.new()
        parent.direction=direction
        parent.width=400
        parent.height=400
        parent.padding=20
        parent.border_width=5
        parent.gap=10
        var flow=Rect.new()
        flow.width=40
        flow.height=30
        var floating=Rect.new()
        floating.absolute=true
        floating.width="25%"
        floating.height="25%"
        floating.x="50%"
        floating.y="50%"
        floating.rotation=0.1
        floating.scale=Vector2(1.1,0.9)
        floating.z_index=-1
        parent.add_child(flow)
        parent.add_child(floating)
        entry.add_child(parent)
        await frames()
        check(floating.position==Vector2(200,200) and floating.layout_size==Vector2(87.5,87.5),"final border content "+direction)
        check(is_equal_approx(floating.rotation,0.1) and floating.scale.is_equal_approx(Vector2(1.1,0.9)) and floating.z_index==-1,"native transforms preserved "+direction)
        var id=floating.get_instance_id()
        floating.absolute=false
        await frames()
        check(not floating.layout.model.absolute and parent.layout.model.flow_indices==[0,1],"flow mode "+direction)
        floating.absolute=true
        parent.move_child(floating,0)
        await frames()
        check(floating.get_instance_id()==id and parent.layout.model.flow_indices==[1],"mode and reorder identity "+direction)
        var counters=[parent.layout.model.measure_count,parent.layout.model.arrange_count]
        await frames()
        check(counters==[parent.layout.model.measure_count,parent.layout.model.arrange_count],"idle quiet "+direction)
        parent.free()
    var scroller=Box.new()
    scroller.width=200
    scroller.height=160
    scroller.horizontal_scroll=true
    scroller.vertical_scroll=true
    var floating=Rect.new()
    floating.absolute=true
    floating.width="50%"
    floating.height="50%"
    floating.x=300
    floating.y=240
    scroller.add_child(floating)
    entry.add_child(scroller)
    await frames()
    check(floating.layout_size==Vector2(94,74),"reserved gutters are final percentage reference")
    check(scroller.scroll_range==Vector2(206,166),"positive overflow drives both scroll ranges")
    scroller.scroll_offset=Vector2(100,80)
    await frames()
    check(floating.global_position.is_equal_approx(scroller.global_position+Vector2(200,160)),"scroll content translation once")
    scroller.free()
    var native=preload("res://addons/estragon/runtime/node/native_2d.gd").new()
    native.absolute=true
    native.x=70
    native.y=60
    var body=StaticBody2D.new()
    body.position=Vector2(17,23)
    var collision=CollisionShape2D.new()
    var shape=RectangleShape2D.new()
    shape.size=Vector2(40,30)
    collision.shape=shape
    body.add_child(collision)
    native.add_child(body)
    entry.add_child(native)
    await frames()
    check(body.position==Vector2(17,23) and shape.size==Vector2(40,30) and collision.position==Vector2.ZERO,"Native2D wrapper preserves native physics child geometry")
    check(body.get_parent()==native and collision.get_parent()==body,"native physics parenting untouched")
    native.free()
    var authored=Box.new()
    authored.name="Authored"
    authored.width=220
    authored.height=180
    var child=Rect.new()
    child.name="Floating"
    child.absolute=true
    child.x="50%"
    child.y="25%"
    child.width="25%"
    child.height=20
    authored.add_child(child)
    child.owner=authored
    var packed=PackedScene.new()
    check(packed.pack(authored)==OK and ResourceSaver.save(packed,"res://absolute-roundtrip.tscn")==OK,"authored native scene pack")
    authored.free()
    var restored=load("res://absolute-roundtrip.tscn").instantiate()
    entry.add_child(restored)
    await frames()
    child=restored.get_node("Floating")
    check(child.absolute and child.x=="50%" and child.width=="25%" and child.position==Vector2(110,45) and child.layout_size.x==55,"native pack/reload preserves mode and length specs")
    check(child.owner==restored,"native authored owner preserved")
    child.hide()
    await frames()
    check(restored.layout.model.children.is_empty(),"hidden absolute omitted from layout participation")
    child.show()
    await frames()
    check(restored.layout.model.children.size()==1 and child.absolute,"show restores same absolute child")
    restored.free()
    entry.free()
    print("LAYOUT02_NATIVE_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02_NATIVE_OK")
    quit(1 if failed else 0)
