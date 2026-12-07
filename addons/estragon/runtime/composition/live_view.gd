@tool
extends Resource
## Only the paired local Play can use compiler-owned revision artifacts in the
## project cache. Messages carry digests and family names, never code or paths.
const Protocol = preload("live_protocol.gd")
const CHANNEL := "estragon_live_view"
const ENV := "ESTRAGON_LOCAL_LIVE_VIEW"
const DIRECTORY := Protocol.DIRECTORY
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
var _owns_capture := false
var _acknowledge: Callable
var _drawn: Callable
var _pending := 0
var _paired := false

static func artifact(token: String, revision: int, module: String) -> String:
	return Protocol.artifact(token, revision, module)

func start(manager: Resource) -> void:
	if _attempted: return
	_attempted = true
	if not _available() or not EngineDebugger.is_active(): return
	var launch := OS.get_environment(ENV)
	if launch.is_empty(): return
	OS.unset_environment(ENV)
	var fields := launch.split(":",true,1)
	if fields.size()!=2 or not Protocol.token_valid(fields[0]) or fields[1]!=ProjectSettings.globalize_path("res://"): return
	if EngineDebugger.has_capture(CHANNEL): return
	_open(manager, fields[0], _debug_ack, _debug_drawn)
	EngineDebugger.register_message_capture(CHANNEL,_capture)
	_owns_capture = true
	EngineDebugger.send_message(CHANNEL+":hello",[_token])

func start_local(manager: Resource, token: String, acknowledge: Callable, drawn: Callable) -> bool:
	if not _available() or EngineDebugger.is_active() or not acknowledge.is_valid() or not Protocol.token_valid(token):
		return false
	if OS.get_environment(Protocol.LOCAL_ENV) != Protocol.launch_value(token):
		return false
	OS.unset_environment(Protocol.LOCAL_ENV)
	_open(manager, token, acknowledge, drawn)
	return true

func _available() -> bool:
	return not _paired and not Engine.is_editor_hint() and OS.has_feature("editor") and OS.is_debug_build()

func _open(manager: Resource, token: String, acknowledge: Callable, drawn: Callable) -> void:
	_paired = true
	_token = token
	_manager = weakref(manager)
	_acknowledge = acknowledge
	_drawn = drawn
	active = true

func _debug_ack(token: String, revision: int, result: Dictionary) -> void:
	EngineDebugger.send_message(CHANNEL+":applied", [token, revision, result])

func _debug_drawn(token: String, revision: int, elapsed: int) -> void:
	EngineDebugger.send_message(CHANNEL+":shown", [token, revision, elapsed])

func has_implementation(family: String) -> bool:
	if collecting: tracking[family] = true
	return implementations.has(family)

func invoke(family: String, arguments: Array):
	var entry: Array = implementations[family]
	return entry[0].callv(entry[1],arguments)

func _capture(name: String, data: Array) -> bool:
	if name=="stop" and data.size()==1 and active and data[0]==_token:
		stop_session.call_deferred(_token)
		return true
	if name!="apply" or data.size()!=4 or not data[0] is String or not data[1] is int \
			or not data[2] is Dictionary or not data[3] is Array:
		return false
	return receive(data[0], data[1], data[2], data[3])

func receive(token: String, revision: int, modules: Dictionary, removed: Array) -> bool:
	if not active or token != _token or revision <= _revision or _pending != 0:
		return false
	if not Protocol.valid_payload(modules, removed):
		return false
	for family in removed:
		if not implementations.has(family):
			return false
	_pending = revision
	_apply.call_deferred(token, revision, modules.duplicate(true), removed.duplicate())
	return true

func stop_session(token: String) -> bool:
	if not active or token != _token:
		return false
	_stop()
	return true

func _apply(token: String, revision: int, modules: Dictionary, removed: Array) -> void:
	if not active or token != _token or revision != _pending: return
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
		var receiver_path := "res://" + str(module)
		var receiver := ResourceLoader.load(receiver_path, "GDScript") as GDScript
		var native_source := receiver.source_code
		for family in entry.methods:
			if not native_source.contains(".has_implementation(" + JSON.stringify(family) + ")"):
				_report(revision, {"rejected": 1, "families": entry.methods.keys(), "reason": "Unknown retained render family for " + module})
				return
		var path := artifact(_token,revision,module)
		var file := FileAccess.open(path, FileAccess.READ) if Protocol.safe_path(path) else null
		var bytes := PackedByteArray()
		if file != null and file.get_length() <= Protocol.MAX_ARTIFACT:
			bytes = file.get_buffer(file.get_length())
			file.close()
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
	if not Protocol.module_valid(module):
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
	if active and revision==_revision and _acknowledge.is_valid():
		_pending = 0
		_acknowledge.call(_token, revision, result)

func _shown() -> void:
	if active and _frame_revision==_revision and _drawn.is_valid():
		_drawn.call(_token, _revision, Time.get_ticks_usec()-_frame_committed_at)

func _stop() -> void:
	active = false
	if RenderingServer.frame_post_draw.is_connected(_shown): RenderingServer.frame_post_draw.disconnect(_shown)
	_token = ""
	_manager = null
	_pending = 0
	_acknowledge = Callable()
	_drawn = Callable()
	if _owns_capture and EngineDebugger.has_capture(CHANNEL):
		EngineDebugger.unregister_message_capture(CHANNEL)
	_owns_capture = false
