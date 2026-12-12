extends SceneTree
## Dedicated isolated project only. The outer harness counts native diagnostics;
## this test never suppresses errors or requires Logger on old engines.
const Build = preload("res://addons/estragon/editor/build_service.gd")
const Compiler = preload("res://addons/estragon/compiler/compiler.gd")
const Validation = preload("res://addons/estragon/compiler/script_validation.gd")
var _failed := false
var _checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, message: String) -> bool:
	_checks += 1
	if not value:
		_failed = true
		push_error("Native publication: " + message)
	return value

func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _config(folder: String) -> void:
	_write("res://gogo.config.json", JSON.stringify({"version": 1, "source_roots": [folder]}))

func _build() -> Dictionary:
	var report := Build.run_build()
	if report.ok:
		_check(report.isolated_preflight.status == ("PASS" if Validation.supports_isolated_path() else "BLOCKED"), "preflight capability is separate from actual publication success")
	return report

func _run() -> void:
	var mode: String = OS.get_cmdline_user_args()[0]
	if mode == "registered": _registered()
	elif mode == "fresh_failure": _fresh_failure()
	elif mode == "sdk_qa": await _sdk_qa()
	else: _dependencies(mode == "rollback")
	var minimum := {"registered": 7, "positive": 11, "rollback": 15, "fresh_failure": 5, "sdk_qa": 30}
	_check(_checks >= minimum[mode], "all publication phases executed")
	print("Native publication assertions: ", _checks)
	if not _failed: print("ESTRAGON_NATIVE_PUBLICATION_OK")
	quit(1 if _failed else 0)

func _registered() -> void:
	_config("ui")
	var path := "res://ui/generated/Registered.gd"
	var cached = load(path)
	var live = cached.new()
	live.state = 17
	_write("res://ui/Registered.gogo", "class_name EstragonPublicationProbe\nextends RefCounted\nvar state: int = 1\nfunc value() -> int: return 2\n")
	var report := _build()
	if not _check(report.ok, "registered publication validates: " + str(report.diagnostics)): return
	_check(load(path) == cached and cached.new().value() == 2, "registered Script identity and fresh bytecode")
	_check(live.state == 17 and live.value() == 2, "registered live state survives publication")
	var source: String = cached.source_code
	var timestamp := FileAccess.get_modified_time(path)
	_write(path + ".uid", "uid://c01epreserved\n")
	# Source equality is not bytecode freshness: a cached Script can have its
	# source reset without reloading the previously compiled implementation.
	cached.source_code = source.replace("return 2", "return 91")
	_check(cached.reload(true) == OK and live.value() == 91, "stale bytecode fixture established")
	cached.source_code = source
	report = _build()
	_check(report.ok and report.changed.is_empty() and cached.source_code == source and live.value() == 2, "unchanged publication refreshes actual cached bytecode")
	_check(FileAccess.get_modified_time(path) == timestamp and FileAccess.get_file_as_string(path + ".uid") == "uid://c01epreserved\n", "no-op preserves bytes/timestamp/UID")

func _dependencies(rollback: bool) -> void:
	_config("dependency")
	var a := "res://dependency/A.gogo"
	var b := "res://dependency/B.gogo"
	_write(a, "extends RefCounted\nfunc value() -> int: return 1\n")
	_write(b, 'extends RefCounted\nconst Peer = preload("A.gd")\nvar state: int = 1\nfunc value() -> int: return Peer.new().value()\n')
	var report := _build()
	if not _check(report.ok, "fresh dependency publication: " + str(report.diagnostics)): return
	var path := "res://dependency/generated/B.gd"
	var cached = load(path)
	var live = cached.new()
	live.state = 17
	_check(live.value() == 1, "initial dependent bytecode")
	var old_source: String = cached.source_code
	var old_file := FileAccess.get_file_as_string(path)
	var old_map := FileAccess.get_file_as_string(path + ".map.json")
	var timestamp := FileAccess.get_modified_time(path)
	_write(a, 'extends RefCounted\nfunc value() -> String: return "latest"\n')
	if rollback:
		report = _build()
		if not _check(not report.ok and not report.diagnostics.is_empty() and report.changed.is_empty(), "changed dependency rejects stale dependent type"): return
		_check(FileAccess.get_file_as_string(path) == old_file and FileAccess.get_file_as_string(path + ".map.json") == old_map, "failed transaction restores code and map")
		_check(FileAccess.get_modified_time(path) == timestamp, "failed transaction restores timestamp")
		_check(load(path) == cached and cached.source_code == old_source and live.value() == 1 and live.state == 17, "rollback restores cached identity/bytecode and live state")
	_write(b, 'extends RefCounted\nconst Peer = preload("A.gd")\nvar state: int = 1\nfunc value() -> String: return Peer.new().value()\n')
	report = _build()
	if not _check(report.ok, "current dependency repair validates: " + str(report.diagnostics)): return
	_check(load(path) == cached and str(live.value()) == "latest" and live.state == 17, "repair refreshes same Script and live state")
	_config("inheritance")
	_write("res://inheritance/ZBase.gogo", "extends RefCounted\nvar first: int = 1\n")
	_write("res://inheritance/ADerived.gogo", 'extends "ZBase.gd"\nfunc value() -> int: return first\n')
	report = _build()
	if not _check(report.ok, "relative inheritance base-first despite filename order: " + str(report.diagnostics)): return
	var derived = load("res://inheritance/generated/ADerived.gd")
	var instance = derived.new()
	instance.first = 17
	_write("res://inheritance/ZBase.gogo", "extends RefCounted\nvar first: int = 1\nvar second: int = 2\n")
	_write("res://inheritance/ADerived.gogo", 'extends "ZBase.gd"\nfunc value() -> int: return first + second\n')
	report = _build()
	if not _check(report.ok, "inherited member update validates: " + str(report.diagnostics)): return
	var fresh = derived.new()
	_check(load("res://inheritance/generated/ADerived.gd") == derived and instance.first == 17 and fresh.value() == 3 and fresh.second == 2, "inherited identity/existing state/fresh defaults preserved")
	# Native keep_state reload does not initialize newly added inherited fields
	# on existing instances (also reproduced on 4.7.2). Record this separately;
	# Estragon does not promise running-application hot reload.
	print("NATIVE_INHERITED_DEFAULTS_EVIDENCE ", JSON.stringify({
		"status": "PASS" if instance.second == 2 and instance.value() == 19 else "BLOCKED",
		"existing_first": instance.first, "existing_second": instance.second,
		"existing_value": instance.value(), "expected_initialized_value": 19,
		"fresh_second": fresh.second, "fresh_value": fresh.value()}))
	instance.second = 5
	_check(instance.value() == 22, "live instance executes current inherited bytecode")

func _fresh_failure() -> void:
	_config("fresh_failure")
	var path := "res://fresh_failure/generated/Bad.gd"
	_write("res://fresh_failure/Bad.gogo", "extends RefCounted\nfunc value(): return missing_publication_value\n")
	var report := _build()
	_check(not report.ok and not report.diagnostics.is_empty() and report.changed.is_empty(), "unpublished semantic failure rejects build")
	_check(not FileAccess.file_exists(path) and not ResourceLoader.has_cached(path), "failed fresh output leaves neither file nor cached invalid Script")
	_write("res://fresh_failure/Bad.gogo", "extends RefCounted\nfunc value() -> int: return 9\n")
	report = _build()
	if not _check(report.ok, "fresh failure recovers: " + str(report.diagnostics)): return
	_check(load(path).new().value() == 9, "recovery executes current valid code")

func _sdk_qa() -> void:
	_config("src")
	var source := "res://src/Counter.gogo"
	var output := "res://src/generated/Counter.gd"
	var original := FileAccess.get_file_as_string("res://tests/native_compiler/CounterMaterial.gogo")
	var override := "                    material_override={box_material}\n"
	var without := original.replace(override,"")
	var working := without.replace("    box_material.albedo_color = Color.RED","    box_material.albedo_color = Color.RED\n    var box_mesh := BoxMesh.new()\n    box_mesh.material = box_material").replace("mesh={BoxMesh.new()}","mesh={box_mesh}")
	var active: GDScript
	var exact_code := ""
	var exact_map := ""
	for authored in [original,without,original,working,original]:
		_write(source,authored)
		var report := _build()
		if not _check(report.ok,"mixed Counter builds: "+str(report.diagnostics)): return
		var loaded := load(output) as GDScript
		var code := FileAccess.get_file_as_string(output)
		var map := FileAccess.get_file_as_string(output+".map.json")
		_check(loaded != null and loaded.source_code == code and (active == null or loaded == active),"ordinary native load keeps published source and Script identity")
		active = loaded
		if authored == original:
			if exact_code.is_empty():
				exact_code = code
				exact_map = map
			_check(code == exact_code and map == exact_map and code.contains("_gogo_value_25: Material\n"),"26 authored arguments and one Material parameter per corresponding value")
		var owner: Node = loaded.new()
		root.add_child(owner)
		for frame in range(4): await process_frame
		var cube := owner.find_child("Cube",true,false) as MeshInstance3D
		if _check(cube != null,"original native cube mounts"):
			var material: Material = cube.material_override if authored == original else (cube.mesh as BoxMesh).material
			_check(material == null if authored == without else material is StandardMaterial3D and material.albedo_color == Color.RED,"native material assignment matches authored variant")
			for child in owner.find_children("*","",true,false):
				if child.has_signal("pressed") and child.get("text") == "Increment":
					child.pressed.emit()
					break
			for frame in range(4): await process_frame
			_check(owner.find_child("Cube",true,false) == cube and is_equal_approx(cube.rotation_degrees.z,1),"count update retains Cube and applies native rotation")
			if authored == original and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				var red := false
				for y in range(85,225,5):
					for x in range(165,355,5):
						var pixel := image.get_pixel(x,y)
						if pixel.r > 0.25 and pixel.r > pixel.g + 0.15 and pixel.r > pixel.b + 0.15: red = true
				_check(red,"a rendered red cube appears in the native viewport")
				_check(image.save_png("res://counter-material.png") == OK,"native render capture")
		owner.free()

	var invalid_property := _sdk_reject(source,original.replace("material_override=","material_overrid="))
	_check(invalid_property.message.contains("material_overrid") and invalid_property.line == 40,"unknown property points to its authored name")
	var invalid_type := _sdk_reject(source,original.replace("material_override={box_material}","material_override={Vector3.ZERO}"))
	if Validation.supports_isolated_path():
		_check(invalid_type.message.contains("material_override") and invalid_type.message.contains("Material") and invalid_type.message.contains("Vector3"),"typed failure names authored property and native expected/actual types")
		_check(invalid_type.line == 40 and invalid_type.end_column > invalid_type.column and invalid_type.native.message.contains("_gogo_build_0"),"expression range and raw engine context reach the Build payload")
	else:
		_check(invalid_type.message.contains("location unavailable"),"old-engine semantic rejection reports its location capability")
	_check(FileAccess.get_file_as_string(output) == exact_code and FileAccess.get_file_as_string(output+".map.json") == exact_map and active.source_code == exact_code,"failed builds preserve authored map, bytes and cached Script")
	_write(source,original)
	_check(_build().ok and load(output) == active,"normal repair retains cached Script identity")

	var reduced := '''extends Node3D
const Element = preload("../../addons/estragon/runtime/composition/element.gd")
var assigned: Material
func build_view() -> Element:
	var color: StandardMaterial3D = StandardMaterial3D.new()
	color.albedo_color = Color.RED
	assigned = color
	return <MeshInstance3D name="Cube" mesh={BoxMesh.new()} material_override={color} />
'''
	_write(source,reduced)
	if not _check(_build().ok,"reduced typed local material compiles"): return
	var instance: Node = active.new()
	root.add_child(instance)
	for frame in range(4): await process_frame
	var mesh := instance.get_node_or_null("Cube") as MeshInstance3D
	_check(mesh != null and mesh.material_override == instance.assigned,"typed factory retains the exact local Resource identity")
	instance.free()

	if Validation.supports_isolated_path():
		var compilation := Compiler.compile(reduced,source,output)
		compilation.code = compilation.code.replace("_gogo_value_1: Material","_gogo_value_1: Material, extra: int")
		var failed := Validation.validate(compilation,output)
		_check(not failed.ok and failed.diagnostics[0].message.begins_with("Internal Gogo compiler error") and failed.diagnostics[0].native.message.contains("Too few arguments"),"synthetic generated arity inconsistency is labeled internal with raw details")
		_check(failed.diagnostics[0].span.start.line == 8 and failed.diagnostics[0].span.end.column > failed.diagnostics[0].span.start.column,"internal failure maps to its authored GGX call")

func _sdk_reject(path: String, authored: String) -> Dictionary:
	_write(path,authored)
	var report := _build()
	if _check(not report.ok and report.changed.is_empty() and not report.source_diagnostics.is_empty(),"invalid source rejects normal Build"):
		return report.source_diagnostics[0]
	return {"message":"","line":0,"end_column":0,"column":0,"native":{"message":""}}
