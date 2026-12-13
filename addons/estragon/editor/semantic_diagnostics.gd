@tool
extends RefCounted
## Shared, revisioned editor diagnostics. Keep each instance on one worker.
const Compiler = preload("../compiler/compiler.gd")
const Emitter = preload("../compiler/emitter.gd")
const Source = preload("../compiler/source.gd")
const Model = preload("../compiler/model.gd")
const ProjectSources = preload("../compiler/project_sources.gd")
const ScriptValidation = preload("../compiler/script_validation.gd")
const Catalog = preload("components.gd")
const Native = preload("diagnostic_native.gd")
const CAPABILITY_VERSION := 1
const CACHE_LIMIT := 16
const CLOSURE_LIMIT := 64
const DIAGNOSTIC_LIMIT := 32

var _snapshot := ""
var _documents: Dictionary = {}
var _revisions: Dictionary = {}
var _scope: ProjectSources
var _context: Dictionary = {}
var _digest := ""
var _inventory_key := ""
var _hashes: Dictionary = {}
var _runtime: String = (Compiler as Script).resource_path.get_base_dir().get_base_dir().path_join("runtime")+"/"
var _trusted: Dictionary = {}
var _runtime_imports: Array = []
var _cache: Dictionary = {}
var _compiled: Dictionary = {}

func _init() -> void:
	for entry in Catalog.ITEMS:
		var script: Script = entry.script
		while script!=null:
			_trusted[script.resource_path] = script
			script = script.get_base_script()
	_runtime_imports = _trusted.keys()
	for resource in [Emitter.Preset,Emitter.State,Emitter.Binding,Emitter.Data,Emitter.Collection]:
		_runtime_imports.append(resource.resource_path)

static func capabilities() -> Dictionary:
	return {"version":CAPABILITY_VERSION,"coordinates":"utf32","native":Native.available(),
		"engine":Engine.get_version_info(),"warnings":Native.available()}

## All paths are exact project-relative resource paths. Context is supplied by
## the consumer, including its SDK identity and whether its project semantics
## fit the bare native profile. Never read missing authored inputs from disk.
func update(snapshot: String, documents: Dictionary, context: Dictionary = {}) -> Dictionary:
	if snapshot.is_empty(): return {"status":"invalid_snapshot"}
	var next := {}
	var revisions := {}
	var hashes := {}
	var scope := ProjectSources.new()
	scope.exact_snapshot = true
	scope.source_only = true
	scope.trusted_scripts = _trusted
	var identities: Array = []
	var paths := documents.keys()
	for path in paths:
		var document: Variant = documents[path]
		if not _path(path) or path.begins_with(_runtime) or not (path.ends_with(".gogo") or path.ends_with(".gd")):
			return {"status":"invalid_path","path":path}
		if not document is Dictionary or not document.get("text") is String or not document.get("revision") is String or document.revision.is_empty():
			return {"status":"invalid_document","path":path}
		if _documents.has(path) and _documents[path].revision==document.revision and _documents[path].text!=document.text:
			return {"status":"revision_conflict","path":path}
		next[path] = {"text":document.text,"revision":document.revision}
		revisions[path] = document.revision
		scope.overrides[path] = document.text
		if path.ends_with(".gogo"): scope.sources[path.trim_prefix("res://")] = true
	var globals: Variant = context.get("global_classes",{})
	if not globals is Dictionary: return {"status":"invalid_context"}
	var global_names: Array = globals.keys()
	for name in global_names:
		if not name is String or not name.is_valid_identifier() or not (next.has(globals[name]) or _trusted.has(globals[name])):
			return {"status":"invalid_context","global":name}
		scope.snapshot_globals[name] = _output(globals[name])
	global_names.sort()
	paths.sort()
	for path in paths:
		hashes[path] = _hashes[path] if _documents.has(path) and _documents[path].text==next[path].text else next[path].text.sha256_text()
		identities.append([path,hashes[path]])
	for name in global_names: identities.append([name,globals[name]])
	var warning_settings: Variant = context.get("warning_settings",{})
	if not warning_settings is Dictionary: return {"status":"invalid_context"}
	var warnings := {}
	for name in warning_settings:
		var value: Variant = warning_settings[name]
		if not name is String or not name.is_valid_identifier() or not (value is bool or value is int):
			return {"status":"invalid_context"}
		warnings[name] = value
	var configuration := {"native_profile":context.get("native_profile",false)==true,"sdk_revision":str(context.get("sdk_revision","")),
		"project_revision":str(context.get("project_revision","")),"warning_settings":warnings}
	if snapshot==_snapshot and (next!=_documents or configuration!=_context or scope.snapshot_globals!=_scope.snapshot_globals):
		return {"status":"revision_conflict"}
	_snapshot = snapshot
	_documents = next
	_scope = scope
	_context = configuration
	_revisions = revisions
	_hashes = hashes
	_inventory_key = JSON.stringify([paths,scope.snapshot_globals]).sha256_text()
	_digest = JSON.stringify([identities,configuration]).sha256_text()
	return {"status":"ok","snapshot":snapshot,"content":_digest}

func analyze(snapshot: String, path: String, cancelled: Callable = Callable()) -> Dictionary:
	if snapshot.is_empty() or snapshot!=_snapshot: return {"status":"stale_snapshot","snapshot":snapshot}
	if not _documents.has(path): return {"status":"outside_snapshot","snapshot":snapshot,"path":path}
	if not cancelled.is_valid(): cancelled = _never_cancelled
	if cancelled.call(): return {"status":"cancelled","snapshot":snapshot}
	var key := [_digest,path]
	var cached := _cache.has(key)
	var result: Dictionary = _cache.get(key,{})
	if not cached:
		result = _analyze(path,cancelled)
		if cancelled.call() or result.get("reason","")=="cancelled": return {"status":"cancelled","snapshot":snapshot}
		if not result.get("retryable",false):
			if _cache.size()>=CACHE_LIMIT: _cache.erase(_cache.keys()[0])
			_cache[key] = result
	result = result.duplicate(true)
	if path.ends_with(".gd"): result.coverage.frontend = "not_applicable"
	result.merge({"status":"ok","version":CAPABILITY_VERSION,"coordinates":"utf32","snapshot":snapshot,
		"path":path,"revision":_revisions[path],"dependencies":_revisions.duplicate(),"content":_digest,
		"sdk_revision":_context.sdk_revision,"project_revision":_context.project_revision,
		"engine":Engine.get_version_info(),"cached":cached,"warnings":"unavailable"})
	for record in result.records:
		record.snapshot = snapshot
		record.revision = _revisions[record.path]
		record.coordinates = "utf32"
	return result

static func _never_cancelled() -> bool:
	return false

func _analyze(path: String, cancelled: Callable) -> Dictionary:
	var start := Time.get_ticks_usec()
	var compilation = _compile(path)
	var frontend_usec := Time.get_ticks_usec()-start
	var records: Array = []
	if compilation!=null and not compilation.ok:
		var blocked: bool = compilation.diagnostics[0].code=="dependency_outside_snapshot"
		if not blocked:
			_frontend_records(path,compilation,records)
			return _coverage(records,"not_run","frontend_errors",{"frontend_usec":frontend_usec})
		var incomplete := _coverage([],"blocked","dependency_outside_snapshot",{"frontend_usec":frontend_usec},path)
		incomplete.coverage.frontend = "incomplete"
		incomplete.detail = compilation.diagnostics[0].message
		return incomplete
	if not Native.available():
		return _coverage(records,"unavailable","native_capability_unavailable",{"frontend_usec":frontend_usec})
	if not _context.native_profile:
		return _coverage(records,"unavailable","project_context_outside_native_profile",{"frontend_usec":frontend_usec})
	var outputs := {}
	for input in _documents:
		var output := _output(input)
		if outputs.has(output):
			return _coverage(records,"blocked","generated_path_collision",{"frontend_usec":frontend_usec})
		outputs[output] = input
	var root := _output(path)
	var pending: Array = [root]
	var results := {root:compilation}
	var scripts := {}
	var globals := _scope.snapshot_globals.duplicate()
	for entry in Catalog.ITEMS:
		var script: Script = entry.script
		var name := str(script.call("get_global_name")) if script.has_method("get_global_name") else ""
		if not name.is_empty() and not globals.has(name): globals[name] = Catalog.path(entry)
	while not pending.is_empty():
		if cancelled.call(): return _coverage([],"blocked","cancelled")
		if scripts.size()>=CLOSURE_LIMIT: return _coverage(records,"blocked","native_dependency_budget")
		var output: String = pending.pop_front()
		if scripts.has(output) or output in _runtime_imports: continue
		if not outputs.has(output): return _coverage(records,"blocked","dependency_outside_snapshot",{},output)
		var authored: String = outputs[output]
		if not results.has(output): results[output] = _compile(authored)
		var item = results[output]
		if item!=null and not item.ok:
			_frontend_records(authored,item,records)
			return _coverage(records,"blocked","dependency_frontend_errors",{},authored)
		var code: String = item.code if item!=null else _documents[authored].text
		var imports := Native.imports(code,output)
		if imports.has("reason"): return _coverage(records,"blocked",imports.reason,{},authored)
		scripts[output] = code
		pending.append_array(imports.paths)
		for name in globals:
			if imports.identifiers.has(name): pending.append(globals[name])
	# Exclude unexamined globals. All references in admitted scripts were walked.
	for name in globals.keys():
		if not globals[name].begins_with(_runtime) and not scripts.has(globals[name]): globals.erase(name)
	var timings := {"frontend_usec":frontend_usec,"closure_usec":Time.get_ticks_usec()-start-frontend_usec}
	var native := Native.check(root,scripts,globals,_context.warning_settings,cancelled)
	if native.has("reason"):
		var failed := _coverage(records,"blocked",native.reason,timings)
		failed.retryable = native.reason.begins_with("native_worker") or native.reason.begins_with("native_mirror")
		return failed
	timings.merge({"mirror_usec":native.mirror_usec,"worker_usec":native.worker_usec})
	var unlocated: Array = []
	var native_sources := {}
	for message in native.messages:
		if records.size()+unlocated.size()>=DIAGNOSTIC_LIMIT: break
		var output: String = message.path
		if not results.has(output):
			if message not in unlocated: unlocated.append(message)
			continue
		var authored: String = outputs[output]
		var item = results[output]
		var diagnostic := Model.Diagnostic.new()
		if not native_sources.has(authored):
			native_sources[authored] = item.source_map.source if item!=null else Source.new(_documents[authored].text,authored)
		var source: Source = native_sources[authored]
		var precision := "line"
		if item != null:
			message.allow_unknown = true
			diagnostic = ScriptValidation._native_diagnostic(item,message,output)
			precision = diagnostic.native.get("precision","line")
		else:
			diagnostic.message = message.message
			diagnostic.native = message.duplicate()
			var line := int(message.line)
			var first := source.line_start(line)
			var last := source.line_start(line+1)
			while last>first and source.text[last-1] in ["\r","\n"]: last -= 1
			if line>0 and first<source.text.length(): diagnostic.span = source.span(first,last)
		diagnostic.origin = "native"
		if diagnostic.span==null:
			if message not in unlocated: unlocated.append(message)
		else:
			var record := _record(authored,source,diagnostic,precision)
			if record not in records: records.append(record)
	var reason := ""
	var errors := records.filter(func(record): return record.severity=="error")
	if unlocated.any(func(message): return message.severity=="error") or native.error!=OK and errors.is_empty(): reason = "native_diagnostics_without_authored_location"
	elif errors.any(func(record): return record.path!=path): reason = "dependency_native_errors"
	elif native.messages.size()>DIAGNOSTIC_LIMIT: reason = "native_diagnostic_budget"
	elif compilation!=null and not compilation.analysis_notes.is_empty(): reason = "inferred_component_contract"
	var result := _coverage(records,"checked" if reason.is_empty() else "incomplete",reason,timings)
	result.native_details = unlocated
	result.warnings = "native" if native.warnings else "unavailable"
	return result

func _compile(path: String):
	if not path.ends_with(".gogo"): return null
	var previous: Dictionary = _compiled.get(path,{})
	if previous.get("inventory")==_inventory_key and previous.get("source")==_hashes[path]:
		var current := true
		for dependency in previous.dependencies:
			if previous.dependencies[dependency]!=_hashes.get(dependency):
				current = false
				break
		if current: return previous.compilation
	_scope.reads.clear()
	_scope.observed.clear()
	var compilation := Compiler.compile(_documents[path].text,path,_output(path),_scope)
	var dependencies := {}
	for dependency in _scope.reads.keys()+_scope.observed.keys():
		dependencies[dependency] = _hashes.get(dependency)
	if not _compiled.has(path) and _compiled.size()>=CACHE_LIMIT: _compiled.erase(_compiled.keys()[0])
	_compiled[path] = {"source":_hashes[path],"inventory":_inventory_key,"dependencies":dependencies,"compilation":compilation}
	return compilation

func _frontend_records(path: String, compilation, records: Array) -> void:
	var source := Source.new(_documents[path].text,path)
	for diagnostic in compilation.diagnostics:
		records.append(_record(path,source,diagnostic,"point" if diagnostic.span.start.index==diagnostic.span.end.index else "range"))

static func _record(path: String, source: Source, diagnostic: Model.Diagnostic, precision: String) -> Dictionary:
	return {"path":path,"severity":diagnostic.native.get("severity","error"),"origin":diagnostic.origin,"message":diagnostic.message,
		"range":{"start":source.code_point(diagnostic.span.start),"end":source.code_point(diagnostic.span.end)},
		"precision":precision,"code":diagnostic.code,"native":diagnostic.native}

static func _coverage(records: Array, native: String, reason: String, timings: Dictionary = {}, dependency := "") -> Dictionary:
	return {"records":records,"coverage":{"frontend":"error" if records.any(func(item): return item.origin!="native") else "checked","native":native},
		"reason":reason,"blocking_path":dependency,"timings":timings}

static func _path(path: Variant) -> bool:
	if not path is String or not path.begins_with("res://") or path!=path.simplify_path(): return false
	var tail: String = path.trim_prefix("res://")
	if "\\" in tail or ":" in tail or tail.begins_with("/") or tail.ends_with("/"): return false
	for part in tail.split("/"):
		if part.begins_with(".") or not part.is_valid_filename(): return false
	return true

static func _output(path: String) -> String:
	if not path.ends_with(".gogo"): return path
	return "res://"+ProjectSources.output_for(path.trim_prefix("res://"))
