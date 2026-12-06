@tool
extends RefCounted
## Target-context planner and native fragment stager. The caller owns delivery.
const Boundaries = preload("../compiler/live_boundaries.gd")
const Dependencies = preload("../editor/script_dependencies.gd")
const Build = preload("../editor/build_service.gd")
const Witness = preload("../editor/background_changes.gd")
const Protocol = preload("../runtime/composition/live_protocol.gd")

signal status_changed(message: String)
var status := ""
var last_result: Dictionary = {}
var outcome: StringName = &"closed"
var restart_required := false
var _last_build := -1
var _latest_worker_build := -1
var _verify_disk := true
var _witness := Witness.new()
var _memo: Dictionary = {}
var _token := ""
var _baseline: Dictionary = {}
var _serial := 0
var _in_flight := false
var _queued: Variant
var _applied: Dictionary = {}
var _sent: Dictionary = {}
var _rejected: Dictionary = {}
var _deferred: Dictionary = {}
var _sent_context: Dictionary = {}
var _retired := false
var _blocked := ""
var _artifacts: Array[String] = []
var _environment: Dictionary = {}

static func capabilities() -> Dictionary:
	return Protocol.capabilities()

## Run in one native worker for the life of the game. This uses the same
## validation transaction and saved-input witness as the stock editor.
func build() -> Dictionary:
	var before := _witness.begin()
	var report := Build.run_build("res://", _witness.retired(before), null, true, before, _memo, not _memo.is_empty())
	_witness.accept(before, report)
	_latest_worker_build = report.live_build
	return report

func open(report: Dictionary, token: String) -> bool:
	return _open(report, token, true)

## The stock adapter passes its just-validated in-process report. Avoid
## repeating input hashing on the measured editor Save path.
func _open_editor_report(report: Dictionary, token: String) -> bool:
	return _open(report, token, false)

func _open(report: Dictionary, token: String, verify_disk: bool) -> bool:
	if is_open() or not Protocol.token_valid(token) or report.get("ok") != true \
			or not report.get("live") is Dictionary or report.live.is_empty() \
			or not report.get("live_environment") is Dictionary:
		return false
	_verify_disk = verify_disk
	if not _valid_report(report):
		return false
	var directory := Protocol.session_directory(token)
	if DirAccess.dir_exists_absolute(directory) or not Protocol.safe_path(directory) \
			or DirAccess.make_dir_recursive_absolute(Protocol.DIRECTORY) != OK or DirAccess.make_dir_absolute(directory) != OK:
		return false
	_baseline = report.live
	_environment = report.live_environment
	_last_build = report.live_build
	_token = token
	outcome = &"ready"
	return true

func is_open() -> bool:
	return not _token.is_empty()

func is_retired() -> bool:
	return _retired

func serial() -> int:
	return _serial

func in_flight() -> bool:
	return _in_flight

func has_queued() -> bool:
	return _queued != null

func retire() -> void:
	_retired = true
	_queued = null
	outcome = &"retired"

func _valid_report(report: Dictionary) -> bool:
	if report.get("live_protocol") != Protocol.VERSION or report.get("live_project") != Protocol.project() \
			or not report.get("live_build") is int or report.live_build <= _last_build:
		return false
	return _current_report(report)

func _current_report(report: Dictionary) -> bool:
	if not _verify_disk:
		return true
	if report.live_build != _latest_worker_build:
		return false
	if report.get("ok") != true:
		return true
	var current: Dictionary = _witness.poll().get("snapshot", {})
	if current.is_empty() or not current.inventory.errors.is_empty() or report.get("live_inputs") != current.files \
			or report.get("live_environment", {}).get("classes") != current.classes:
		return false
	if not report.get("live") is Dictionary or report.live.size() != current.inventory.sources.size() \
			or not report.get("background_artifacts") is Dictionary:
		return false
	for source in current.inventory.sources:
		var output := Build.output_for(source)
		if not report.live.get(output) is Dictionary or report.live[output].get("source") != source:
			return false
		for suffix in ["", ".map.json"]:
			var path := "res://" + output + str(suffix)
			var digest := FileAccess.get_sha256(path) if Protocol.safe_path(path) else ""
			if digest.is_empty() or digest != report.background_artifacts.get(path):
				return false
	return true

func acknowledge(token: String, revision: int, result: Dictionary) -> bool:
	if not is_open() or token != _token or revision != _serial or not _in_flight or not Protocol.valid_result(result):
		return false
	for family in result.get("deferred", {}):
		if not _sent_context.has(family):
			return false
	for family in result.get("families", []):
		if not _sent_context.has(family) and not _applied.has(family):
			return false
	_in_flight = false
	_clear_artifacts()
	last_result = result.duplicate(true)
	if _retired: return true
	if last_result.get("post_commit",false):
		_retired = true
		_queued = null
		restart_required = true
		_set_status("Live View stopped after a native commit error. Restart Play. "+last_result.reason, &"retired")
		return true
	if last_result.get("rejected",0)>0:
		for family in last_result.get("families",[]):
			_rejected[family] = {"fingerprint":_sent.get(family),"reason":last_result.get("reason","running view failed preflight")}
		_set_status("Live View rejected revision %d. %s"%[_serial,last_result.get("reason","The running view failed preflight.")], &"rejected")
	else:
		for family in last_result.get("deferred",{}):
			_deferred[family] = {"fingerprint":_sent[family],"context":_sent_context[family],"reason":last_result.deferred[family]}
			if _applied.has(family): _sent[family] = _applied[family]
			else: _sent.erase(family)
		_applied = _sent
		var suffix := " "+_blocked if not _blocked.is_empty() else ""
		if not last_result.get("deferred",{}).is_empty(): suffix += " "+str(last_result.deferred.values()[0])
		if not last_result.get("deferred",{}).is_empty() and last_result.get("touched",0)==0:
			_set_status("Live View revision %d deferred."%_serial+suffix, &"deferred")
		else:
			_set_status("Live View revision %d applied (%d views, %d property writes)."%[_serial,last_result.get("renders",0),last_result.get("writes",0)]+suffix, &"applied")
	return true

func offer(report: Dictionary) -> bool:
	if not is_open() or _retired or not _valid_report(report): return false
	_last_build = report.live_build
	if not report.ok:
		_queued = null
		_blocked = ""
		_set_status("Live View kept the last valid revision. Fix the Gogo build errors.", &"invalid_build")
		return true
	if not report.has("live"): return false
	if report.get("live_environment",{})!=_environment:
		_queued = null
		restart_required = true
		_set_status("Live View: restart required because native dependencies or project configuration changed.", &"restart_required")
		return true
	_queued = report
	return true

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

func next_revision() -> Array:
	if _queued==null or _retired or _in_flight: return []
	var report: Dictionary = _queued
	_queued = null
	if not _current_report(report):
		_set_status("Live View discarded a superseded build. Validate the current source again.", &"stale_build")
		return []
	var compiled: Dictionary = report.live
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
	restart_required = not blocked.is_empty()
	if restart_required: _blocked = "Live View: restart required. "+blocked[0]+"."
	elif not refused.is_empty(): _blocked = "Live View retained the last valid view. "+refused[0]
	if modules.is_empty() and removed.is_empty():
		_clear_artifacts()
		if not _blocked.is_empty(): _set_status(_blocked, &"restart_required" if restart_required else &"retained")
		else: _set_status("Live View is already current.", &"current")
		return []
	_sent_context.clear()
	for fragment in modules.values():
		var context: Array = fragment.context
		fragment.erase("context")
		for family in fragment.methods: _sent_context[family] = context
	if not Protocol.valid_payload(modules, removed):
		_clear_artifacts()
		restart_required = true
		_set_status("Live View: restart required. The revision exceeds the local protocol bounds.", &"restart_required")
		return []
	_serial += 1
	_sent = desired
	_in_flight = true
	_set_status("Live View applying revision %d."%_serial, &"in_flight")
	return [_token,_serial,modules,removed]

func _stage(output: String, module: Dictionary, names: Array, serial: int) -> Dictionary:
	var host := "res://"+output
	var script := load(host) as GDScript
	var artifact := Protocol.artifact(_token,serial,output)
	var source := "extends RefCounted\n"
	var fragment_methods := {}
	var factories := ""
	for name in names:
		var method: Dictionary = module.methods[name]
		if script==null or script.source_code.replace("\r\n","\n").sha256_text()!=module.native_code:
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
	if not Protocol.safe_path(artifact) or not DirAccess.dir_exists_absolute(artifact.get_base_dir()) or FileAccess.file_exists(artifact):
		return {"error":module.source+": cannot create the local revision cache"}
	if code.to_utf8_buffer().size() > Protocol.MAX_ARTIFACT:
		return {"error":module.source+": detached render exceeds the local revision size limit"}
	var file := FileAccess.open(artifact,FileAccess.WRITE)
	if file==null: return {"error":module.source+": cannot write the local revision artifact"}
	file.store_string(code)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		DirAccess.remove_absolute(artifact)
		return {"error":module.source+": cannot finish the revision artifact"}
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

func close() -> void:
	_clear_artifacts()
	if not _token.is_empty(): DirAccess.remove_absolute(Protocol.session_directory(_token))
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
	_last_build = -1
	last_result = {}
	restart_required = false
	_set_status("", &"closed")

func _set_status(message: String, state: StringName) -> void:
	outcome = state
	status = message
	status_changed.emit(message)
