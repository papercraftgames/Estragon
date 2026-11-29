extends SceneTree
const Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")
const Box=preload("res://addons/estragon/runtime/node/box.gd")
const UiButton=preload("res://addons/estragon/runtime/node/button.gd")
const Rect=preload("res://addons/estragon/runtime/node/rect.gd")
var checks:=0
var failed:=false
func frames():
    for i in range(8): await process_frame
func near(a:float,b:float)->bool:return absf(a-b)<0.02
func check(ok:bool,label:String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02B_NATIVE ",label,": ",ok)
func _initialize():run.call_deferred()
func run():
    await containment_native()
    var entry=Entry.new()
    entry.width=400
    entry.height=400
    root.add_child(entry)
    var parent=Box.new()
    parent.width=400
    parent.height=400
    parent.padding=20
    parent.border_width=5
    entry.add_child(parent)
    var child=UiButton.new()
    child.right=20
    child.bottom=20
    child.margin=5
    child.text="A"
    parent.add_child(child)
    await frames()
    check(near(child.position.x+child.layout_size.x,350) and near(child.position.y+child.layout_size.y,350),"intrinsic right/bottom pins final border-box")
    var id=child.get_instance_id()
    child.text="Dynamic longer label"
    child.min_height=80
    await frames()
    check(near(child.position.x+child.layout_size.x,350) and near(child.position.y,270) and child.get_instance_id()==id,"intrinsic text and native minimum changes pin without lag")
    child.min_height=0
    child.left=10
    child.top=10
    await frames()
    check(child.position.is_equal_approx(Vector2(40,40)) and child.layout_size.is_equal_approx(Vector2(310,310)),"local opposing edges allocate both axes")
    var leaf=Rect.new()
    leaf.width="50%"
    leaf.height="50%"
    child.add_child(leaf)
    await frames()
    check(leaf.layout_size.is_equal_approx(Vector2(141,147)),"paired child padding and descendant percentages use allocated content")
    child.left="auto"
    child.top="auto"
    child.right="auto"
    child.bottom="auto"
    await frames()
    check(child.x=="auto" and child.y=="auto" and child.position==Vector2(30,30),"clear only edges restores neutral auto coordinates")
    var frame=Box.new()
    frame.x=100
    frame.y=60
    frame.width=200
    frame.height=200
    frame.scale=Vector2(2,2)
    entry.add_child(frame)
    var app=Rect.new()
    app.width=60
    app.height=40
    app.right="@20px"
    app.bottom="@30px"
    frame.add_child(app)
    await frames()
    check(app.position.is_equal_approx(Vector2(80,115)),"app scale2 exact local80 transposed115")
    app.width=80
    app.height=50
    frame.position+=Vector2(20,10)
    await frames()
    check(near(entry.to_local(app.global_position).x+160,380) and near(entry.to_local(app.global_position).y+100,370),"app ends pin logical corners after size and ancestor changes")
    app.width="auto"
    app.height="auto"
    app.left="@20px"
    app.top="@10px"
    await frames()
    check(app.layout_size.is_equal_approx(Vector2(180,180)) and entry.to_local(app.global_position).is_equal_approx(Vector2(20,10)),"paired app size divides positive containing basis")
    var old_pos=app.position
    var old_size=app.layout_size
    print("LAYOUT02B_EXPECTED_BEGIN")
    frame.rotation=0.2
    await frames()
    print("LAYOUT02B_EXPECTED_END")
    check(app.position==old_pos and app.layout_size==old_size,"unsupported rotated app pair retains usable native geometry")
    frame.scale=Vector2(-1,1)
    await frames()
    check(app.position==old_pos and app.layout_size==old_size,"reversed app pair retains prior usable native geometry")
    print("LAYOUT02B_EXPECTED_BEGIN")
    frame.transform=Transform2D(Vector2.ZERO,Vector2(0,1),frame.position)
    await frames()
    print("LAYOUT02B_EXPECTED_END")
    check(app.position==old_pos and app.layout_size==old_size,"singular app pair retains snapshot without repeated invalidation")
    entry.width=440
    entry.height=420
    await frames()
    check(app.position==old_pos and app.layout_size==old_size,"app resize during unsupported pair preserves native snapshot")
    frame.rotation=0
    frame.scale=Vector2(2,2)
    await frames()
    check(app.layout_size.is_equal_approx(Vector2(200,190)),"same prior valid basis recovers resized app allocation")
    entry.width=400
    entry.height=400
    frame.scale=Vector2(1,1)
    await frames()
    check(app.layout_size.is_equal_approx(Vector2(360,360)),"valid native basis automatically recovers pair allocation")
    app.left="auto"
    app.top="auto"
    app.width=60
    app.height=40
    frame.rotation=0.3
    await frames()
    var affine=entry.global_transform.affine_inverse()*frame.global_transform
    var point=entry.to_local(app.global_position)
    check(near(point.x+affine.x.x*60,380) and near(point.y+affine.y.y*40,370),"rotated single app ends use projected logical corners")
    app.bottom="auto"
    app.y=20
    await frames()
    point=entry.to_local(app.global_position)
    check(near(point.x+affine.x.x*60,380) and near(app.position.y,20),"app right with local Y solves mixed affine translation")
    app.right="auto"
    app.y="auto"
    app.x=10
    app.bottom="@30px"
    await frames()
    point=entry.to_local(app.global_position)
    check(near(app.position.x,10) and near(point.y+affine.y.y*40,370),"local X with app bottom solves transposed mixed constraint")
    frame.free()
    var nested=Entry.new()
    nested.width=200
    nested.height=120
    nested.padding=20
    entry.add_child(nested)
    var scoped=Rect.new()
    scoped.right="@10%"
    scoped.bottom="@10%"
    scoped.width=30
    scoped.height=20
    nested.add_child(scoped)
    await frames()
    check(scoped.position.is_equal_approx(Vector2(150,88)),"nearest Entry unpadded app far edges")
    var scroll=Box.new()
    scroll.width=200
    scroll.height=160
    scroll.horizontal_scroll=true
    scroll.vertical_scroll=true
    entry.add_child(scroll)
    var local=Rect.new()
    local.right=-200
    local.bottom=-150
    local.width=50
    local.height=40
    scroll.add_child(local)
    var pinned=Rect.new()
    pinned.right="@20px"
    pinned.bottom="@20px"
    pinned.width=30
    pinned.height=30
    scroll.add_child(pinned)
    await frames()
    var range_before=scroll.scroll_range
    var before=local.global_position
    scroll.scroll_offset=Vector2(80,70)
    await frames()
    check(pinned.global_position.is_equal_approx(Vector2(350,350)) and before-local.global_position==Vector2(80,70) and range_before==scroll.scroll_range,"local end scroll and app end pin cannot feed ranges")
    var counts=[entry.layout.flush_count,pinned.layout.model.measure_count,pinned.layout.model.arrange_count]
    await frames()
    check(counts==[entry.layout.flush_count,pinned.layout.model.measure_count,pinned.layout.model.arrange_count],"settled edge geometry is idle")
    var viewport=SubViewport.new()
    viewport.size=Vector2i(320,240)
    root.add_child(viewport)
    var subentry=Entry.new()
    subentry.width="100%"
    subentry.height="100%"
    viewport.add_child(subentry)
    var subchild=Rect.new()
    subchild.right="@10%"
    subchild.bottom="@10%"
    subchild.width=30
    subchild.height=20
    subentry.add_child(subchild)
    await frames()
    check(subchild.position.is_equal_approx(Vector2(258,196)),"SubViewport application end anchors are independently bounded")
    viewport.free()
    var borrowed=Rect.new()
    borrowed.width=60
    borrowed.height=40
    borrowed.right=10
    borrowed.bottom=15
    entry.add_child(borrowed)
    borrowed.owner=entry
    var hosts=preload("res://addons/estragon/runtime/node/internal/composition_hosts.tres")
    var claim=RefCounted.new()
    hosts.replace_projection(claim,{borrowed.get_instance_id():[borrowed,parent]},{parent.get_instance_id():[weakref(borrowed)]})
    await frames()
    check(borrowed.get_parent()==entry and borrowed.owner==entry and borrowed.global_position.is_equal_approx(parent.to_global(Vector2(305,320))),"bounded borrowed edge uses logical content while preserving native parent owner")
    hosts.replace_projection(claim,{}, {})
    borrowed.free()
    var fragment=Box.new()
    var saved=Rect.new()
    saved.name="Saved"
    saved.right=0
    saved.bottom="@16px"
    saved.top="auto"
    fragment.add_child(saved)
    saved.owner=fragment
    var pack=PackedScene.new()
    check(pack.pack(fragment)==OK and ResourceSaver.save(pack,"res://edge-roundtrip.tscn")==OK,"native authored edge scene saves")
    fragment.free()
    var restored=load("res://edge-roundtrip.tscn").instantiate()
    check(restored.get_node("Saved").right==0 and restored.get_node("Saved").bottom=="@16px" and restored.get_node("Saved").top=="auto","roundtrip preserves explicit0/auto/exact app edge")
    restored.free()
    entry.free()
    await frames()
    print("LAYOUT02B_NATIVE_ASSERTIONS ",checks," failed=",failed)
    if not failed:print("LAYOUT02B_NATIVE_OK")
    quit(1 if failed else 0)

func containment_native():
    var entry=Entry.new()
    entry.width=800
    entry.height=600
    root.add_child(entry)
    var parent=Box.new()
    entry.add_child(parent)
    var button=UiButton.new()
    button.padding=0
    button.font_size=12
    button.text="Auto"
    button.min_width=80
    button.min_height=30
    button.right=20
    button.bottom=10
    parent.add_child(button)
    await frames()
    check(parent.layout_size==Vector2(100,40) and button.layout_size==Vector2(80,30) and button.position==Vector2.ZERO,"#241 real intrinsic Button min80x30 contains trailing insets100x40")
    var identity=button.get_instance_id()
    var events=[0]
    button.pressed.connect(func():events[0]+=1)
    for down in [true,false]:
        var event=InputEventMouseButton.new()
        event.position=button.get_global_transform_with_canvas()*Vector2(20,15)
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=down
        Input.parse_input_event(event)
        await frames()
    check(events[0]==1 and button.has_focus(),"#241 actual pointer and native focus in an auto parent")
    button.text="Native intrinsic content grows beyond the minimum"
    await frames()
    check(button.layout_size.x>80 and near(parent.layout_size.x,button.layout_size.x+20) and near(button.position.x,0) and button.get_instance_id()==identity and button.has_focus(),"#241 text growth updates auto parent and pins trailing edge with retained focus")
    button.text="Auto"
    await frames()
    check(parent.layout_size==Vector2(100,40),"#241 intrinsic text shrink releases previous natural floor")
    button.visible=false
    await frames()
    check(parent.layout_size==Vector2.ZERO,"#241 hidden positioned child stops contributing")
    button.visible=true
    await frames()
    button.margin=3
    parent.padding=5
    parent.border_width=2
    await frames()
    check(parent.layout_size==Vector2(120,60) and button.position==Vector2(10,10),"#241 native margins and insets counted once")
    button.right="auto"
    button.bottom="auto"
    await frames()
    check(parent.layout_size==Vector2(100,50) and button.position==Vector2(10,10),"#241 clear edge authority shrinks native parent")
    parent.padding=0
    parent.border_width=0
    button.margin=0
    button.x=100
    button.y=50
    await frames()
    check(parent.layout_size==Vector2(180,80) and button.position==Vector2(100,50),"#241 native local offset geometry180x80")
    button.x="@100px"
    await frames()
    check(parent.layout_size==Vector2(0,80) and near(button.global_position.x,100),"#241 only positional app X opts out; local Y remains")
    button.x=100
    button.y="@50px"
    await frames()
    check(parent.layout_size==Vector2(180,0),"#241 app Y opt-out transposes independently")
    button.y=50
    parent.width=150
    await frames()
    check(parent.layout_size==Vector2(150,80) and button.position==Vector2(100,50),"#241 authored parent width wins over local intrinsic bound")
    parent.width="auto"
    parent.remove_child(button)
    button.free()
    await frames()
    check(parent.layout_size==Vector2.ZERO,"#241 removal releases all local containment")
    var paired=Box.new()
    paired.left=10
    paired.right=20
    paired.top=5
    paired.bottom=15
    var leaf=Rect.new()
    leaf.width=80
    leaf.height=30
    paired.add_child(leaf)
    parent.add_child(paired)
    await frames()
    check(parent.layout_size==Vector2(110,50) and paired.layout_size==Vector2(80,30) and paired.position==Vector2(10,5),"#241 native opposing anchors contain independent descendants110x50")
    leaf.width=140
    leaf.height=60
    await frames()
    check(parent.layout_size==Vector2(170,80) and paired.layout_size==Vector2(140,60),"#241 paired descendant growth updates both auto axes")
    leaf.width=40
    leaf.height=10
    await frames()
    check(parent.layout_size==Vector2(70,30) and paired.layout_size==Vector2(40,10),"#241 paired descendant shrink never retains stretched allocation")
    leaf.queue_free()
    await frames()
    check(parent.layout_size==Vector2(30,20) and paired.layout_size==Vector2.ZERO,"#241 empty native pair retains only independent anchors")
    var counts=[entry.layout.flush_count,parent.layout.model.measure_count,paired.layout.model.measure_count]
    await frames()
    check(counts==[entry.layout.flush_count,parent.layout.model.measure_count,paired.layout.model.measure_count],"#241 auto containment settles without repeat layout")
    for axis in range(2):
        for strategy in ["stack","wrap","grid","none"]:
            var group=preload("res://addons/estragon/runtime/node/grid.gd").new() if strategy=="grid" else Box.new()
            if strategy=="grid":
                group.columns=1
                group.horizontal_align="start"
                group.vertical_align="start"
            elif strategy!="none":
                group.direction="row" if axis==0 else "column"
                group.wrap=strategy=="wrap"
            entry.add_child(group)
            var first=Rect.new()
            first.width=80 if axis==0 else 30
            first.height=30 if axis==0 else 80
            var overlay=Rect.new()
            overlay.width=40 if axis==0 else 20
            overlay.height=20 if axis==0 else 40
            overlay.set(["x","y"][axis],200)
            group.add_child(first)
            group.add_child(overlay)
            await frames()
            var expected=Vector2(240,50 if strategy=="grid" else 30) if axis==0 else Vector2(30,240)
            check(group.layout_size==expected and group.layout.model.flow_indices==([0,1] if strategy in ["none","grid"] else [0]),"#241 actual native local containment without phantom slots "+strategy+str(axis))
            overlay.set(["x","y"][axis],"@200px")
            await frames()
            expected[axis]=80
            check(group.layout_size==expected and first.position==Vector2.ZERO,"#241 native app-axis switch preserves other geometry "+strategy+str(axis))
            group.free()
            await frames()
    var scalar=Box.new()
    var scalar_child=Rect.new()
    scalar_child.x=10
    scalar_child.width="@10%"
    scalar_child.height=30
    scalar.add_child(scalar_child)
    entry.add_child(scalar)
    await frames()
    check(scalar.layout_size==Vector2(90,30) and scalar_child.layout_size==Vector2(80,30),"#241 independently referenced scalar app percentage retains local containment")
    scalar_child.x="auto"
    await frames()
    check(scalar.layout_size==Vector2(80,30),"#241 scalar app dimensions alone retain ordinary native flow")
    entry.free()
    await frames()
