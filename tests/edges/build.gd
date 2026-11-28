extends SceneTree
func _initialize():
    var result=preload("res://addons/estragon/editor/build_service.gd").run_build()
    print("LAYOUT02B_BUILD ",JSON.stringify(result))
    if result.ok:print("LAYOUT02B_BUILD_OK")
    quit(0 if result.ok else 1)
