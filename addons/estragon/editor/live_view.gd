@tool
extends EditorDebuggerPlugin
## Pair the normal local Play launch with native compiler-owned render revisions.
const Boundaries = preload("../compiler/live_boundaries.gd")
const Dependencies = preload("script_dependencies.gd")
const Live = preload("../runtime/composition/live_view.gd")
const PREFERENCE := "gogo_live_view"
signal status_changed(message: String)

var enabled := true
var preparing := false
var status := ""
var last_result: Dictionary = {}
var _editor: EditorInterface
var _token := ""
var _environment_before := ""
var _launch_timer: Timer
var _baseline: Dictionary = {}
var _session: EditorDebuggerSession
var _serial := 0
var _in_flight := false
var _queued: Variant
var _applied: Dictionary = {}
var _sent: Dictionary = {}
var _rejected: Dictionary = {}
var _deferred: Dictionary = {}
var _sent_context: Dictionary = {}
var _send_started := 0
var _sent_bytes := 0
var _sync_menu: PopupMenu
var _sync_id := -1
var _restore_sync := false
var _changing_sync := false
var _retired := false
var _blocked := ""
var _artifacts: Array[String] = []
var _environment: Dictionary = {}

func configure(editor: EditorInterface, timer: Timer) -> void:
	_editor = editor
	_launch_timer = timer
	_launch_timer.timeout.connect(_launch_expired)
	enabled = bool(editor.get_editor_settings().get_project_metadata("estragon",PREFERENCE,true))

func set_enabled(value: bool) -> void:
	enabled = value
	_editor.get_editor_settings().set_project_metadata("estragon",PREFERENCE,value)
	if not enabled:
		if _session!=null and _session.is_active():
			# Keep native synchronization paused until this game stops. Its
			# original Scripts still own Callables, even after opting out.
			_retired = true
			_queued = null
			_session.send_message(Live.CHANNEL+":stop",[_token])
		else: stop()
	_set_status("Live View enabled for the next local Play." if value else "Live View disabled.")

func wants_metadata() -> bool:
	return enabled and not _retired and (preparing or not _token.is_empty())

func waiting_for_game() -> bool:
	return not _token.is_empty() and _session==null

func _launch_expired() -> void:
	stop()
	_set_status("Live View unavailable because local Play did not connect.")

func launch(report: Dictionary) -> void:
	if not enabled or report.get("live",{}).is_empty(): return
	var host := str(_editor.get_editor_settings().get_setting("network/debug/remote_host"))
	if host not in ["127.0.0.1","::1","localhost"]:
		_set_status("Live View unavailable with a nonlocal debugger.")
		return
	if not _pause_native_sync():
		_set_status("Live View could not guard Godot’s Synchronize Script Changes. Ordinary Play continues.")
		return
	_baseline = report.live
	_environment = report.get("live_environment",{})
	_token = Crypto.new().generate_random_bytes(32).hex_encode()
	_environment_before = OS.get_environment(Live.ENV)
	OS.set_environment(Live.ENV,_launch_value())
	_launch_timer.start(15.0)
	_set_status("Live View waiting for local Play. Godot script synchronization is paused for this run.")

func _launch_value() -> String:
	return _token+":"+ProjectSettings.globalize_path("res://")

func _clear_environment() -> void:
	if not _token.is_empty() and OS.get_environment(Live.ENV)==_launch_value():
		if _environment_before.is_empty(): OS.unset_environment(Live.ENV)
		else: OS.set_environment(Live.ENV,_environment_before)

func _setup_session(id: int) -> void:
	var session := get_session(id)
	session.stopped.connect(_stopped.bind(id))
	session.continued.connect(_continued.bind(id))

func _stopped(id: int) -> void:
	if _session==get_session(id): stop()

func _continued(id: int) -> void:
	if _session==get_session(id): _deliver()

func _has_capture(prefix: String) -> bool:
	return prefix==Live.CHANNEL

func _capture(message: String, data: Array, id: int) -> bool:
	if _token.is_empty() or data.is_empty() or data[0]!=_token: return false
	if message==Live.CHANNEL+":hello" and data.size()==1 and _session==null:
		var session := get_session(id)
		if not session.is_active(): return false
		_session = session
		_launch_timer.stop()
		_clear_environment()
		_set_status("Live View connected. Save Gogo presentation changes to update the running game.")
		_deliver()
		return true
	if message==Live.CHANNEL+":shown" and data.size()==3 and get_session(id)==_session and data[1] is int and data[2] is int:
		# The previous revision can finish drawing after its ACK triggered the
		# next send. Consume its frame notification without attributing it anew.
		if data[1]==_serial and not _in_flight:
			last_result.commit_to_draw_us = data[2]
			last_result.draw_observed_at_ms = Time.get_ticks_msec()
			last_result.send_to_draw_observed_us = Time.get_ticks_usec()-_send_started
		return true
	if message!=Live.CHANNEL+":applied" or data.size()!=3 or get_session(id)!=_session or data[1]!=_serial or not _in_flight or not data[2] is Dictionary: return false
	_in_flight = false
	_clear_artifacts()
	last_result = data[2]
	last_result.debugger_bytes = _sent_bytes
	last_result.debugger_round_trip_us = Time.get_ticks_usec()-_send_started
	if _retired: return true
	if last_result.get("post_commit",false):
		_retired = true
		_queued = null
		_set_status("Live View stopped after a native commit error. Restart Play. "+last_result.reason)
		return true
	if last_result.get("rejected",0)>0:
		for family in last_result.get("families",[]):
			_rejected[family] = {"fingerprint":_sent.get(family),"reason":last_result.get("reason","running view failed preflight")}
		_set_status("Live View rejected revision %d. %s"%[_serial,last_result.get("reason","The running view failed preflight.")])
	else:
		for family in last_result.get("deferred",{}):
			_deferred[family] = {"fingerprint":_sent[family],"context":_sent_context[family],"reason":last_result.deferred[family]}
			if _applied.has(family): _sent[family] = _applied[family]
			else: _sent.erase(family)
		_applied = _sent
		var suffix := " "+_blocked if not _blocked.is_empty() else ""
		if not last_result.get("deferred",{}).is_empty(): suffix += " "+str(last_result.deferred.values()[0])
		if not last_result.get("deferred",{}).is_empty() and last_result.get("touched",0)==0:
			_set_status("Live View revision %d deferred."%_serial+suffix)
		else:
			_set_status("Live View revision %d applied (%d views, %d property writes)."%[_serial,last_result.get("renders",0),last_result.get("writes",0)]+suffix)
	_deliver()
	return true

func accept(report: Dictionary) -> void:
	if _token.is_empty() or _retired: return
	if not report.ok:
		_queued = null
		_blocked = ""
		_set_status("Live View kept the last valid revision. Fix the Gogo build errors.")
		return
	if not report.has("live"): return
	if report.get("live_environment",{})!=_environment:
		_queued = null
		_set_status("Live View: restart required because native dependencies or project configuration changed.")
		return
	_queued = report.live
	_deliver()

func _barrier(output: String, compiled: Dictionary, visited: Dictionary) -> String:
	if visited.has(output): return ""
	visited[output] = true
	if not compiled.has(output) or not _baseline.has(output): return output+" was added or removed"
	var before: Dictionary = _baseline[output]
	var next: Dictionary = compiled[output]
	if next.contract!=before.contract or next.methods.keys()!=before.methods.keys():
		return next.source+" changed its retained declarations, native code or render entry points"
	if next.get("dependencies",[])!=before.get("dependencies",[]):
		return next.source+" changed its resource dependency identities"
	for dependency in next.get("dependencies",[]):
		var target: String = str(dependency).trim_prefix("res://")
		if not compiled.has(target) and not _baseline.has(target): continue
		var problem := _barrier(target,compiled,visited)
		if not problem.is_empty(): return problem
	return ""

func _deliver() -> void:
	if _queued==null or _retired or _session==null or not _session.is_active() or _in_flight or _session.is_breaked(): return
	var compiled: Dictionary = _queued
	_queued = null
	var desired := {}
	var modules := {}
	var removed := []
	var blocked := PackedStringArray()
	var refused := PackedStringArray()
	var unavailable := {}
	for output in _baseline:
		var before: Dictionary = _baseline[output]
		var incoming: Dictionary = compiled.get(output,{})
		var problem := _barrier(output,compiled,{})
		if not problem.is_empty():
			if incoming.get("code","")!=before.code: blocked.append(problem)
			for previous in before.methods.values():
				if _applied.has(previous.id): desired[previous.id] = _applied[previous.id]
			continue
		var changed := []
		var context := _dependency_versions(incoming,compiled)
		for name in before.methods:
			var old: Dictionary = before.methods[name]
			var candidate: Dictionary = incoming.methods[name]
			var rejected: Dictionary = _rejected.get(old.id,{})
			var desired_fingerprint: Variant = null if old.fingerprint==candidate.fingerprint else candidate.fingerprint
			if not rejected.is_empty() and rejected.fingerprint==desired_fingerprint:
				refused.append(rejected.reason)
				if _applied.has(old.id): desired[old.id] = _applied[old.id]
				continue
			_rejected.erase(old.id)
			var deferred: Dictionary = _deferred.get(old.id,{})
			if not deferred.is_empty() and desired_fingerprint==null and not _applied.has(old.id):
				refused.append("Disk is back to the launch version of "+incoming.source+". An instance loaded from a newer disk version needs a Play restart.")
				continue
			if not deferred.is_empty() and deferred.fingerprint==desired_fingerprint and deferred.context==context:
				refused.append(deferred.reason)
				if _applied.has(old.id): desired[old.id] = _applied[old.id]
				continue
			_deferred.erase(old.id)
			if old.fingerprint==candidate.fingerprint: continue
			desired[old.id] = candidate.fingerprint
			if _applied.get(old.id)!=candidate.fingerprint: changed.append(name)
		if changed.is_empty(): continue
		var fragment := _stage(output,incoming,changed,_serial+1)
		if fragment.has("error"):
			blocked.append(fragment.error)
			unavailable[output] = fragment.error
			for previous in before.methods.values():
				if _applied.has(previous.id): desired[previous.id] = _applied[previous.id]
				else: desired.erase(previous.id)
		else:
			fragment.context = context
			modules[output] = fragment
	# Staging an implementation can fail after the launch ABI check. Propagate
	# that refusal through the same resolved dependency closure before delivery.
	for output in modules.keys():
		for dependency in compiled[output].dependencies:
			var target: String = str(dependency).trim_prefix("res://")
			if not unavailable.has(target): continue
			blocked.append(compiled[output].source+" depends on "+unavailable[target])
			modules.erase(output)
			for previous in _baseline[output].methods.values():
				if _applied.has(previous.id): desired[previous.id] = _applied[previous.id]
				else: desired.erase(previous.id)
			break
	for family in _applied:
		if not desired.has(family): removed.append(family)
	_blocked = ""
	if not blocked.is_empty(): _blocked = "Live View: restart required. "+blocked[0]+"."
	elif not refused.is_empty(): _blocked = "Live View retained the last valid view. "+refused[0]
	if modules.is_empty() and removed.is_empty():
		_clear_artifacts()
		if not _blocked.is_empty(): _set_status(_blocked)
		elif not status.contains("connected"): _set_status("Live View is already current.")
		return
	_serial += 1
	_sent = desired
	_sent_context.clear()
	for fragment in modules.values():
		var context: Array = fragment.context
		fragment.erase("context")
		for family in fragment.methods: _sent_context[family] = context
	_in_flight = true
	_set_status("Live View applying revision %d."%_serial)
	var message := [_token,_serial,modules,removed]
	_sent_bytes = var_to_bytes(message).size()
	_send_started = Time.get_ticks_usec()
	_session.send_message(Live.CHANNEL+":apply",message)

func _stage(output: String, module: Dictionary, names: Array, serial: int) -> Dictionary:
	var host := "res://"+output
	var script := load(host) as GDScript
	var artifact := Live.artifact(_token,serial,output)
	var source := "extends RefCounted\n"
	var fragment_methods := {}
	var factories := ""
	for name in names:
		var method: Dictionary = module.methods[name]
		if script==null:
			return {"error":module.source+": cannot locate the validated native receiver Script"}
		var body := _transpose(method,script)
		if body.has("error"): return {"error":"%s:%d: %s"%[module.source,method.line,body.error]}
		var args: String = method.parameter_code
		if not method.is_static: args = "_live_receiver: Variant"+("" if args.strip_edges().is_empty() else ", "+args)
		var entry: String = "_live_"+name
		fragment_methods[method.id] = entry
		source += "\nstatic func "+entry+"("+args+"):"+body.code
		factories += method.factories
	if not factories.is_empty(): source += "\nclass "+module.factory+":"+factories
	var code := _absolute_preloads(_inline_script_values(source,host,module.constants), host)
	if DirAccess.make_dir_recursive_absolute(artifact.get_base_dir())!=OK:
		return {"error":module.source+": cannot create the local revision cache"}
	var file := FileAccess.open(artifact,FileAccess.WRITE)
	if file==null: return {"error":module.source+": cannot write the local revision artifact"}
	file.store_string(code)
	file.close()
	var proof := ResourceLoader.load(artifact,"GDScript") as GDScript
	if proof==null or proof.get_script_method_list().is_empty():
		DirAccess.remove_absolute(artifact)
		return {"error":"%s:%d: native compiler rejected the detached render implementation"%[module.source,module.methods[names[0]].line]}
	_artifacts.append(artifact)
	return {"digest":code.sha256_text(),"receiver":_baseline[output].native_code,"dependencies":_launch_dependencies(module),"methods":fragment_methods}

func _dependency_versions(module: Dictionary, compiled: Dictionary) -> Array:
	var revisions := []
	for path in module.dependencies:
		var output: String = str(path).trim_prefix("res://")
		if compiled.has(output): revisions.append(compiled[output].native_code)
	return revisions

func _launch_dependencies(module: Dictionary) -> Dictionary:
	var dependencies := {}
	for path in module.dependencies:
		var output: String = str(path).trim_prefix("res://")
		if _baseline.has(output): dependencies[output] = _baseline[output].native_code
	return dependencies

func _transpose(method: Dictionary, script: Script) -> Dictionary:
	var native := script.get_instance_base_type()
	var members := {}
	for entry in ClassDB.class_get_property_list(native)+ClassDB.class_get_signal_list(native)+ClassDB.class_get_method_list(native):
		members[str(entry.name)] = "_live_receiver"
	var base := script
	while base!=null:
		for entry in base.get_script_property_list()+base.get_script_signal_list():
			members[str(entry.name)] = "_live_receiver"
		for entry in base.get_script_method_list():
			members[str(entry.name)] = "_LiveHost" if entry.flags & METHOD_FLAG_STATIC else "_live_receiver"
		base = base.get_base_script()
	for constant in script.get_script_constant_map(): members.erase(str(constant))
	var body: String = method.body
	var syntax := Boundaries.tokens(body)
	var edits := []
	for index in range(syntax.size()):
		var token = syntax[index]
		var name: String = token.text
		var previous: String = syntax[index-1].text if index>0 else ""
		var following: String = syntax[index+1].text if index+1<syntax.size() else ""
		if token.kind!="identifier": continue
		if name in ["await","super","load","ResourceLoader","_live_receiver","_LiveHost"] or name=="_static_init":
			return {"error":"detached render cannot use "+name}
		if previous==".": continue
		if name=="self":
			edits.append([token.span.start.index,token.span.end.index,"_live_receiver"])
		elif members.has(name):
			if name in method.parameters or previous in ["var","const","for","func"] or following==":":
				return {"error":"detached render has an ambiguous lexical name "+name}
			# A compact dictionary key is a label rather than an instance member.
			if following=="=" and previous in ["{",","]: continue
			edits.append([token.span.start.index,token.span.start.index,members[name]+"."])
	return {"code":_edit(body,edits)}

## Godot 4.0 drops cache paths for Script-valued class constants when
## their owning Script is released. The retained host already owns these
## constants. Reference them in native bytecode instead of adding new owners.
func _inline_script_values(code: String, host: String, constants: Array) -> String:
	var syntax := Boundaries.tokens(code)
	var edits := []
	var receiver := "preload("+JSON.stringify(host)+")"
	for index in range(syntax.size()):
		var token = syntax[index]
		if token.kind!="identifier": continue
		var previous: String = syntax[index-1].text if index>0 else ""
		if previous==".": continue
		if token.text=="_LiveHost":
			edits.append([token.span.start.index,token.span.end.index,receiver])
		elif token.text in constants:
			# Generated factory returns are Element descriptions. Authored typed
			# script parameters/locals still need a representable detached scope.
			if previous=="->" and token.text.begins_with("_GogoElement_"):
				edits.append([token.span.start.index,token.span.end.index,"RefCounted"])
			elif previous=="as" and _generated_render_cast(syntax,index):
				# The original emitted call was checked against the retained
				# method's native return contract during saved publication.
				edits.append([syntax[index-1].span.start.index,token.span.end.index,""])
			else:
				edits.append([token.span.start.index,token.span.end.index,receiver+"."+token.text])
	return _edit(code,edits)

func _generated_render_cast(syntax: Array, index: int) -> bool:
	if index<3 or syntax[index-2].text!=")": return false
	var depth := 1
	var opening := index-3
	while opening>=0 and depth>0:
		if syntax[opening].text==")": depth += 1
		if syntax[opening].text=="(": depth -= 1
		if depth==0: break
		opening -= 1
	# The emitter wraps call_at/method_at in a pair of parentheses.
	return opening>=6 and syntax[opening-6].text=="preload" and syntax[opening-2].text=="." and syntax[opening-1].text in ["call_at","method_at","base_at"]

func _absolute_preloads(code: String, host: String) -> String:
	var edits := []
	for reference in Dependencies._references(code,{}):
		if not reference.has("path"): continue
		var path: String = reference.path
		if path.is_absolute_path(): continue
		var point: int = reference.point.index
		var lexer := preload("../compiler/lexer.gd").new(preload("../compiler/source.gd").new(code))
		var token = lexer.next_token(point)
		if token!=null: edits.append([point,token.span.end.index,JSON.stringify(host.get_base_dir().path_join(path).simplify_path())])
	return _edit(code,edits)

func _edit(code: String, edits: Array) -> String:
	var parts := PackedStringArray()
	var cursor := 0
	for edit in edits:
		parts.append(code.substr(cursor,edit[0]-cursor))
		parts.append(edit[2])
		cursor = edit[1]
	parts.append(code.substr(cursor))
	return "".join(parts)

func _clear_artifacts() -> void:
	for path in _artifacts: DirAccess.remove_absolute(path)
	_artifacts.clear()

func _pause_native_sync() -> bool:
	# Both supported editors expose the stock action as a checkable menu
	# shortcut. Use its own command, so the menu reflects the temporary pause.
	for popup in _editor.get_base_control().find_children("*","PopupMenu",true,false):
		for index in range(popup.item_count):
			var shortcut: Shortcut = popup.get_item_shortcut(index)
			if shortcut==null or shortcut.resource_name!="Synchronize Script Changes": continue
			if not popup.is_item_checkable(index): continue
			_sync_menu = popup
			_sync_id = popup.get_item_id(index)
			_restore_sync = popup.is_item_checked(index)
			if _restore_sync: _toggle_sync()
			if popup.is_item_checked(index): return false
			popup.id_pressed.connect(_sync_selected)
			return true
	return false

func _toggle_sync() -> void:
	_changing_sync = true
	_sync_menu.id_pressed.emit(_sync_id)
	_changing_sync = false

func _sync_selected(id: int) -> void:
	if id!=_sync_id or _changing_sync: return
	_restore_sync = false
	_end_for_native_sync.call_deferred()

func _end_for_native_sync() -> void:
	stop()
	_set_status("Live View stopped because Godot Script synchronization was changed. Restart Play to reconnect.")

func stop() -> void:
	_clear_environment()
	if _session!=null and _session.is_active(): _session.send_message(Live.CHANNEL+":stop",[_token])
	_session = null
	_clear_artifacts()
	if not _token.is_empty(): DirAccess.remove_absolute(Live.DIRECTORY+_token)
	_token = ""
	_serial = 0
	_in_flight = false
	_queued = null
	_applied = {}
	_sent = {}
	_rejected = {}
	_deferred = {}
	_sent_context.clear()
	_baseline = {}
	_retired = false
	_blocked = ""
	_environment = {}
	if _launch_timer!=null: _launch_timer.stop()
	if is_instance_valid(_sync_menu):
		if _sync_menu.id_pressed.is_connected(_sync_selected): _sync_menu.id_pressed.disconnect(_sync_selected)
		var index := _sync_menu.get_item_index(_sync_id)
		if _restore_sync and index>=0 and not _sync_menu.is_item_checked(index): _toggle_sync()
	_sync_menu = null
	_sync_id = -1
	_restore_sync = false
	_set_status("")

func _set_status(message: String) -> void:
	status = message
	status_changed.emit(message)
