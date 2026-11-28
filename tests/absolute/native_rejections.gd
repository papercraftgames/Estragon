extends SceneTree
const Box=preload("res://addons/estragon/runtime/node/box.gd")
const Entry=preload("res://addons/estragon/runtime/node/estragon_2d.gd")
var checks:=0
var failed:=false
func check(ok: bool,label: String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02_NATIVE_REJECTION ",label,": ",ok)
func frames():
    for i in range(8): await process_frame
func _initialize(): run.call_deferred()
func run():
    var node=Box.new()
    node.grow=1
    node.absolute=true
    check(not node.absolute and node.grow==1,"native conflicting absolute assignment rejected")
    node.grow=0
    node.absolute=true
    node.grow=1
    node.stretch=1
    node.align_self="end"
    check(node.absolute and node.grow==0 and node.stretch==0 and node.align_self=="auto","native Inspector flow policy conflicts reject")
    node.free()
    var entry=Entry.new()
    entry.absolute=true
    root.add_child(entry)
    await frames()
    check(not entry.absolute,"independent Entry context rejects")
    var plain=Node2D.new()
    node=Box.new()
    node.absolute=true
    plain.add_child(node)
    entry.add_child(plain)
    await frames()
    check(not node.absolute,"plain Node boundary rejects after attachment")
    node=Box.new()
    node.absolute=true
    check(node.absolute,"outside tree construction valid until scope known")
    root.add_child(node)
    await frames()
    check(not node.absolute,"independent native participant cannot borrow ancestor viewport")
    node.free()
    entry.free()
    print("LAYOUT02_NATIVE_REJECTION_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02_NATIVE_REJECTIONS_OK")
    quit(1 if failed else 0)
