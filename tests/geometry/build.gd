extends SceneTree
func _initialize():
    var result=preload("res://addons/estragon/editor/build_service.gd").run_build()
    print("LAYOUT02A_BUILD ",JSON.stringify(result))
    if not result.ok: quit(1);return
    var host=load("res://examples/geometry/generated/Geometry.gd").new()
    host.name="Geometry"
    var packed=PackedScene.new()
    var ok=packed.pack(host)==OK and ResourceSaver.save(packed,"res://examples/geometry/Geometry.tscn")==OK
    host.free()
    if ok: print("LAYOUT02A_BUILD_OK")
    quit(0 if ok else 1)
