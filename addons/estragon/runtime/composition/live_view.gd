@tool
extends Resource
## Only the paired local Play can use compiler-owned revision artifacts in the
## project cache. Messages carry digests and family names, never code or paths.
const CHANNEL := "estragon_live_view"
const ENV := "ESTRAGON_LOCAL_LIVE_VIEW"
const DIRECTORY := "res://.godot/estragon/live/"
var active := false
var implementations: Dictionary = {}
var tracking: Dictionary = {}
var collecting := false
var _attempted := false
var _token := ""
var _revision := 0
var _manager: WeakRef
var _frame_revision := 0
var _frame_committed_at := 0

static func artifact(token: String, revision: int, module: String) -> String:
	return DIRECTORY + token + "/" + str(revision) + "-" + module.sha256_text() + ".gd"

func start(manager: Resource) -> void:
	if _attempted: return
	_attempted = true
	if not OS.has_feature("editor") or not OS.is_debug_build() or not EngineDebugger.is_active(): return
	var launch := OS.get_environment(ENV)
	if launch.is_empty(): return
	OS.unset_environment(ENV)
	var fields := launch.split(":",true,1)
	if fields.size()!=2 or fields[0].length()!=64 or fields[1]!=ProjectSettings.globalize_path("res://"): return
	if EngineDebugger.has_capture(CHANNEL): return
	_token = fields[0]
	_manager = weakref(manager)
	EngineDebugger.register_message_capture(CHANNEL,_capture)
	active = true
	EngineDebugger.send_message(CHANNEL+":hello",[_token])

func has_implementation(family: String) -> bool:
	if collecting: tracking[family] = true
	return implementations.has(family)

func invoke(family: String, arguments: Array):
	var entry: Array = implementations[family]
	return entry[0].callv(entry[1],arguments)

func _capture(name: String, data: Array) -> bool:
	if data.is_empty() or data[0]!=_token: return false
	if name=="stop" and data.size()==1:
		_stop.call_deferred()
		return true
	if name!="apply" or data.size()!=4 or not data[1] is int or not data[2] is Dictionary or not data[3] is Array: return false
	_apply.call_deferred(data[1],data[2],data[3])
	return true

func _apply(revision: int, modules: Dictionary, removed: Array) -> void:
	if not active or revision<=_revision: return
	var manager = _manager.get_ref()
	if manager==null: return
	_revision = revision
	var started := Time.get_ticks_usec()
	var next := implementations.duplicate()
	var touched := {}
	for family in removed:
		next.erase(family)
		touched[family] = true
	var deferred := {}
	for module in modules:
		var entry: Dictionary = modules[module]
		var reason := _receiver_problem(module,entry.receiver,true)
		if reason.is_empty():
			for dependency in entry.dependencies:
				reason = _receiver_problem(dependency,entry.dependencies[dependency],false)
				if not reason.is_empty(): break
		if not reason.is_empty():
			for family in entry.methods: deferred[family] = reason
			continue
		var path := artifact(_token,revision,module)
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty() or _digest(bytes)!=entry.digest:
			_report(revision,{"rejected":1, "families":entry.methods.keys(),"reason":"Missing or changed local revision artifact for "+module})
			return
		var script := ResourceLoader.load(path,"GDScript") as GDScript
		if script==null or script.source_code.sha256_text()!=entry.digest:
			_report(revision,{"rejected":1, "families":entry.methods.keys(),"reason":"Native game compiler rejected the revision for "+module})
			return
		var native_methods := {}
		for descriptor in script.get_script_method_list(): native_methods[str(descriptor.name)] = true
		for family in entry.methods:
			var method: String = entry.methods[family]
			if not native_methods.has(method):
				_report(revision,{"rejected":1, "families":entry.methods.keys(),"reason":"Missing native implementation for "+family})
				return
			next[family] = [script,method]
			touched[family] = true
	var previous := implementations
	implementations = next
	var loaded := Time.get_ticks_usec()
	var result: Dictionary = manager.commit_live_view(touched)
	result.deferred = deferred
	result.touched = touched.size()
	result.native_load_us = loaded-started
	result.render_commit_us = Time.get_ticks_usec()-loaded
	if result.rejected > 0:
		if not result.get("post_commit",false): implementations = previous
	elif result.renders > 0 and DisplayServer.get_name()!="headless":
		_frame_revision = revision
		_frame_committed_at = Time.get_ticks_usec()
		if not RenderingServer.frame_post_draw.is_connected(_shown):
			RenderingServer.frame_post_draw.connect(_shown,Object.CONNECT_ONE_SHOT)
	_report(revision,result)
	if result.get("post_commit",false): _stop()

# Observe resident launch identity without loading an application Script
# from newly published disk bytes. An untouched lazy dependency is safe to
# resolve normally when the fragment itself is loaded.
func _receiver_problem(module, expected: String, receiver: bool) -> String:
	if not module is String or module.is_absolute_path() or module.begins_with("../") or ":" in module or "\\" in module or module.simplify_path()!=module or not module.ends_with(".gd") or module.get_base_dir().get_file()!="generated":
		return "Invalid compiler output identity"
	var path: String = "res://"+module
	if ResourceLoader.has_cached(path):
		var script := ResourceLoader.load(path,"GDScript") as GDScript
		if script!=null and script.source_code.replace("\r\n","\n").sha256_text()==expected: return ""
		return "The running Script differs from the launch contract for "+module+"; restart Play to refresh it."
	if not receiver and FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).replace("\r\n","\n").sha256_text()==expected: return ""
	return "No retained launch Script for "+module+". First navigation can load the validated disk version."

static func _digest(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish().hex_encode()

func _report(revision: int, result: Dictionary) -> void:
	if active and revision==_revision: EngineDebugger.send_message(CHANNEL+":applied",[_token,revision,result])

func _shown() -> void:
	if active and _frame_revision==_revision:
		EngineDebugger.send_message(CHANNEL+":shown",[_token,_revision,Time.get_ticks_usec()-_frame_committed_at])

func _stop() -> void:
	active = false
	if RenderingServer.frame_post_draw.is_connected(_shown): RenderingServer.frame_post_draw.disconnect(_shown)
	_token = ""
	_manager = null
	if EngineDebugger.has_capture(CHANNEL): EngineDebugger.unregister_message_capture(CHANNEL)
