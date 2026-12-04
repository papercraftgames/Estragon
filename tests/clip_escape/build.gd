extends SceneTree

func _initialize() -> void:
	var result = preload("res://addons/estragon/editor/build_service.gd").run_build()
	print(JSON.stringify(result))
	if result.ok: print("CLIP_ESCAPE_BUILD_OK")
	quit(0 if result.ok else 1)
