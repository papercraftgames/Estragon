@tool
extends RefCounted
## One stock editor worker. The editor owns immutable buffer captures and the
## generation. Only the worker touches the inventory and compiler cache.
const Diagnostics = preload("semantic_diagnostics.gd")
const ProjectSources = preload("../compiler/project_sources.gd")
const SDK := preload("../compiler/compiler.gd")

var _analysis: Diagnostics
var _mutex := Mutex.new()
var _generation := 0
var _disk_revision := -1
var _disk: Dictionary = {}
var _config := ""

func supersede() -> int:
	_mutex.lock()
	_generation += 1
	var current := _generation
	_mutex.unlock()
	return current

func stale(generation: int) -> bool:
	_mutex.lock()
	var changed := generation!=_generation
	_mutex.unlock()
	return changed

func run(request: Dictionary) -> Dictionary:
	var cancelled := stale.bind(request.generation)
	var start := Time.get_ticks_usec()
	if _analysis==null: _analysis = Diagnostics.new()
	if _disk_revision!=request.disk_revision:
		var project := ProjectSources.new()
		project.discover()
		var documents := {}
		for relative in project.sources:
			if cancelled.call(): return {}
			var path := project.resource(relative)
			_read(path,documents)
		_native_sources("res://",documents,cancelled)
		if cancelled.call(): return {}
		_disk = documents
		_config = FileAccess.get_sha256("res://project.godot")
		_disk_revision = request.disk_revision
	var inventory := _disk.duplicate()
	inventory.merge(request.buffers,true)
	var globals := {}
	var native_profile: bool = request.native_profile
	for item in request.globals:
		var path: String = item.path
		if not inventory.has(path) and path.get_base_dir().get_file()=="generated":
			path = path.get_base_dir().get_base_dir().path_join(path.get_file().get_basename()+".gogo")
		if inventory.has(path): globals[str(item["class"])] = path
		elif not path.begins_with(_sdk_directory()): native_profile = false
	var snapshot := str(request.generation)
	var status := _analysis.update(snapshot,inventory,{"native_profile":native_profile,
		"project_revision":_config,"global_classes":globals,"sdk_revision":_sdk_directory(),"warning_settings":request.warnings})
	if status.status!="ok":
		return {"status":status.status,"records":[],"reason":"snapshot_inventory_unavailable"}
	var inventory_usec := Time.get_ticks_usec()-start
	var result := _analysis.analyze(snapshot,request.path,cancelled)
	result.inventory_usec = inventory_usec
	return result

static func _native_sources(path: String, documents: Dictionary, cancelled: Callable) -> void:
	if cancelled.call(): return
	var directory := DirAccess.open(path)
	if directory == null: return
	for child in directory.get_directories():
		if cancelled.call(): return
		var nested := path.path_join(child)
		if child.begins_with(".") or child in ProjectSources.EXCLUDED or nested==_sdk_directory().trim_suffix("/"):
			continue
		if directory.has_method("is_link") and directory.call("is_link",child): continue
		_native_sources(nested,documents,cancelled)
	for child in directory.get_files():
		if cancelled.call(): return
		if not child.ends_with(".gd") or child.begins_with("."): continue
		if directory.has_method("is_link") and directory.call("is_link",child): continue
		_read(path.path_join(child),documents)

static func _read(path: String, documents: Dictionary) -> void:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null: return
	var text := file.get_as_text()
	documents[path] = {"text":text,"revision":text.sha256_text()}

static func _sdk_directory() -> String:
	return (SDK as Script).resource_path.get_base_dir().get_base_dir()+"/"
