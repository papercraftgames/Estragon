extends SceneTree
func _initialize():
    var result=preload("res://addons/estragon/editor/build_service.gd").run_build()
    print("TEXT01_BUILD ",JSON.stringify(result))
    if not result.ok: quit(1); return
    var host=load("res://examples/text/generated/TextLayout.gd").new()
    host.name="TextLayout"
    var packed=PackedScene.new()
    var ok=packed.pack(host)==OK and ResourceSaver.save(packed,"res://examples/text/TextLayout.tscn")==OK
    host.free()
    if ok: print("TEXT01_BUILD_OK")
    quit(0 if ok else 1)
