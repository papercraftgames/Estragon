@tool
extends Resource
## The debug transport carries presentation values only. No paths are opened
## and no Script is loaded or mutated in response to a debugger message.
const CHANNEL := "estragon_live_view"
const ENV := "ESTRAGON_LOCAL_LIVE_VIEW"
var tracking: Dictionary
var collecting := false
var overrides: Dictionary = {}
var active := false
var _attempted := false
var _token := ""
var _revision := 0
var _mismatched := false
var _manager: WeakRef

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
	# Track initial composition even if the editor handshake completes later.
	active = true
	EngineDebugger.send_message(CHANNEL+":hello",[_token])

func _capture(name: String, data: Array) -> bool:
	if data.is_empty() or data[0]!=_token: return false
	if name=="stop" and data.size()==1:
		_stop.call_deferred()
		return true
	if name!="apply" or data.size()!=3 or not data[1] is int or not data[2] is Dictionary: return false
	_apply.call_deferred(data[1],data[2])
	return true

func _apply(revision: int, replacement: Dictionary) -> void:
	if not active or revision<=_revision: return
	var manager = _manager.get_ref()
	if manager==null: return
	_revision = revision
	_mismatched = false
	var previous := overrides
	var affected: Dictionary = manager.refresh_live_view(replacement)
	_ack.call_deferred(revision,affected,previous)

func _ack(revision: int, affected: Dictionary, previous: Dictionary) -> void:
	if not active or revision!=_revision: return
	var manager = _manager.get_ref()
	if manager==null: return
	var result: Dictionary = manager.live_view_result(affected)
	if _mismatched: result.rejected += 1
	if result.rejected>0:
		manager.refresh_live_view(previous)
		_report.call_deferred(revision,result)
	else: _report(revision,result)

func _report(revision: int, result: Dictionary) -> void:
	if not active or revision!=_revision: return
	EngineDebugger.send_message(CHANNEL+":applied",[_token,revision,result])

func _stop() -> void:
	active = false
	_token = ""
	_manager = null
	if EngineDebugger.has_capture(CHANNEL): EngineDebugger.unregister_message_capture(CHANNEL)

func decorating() -> bool:
	return collecting or not overrides.is_empty()

func properties_for(script, site: String, props: Dictionary) -> Dictionary:
	if collecting and script is Script and not site.is_empty(): tracking[site] = true
	if not overrides.has(site) or not script is Script: return props
	var update: Dictionary = overrides[site]
	if update.script!=script.resource_path: return props
	var result := props.duplicate()
	for name in update.values:
		if name=="@rows": continue
		var pair: Array = update.values[name]
		if props.has(name) and is_same(props[name],pair[0]): result[name] = pair[1]
		elif not props.has(name) or not is_same(props[name],pair[1]): _mismatched = true
	return result

func rows_for(script, site: String, children: Array) -> Array:
	if children.is_empty() or not overrides.has(site) or not script is Script: return children
	var update: Dictionary = overrides[site]
	if update.script!=script.resource_path or not update.values.has("@rows"): return children
	var versions: Array = update.values["@rows"]
	var original: Array = versions[0]
	if children.size()!=original.size():
		_mismatched = true
		return children
	var known := {}
	for index in range(children.size()):
		var child = children[index]
		if child==null or not child.keyed or child.key!=original[index][0] or child.properties!=original[index][1]:
			_mismatched = true
			return children
		known[child.key] = child
	var prototype = children[0]
	var result := []
	for row in versions[1]:
		var previous = known.get(row[0])
		var location: String = previous.source if previous!=null else site
		result.append(prototype.get_script().new(prototype.type,row[1].duplicate(),{},[],location,row[0],true))
	return result
