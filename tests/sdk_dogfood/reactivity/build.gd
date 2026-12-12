extends SceneTree

const Compiler = preload("res://addons/estragon/compiler/compiler.gd")

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reactivity/generated"))
	for stem in ["FixtureStatus","Fixture","Conflict","LeafContext"]:
		var path: String = "res://reactivity/"+stem+".gogo"
		var output: String = "res://reactivity/generated/"+stem+".gd"
		var result = Compiler.compile(FileAccess.get_file_as_string(path),path,output)
		if not result.ok:
			for diagnostic in result.diagnostics: printerr(diagnostic.format())
			quit(1)
			return
		var file := FileAccess.open(output,FileAccess.WRITE)
		file.store_string(result.code)
		file.close()
	print("SDK292_REACTIVITY_BUILD_OK")
	quit(0)
