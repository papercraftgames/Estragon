extends SceneTree
func _initialize():
    var result=preload("res://addons/estragon/editor/build_service.gd").run_build()
    print("LAYOUT02_BUILD ",JSON.stringify(result))
    if not result.ok: quit(1);return
    var host=load("res://examples/absolute/generated/Absolute.gd").new()
    host.name="Absolute"
    var packed=PackedScene.new()
    var ok=packed.pack(host)==OK and ResourceSaver.save(packed,"res://examples/absolute/Absolute.tscn")==OK
    host.free()
    print("LAYOUT02_BUILD_OK" if ok else "LAYOUT02_BUILD_FAIL")
    quit(0 if ok else 1)
