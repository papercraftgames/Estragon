extends SceneTree
const Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")
const Box=preload("res://addons/estragon/runtime/node/box.gd")
const Rect=preload("res://addons/estragon/runtime/node/rect.gd")
var checks:=0
var failed:=false
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02A_NATIVE ",label,": ",ok)
func frames():
    for i in range(8): await process_frame
func near(a: float,b: float) -> bool: return absf(a-b)<0.02
func _initialize(): run.call_deferred()
func run():
    var entry=Entry.new()
    entry.width=800
    entry.height=600
    entry.position=Vector2(40,30)
    entry.rotation=0.1
    entry.scale=Vector2(1.1,0.9)
    root.add_child(entry)
    var parent=Box.new()
    parent.width=400
    parent.height=300
    parent.x=20
    parent.y=30
    parent.padding=5
    parent.rotation=0.3
    parent.scale=Vector2(1.2,0.8)
    entry.add_child(parent)
    var child=Rect.new()
    child.x="@25%"
    child.y="@50%"
    child.width="@10%"
    child.height=30
    child.rotation=0.2
    parent.add_child(child)
    await frames()
    check(entry.direction=="none" and parent.direction=="none","neutral default includes Entry")
    check(entry.to_local(child.global_position).is_equal_approx(Vector2(200,300)),"both app axes under actual rotated/scaled native ancestors")
    check(child.layout_size.x==80,"app extent uses Entry border box")
    child.y=20
    await frames()
    var app=entry.to_local(child.global_position)
    check(near(app.x,200) and near(child.position.y,25),"mixed app X/local Y solves one affine constraint")
    child.x=10
    child.y="@120px"
    await frames()
    app=entry.to_local(child.global_position)
    check(near(app.y,120) and near(child.position.x,15),"mixed local X/app Y")
    check(near(child.rotation,0.2),"own native rotation remains owned by Godot")
    child.x="@200px"
    child.y="@100px"
    parent.position+=Vector2(30,40)
    await frames()
    check(entry.to_local(child.global_position).is_equal_approx(Vector2(200,100)),"event-driven ancestor move compensates without layout")
    var scroller=Box.new()
    scroller.width=200
    scroller.height=160
    scroller.horizontal_scroll=true
    scroller.vertical_scroll=true
    entry.add_child(scroller)
    var local=Rect.new()
    local.x=300
    local.y=240
    local.width=100
    local.height=80
    scroller.add_child(local)
    var pinned=Rect.new()
    pinned.x="@100px"
    pinned.y="@100px"
    pinned.width=30
    pinned.height=30
    scroller.add_child(pinned)
    await frames()
    var before=entry.to_local(local.global_position)
    var range_before=scroller.scroll_range
    scroller.scroll_offset=Vector2(80,70)
    await frames()
    check(entry.to_local(pinned.global_position).is_equal_approx(Vector2(100,100)),"app point pinned across inherited scroll translation")
    check(before-entry.to_local(local.global_position)==Vector2(80,70),"local axes scroll naturally")
    check(scroller.scroll_range==range_before,"app compensation cannot feed scroll range")
    var counts=[scroller.layout.model.measure_count,scroller.layout.model.arrange_count,entry.layout.flush_count]
    await frames()
    check(counts==[scroller.layout.model.measure_count,scroller.layout.model.arrange_count,entry.layout.flush_count],"settled app placement is idle")
    var styled=Box.new()
    styled.width=300
    styled.height=200
    styled.padding="@2%"
    styled.border_width="@1%"
    styled.corner_radius="@2%"
    var fixed=Box.new()
    fixed.width=200
    fixed.height=100
    var deep=Rect.new()
    deep.width="@10%"
    deep.height=10
    fixed.add_child(deep)
    styled.add_child(fixed)
    entry.add_child(styled)
    var grid=preload("res://addons/estragon/runtime/node/grid.gd").new()
    grid.width=400
    grid.height=80
    grid.columns=["@10%","1fr"]
    grid.rows=["1fr"]
    grid.add_child(Rect.new())
    grid.add_child(Rect.new())
    entry.add_child(grid)
    await frames()
    check(styled.layout.model.padding==Vector4(16,12,16,12) and styled.layout.model.border==Vector4(8,6,8,6),"app scalar insets resolve physical axes independently")
    check(grid.layout.model.policy_result.columns==[80.0,320.0],"eligible app percentage track uses Entry instead of Grid")
    entry.width=1000
    entry.height=700
    await frames()
    check(styled.layout.model.padding==Vector4(20,14,20,14) and grid.layout.model.policy_result.columns==[100.0,300.0],"app scalar/track dependencies invalidate fixed-size descendants")
    check(near(deep.layout_size.x,100),"application dependencies propagate through fixed intermediate branches")
    var gutters=Box.new()
    gutters.width=400
    gutters.height=300
    gutters.padding=10
    gutters.border_width=2
    gutters.horizontal_scroll=true
    gutters.vertical_scroll=true
    gutters.scrollbar_size="@1%"
    var fraction=Rect.new()
    fraction.x="50%"
    fraction.y="50%"
    fraction.width="25%"
    fraction.height="25%"
    fraction.margin_left=3
    fraction.margin_top=5
    gutters.add_child(fraction)
    entry.add_child(gutters)
    await frames()
    check(fraction.position.is_equal_approx(Vector2(198,151.5)) and fraction.layout_size.is_equal_approx(Vector2(91.5,67.25)),"local final percentages include asymmetric margins/insets and app scalar gutters once")
    var nested=Entry.new()
    nested.width=200
    nested.height=120
    nested.padding=20
    nested.position=Vector2(300,50)
    entry.add_child(nested)
    var scoped=Rect.new()
    scoped.x="@50%"
    scoped.y="@50%"
    scoped.width="@25%"
    scoped.height=20
    nested.add_child(scoped)
    await frames()
    check(scoped.position.is_equal_approx(Vector2(100,60)) and near(scoped.layout_size.x,50),"nearest nested Entry unpadded border box is application")
    nested.width=300
    await frames()
    check(near(scoped.position.x,150) and near(scoped.layout_size.x,75),"nested application resizing is independent of outer Entry")
    var viewport=SubViewport.new()
    viewport.size=Vector2i(320,240)
    root.add_child(viewport)
    var subentry=Entry.new()
    subentry.width="100%"
    subentry.height="100%"
    viewport.add_child(subentry)
    var subchild=Rect.new()
    subchild.x="@50%"
    subchild.y="@50%"
    subchild.width=20
    subchild.height=20
    subentry.add_child(subchild)
    await frames()
    check(subchild.position==Vector2(160,120),"SubViewport Entry uses its own app and viewport context")
    viewport.free()
    child.y=20
    await frames()
    var prior=child.position
    print("LAYOUT02A_EXPECTED_BEGIN")
    parent.rotation=PI/2
    await frames()
    print("LAYOUT02A_EXPECTED_END")
    check(child.position==prior,"unsatisfiable mixed axes retain prior native placement")
    parent.rotation=0.2
    await frames()
    check(near(entry.to_local(child.global_position).x,200) and near(child.position.y,25),"valid native transform event automatically recovers placement")
    var native=preload("res://addons/estragon/runtime/node/native_2d.gd").new()
    native.x="@70px"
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
    check(body.position==Vector2(17,23) and shape.size==Vector2(40,30) and collision.position==Vector2.ZERO and body.get_parent()==native,"mixed Native2D wrapper preserves physics ownership and local geometry")
    native.free()
    var orphan_grid=preload("res://addons/estragon/runtime/node/grid.gd").new()
    orphan_grid.width=200
    orphan_grid.height=40
    orphan_grid.columns=["@10%","1fr"]
    orphan_grid.add_child(Rect.new())
    orphan_grid.add_child(Rect.new())
    var orphan_style=Rect.new()
    orphan_style.corner_radius="@2%"
    print("LAYOUT02A_EXPECTED_BEGIN")
    root.add_child(orphan_grid)
    root.add_child(orphan_style)
    await frames()
    print("LAYOUT02A_EXPECTED_END")
    check(orphan_grid.get_layout_root()==null and orphan_grid.columns[0]=="@10%" and orphan_style.corner_radius=="@2%","native outside-tree app tracks/radii diagnose absent scope and retain authored storage")
    root.remove_child(orphan_grid)
    entry.add_child(orphan_grid)
    await frames()
    check(orphan_grid.layout.model.policy_result.columns==[100.0,100.0],"native app-track scope repairs on attachment without reconstruction")
    orphan_style.free()
    orphan_grid.free()
    var scene=Box.new()
    scene.name="Authored"
    var saved=Rect.new()
    saved.name="Child"
    saved.x=0
    saved.y="auto"
    saved.width="@25%"
    scene.add_child(saved)
    saved.owner=scene
    var packed=PackedScene.new()
    check(packed.pack(scene)==OK and ResourceSaver.save(packed,"res://geometry-roundtrip.tscn")==OK,"native authored scene packs")
    scene.free()
    var restored=load("res://geometry-roundtrip.tscn").instantiate()
    check(restored.get_node("Child").x==0 and restored.get_node("Child").y=="auto" and restored.get_node("Child").width=="@25%","storage preserves explicit zero/auto/exact app spec")
    restored.free()
    entry.free()
    await frames()
    print("LAYOUT02A_NATIVE_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02A_NATIVE_OK")
    quit(1 if failed else 0)
