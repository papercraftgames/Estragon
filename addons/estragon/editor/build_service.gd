@tool
extends RefCounted
## Native project build. No editor UI, processes or external tool configuration.
const LiveProtocol = preload("../runtime/composition/live_protocol.gd")
const Profile = preload("profile.tres")
const Compiler = preload("../compiler/compiler.gd")
const Validation = preload("../compiler/script_validation.gd")
const Dependencies = preload("script_dependencies.gd")
const ProjectSources = preload("../compiler/project_sources.gd")
const CONFIG := "gogo.config.json"
var _project_sources
const EXCLUDED := ["generated", "node_modules", "tests", "vendor"]
var _project: String
var _report := {"ok": false, "outputs": [], "changed": [], "diagnostics": [], "source_diagnostics": [], "isolated_preflight": {"status": "UNTESTED"}}
var _sources: Dictionary = {}
var _staging: String
var _previous_code: Dictionary = {}
var _dependency_tokens: Dictionary = {}
var _collect_live := false
var _witness: Dictionary = {}
var _memo: Dictionary = {}
var _warm := false
var _resolved_edges: Dictionary = {}
var _closures: Dictionary = {}
var _native_tokens: Dictionary = {}
var _native_checked: Dictionary = {}
var _observed_now: Dictionary = {}

static func run_build(project: String = "res://", retired: Array = [], dependency_tokens = null, collect_live := false, witness: Dictionary = {}, memo: Dictionary = {}, warm := false) -> Dictionary:
	var build := new()
	if dependency_tokens!=null: build._dependency_tokens = dependency_tokens
	build._project = ProjectSettings.globalize_path(project).simplify_path().trim_suffix("/")
	build._collect_live = collect_live
	if collect_live:
		build._report.live_protocol = LiveProtocol.VERSION
		build._report.live_project = build._project
		build._report.live_build = Time.get_ticks_usec()
		build._report.live_inputs = witness.get("files", {})
	build._witness = witness
	build._memo = memo
	build._native_tokens = memo.get("native_tokens",{})
	build._warm = warm
	return build._run(retired)

func _fail(message: String) -> void:
	_report.diagnostics.append(message)

func _fail_source(diagnostic) -> void:
	_fail(diagnostic.format())
	_report.source_diagnostics.append({"source":diagnostic.source_name,"line":diagnostic.span.start.line,"column":diagnostic.span.start.column,"end_line":diagnostic.span.end.line,"end_column":diagnostic.span.end.column,"message":diagnostic.message})
	if not diagnostic.native.is_empty(): _report.source_diagnostics.back().native = diagnostic.native

func _scope():
	if _project_sources == null: _project_sources = ProjectSources.new(_project)
	return _project_sources
func _safe(path: String) -> bool:
	var scope = _scope()
	var before: int = scope.errors.size()
	var valid: bool = scope.safe(path)
	_report.diagnostics.append_array(scope.errors.slice(before))
	return valid
func _discover() -> void:
	var scope = _scope()
	scope.discover()
	_sources = scope.sources
	_report.diagnostics.append_array(scope.errors)
static func output_for(source: String) -> String: return ProjectSources.output_for(source)

func _run(retired: Array = []) -> Dictionary:
	if Profile.is_enabled(): _scope().profiler = Profile
	var directory := DirAccess.open(_project)
	_report["symlink_checks"] = {"status": "PASS" if directory != null and directory.has_method("is_link") else "BLOCKED", "reason": "Symlink-free source/output paths are required; older engines cannot introspect links. Lexical path containment remains enforced."}
	var discovery_start := Time.get_ticks_usec()
	if _witness.has("inventory"):
		var inventory: Dictionary = _witness.inventory
		_sources = inventory.sources
		_scope().sources = _sources
		_scope().discovered = true
		_report.diagnostics.append_array(inventory.errors)
	else: _discover()
	if Profile.is_enabled(): Profile.elapsed("build.discovery",discovery_start)
	if not _report.diagnostics.is_empty(): return _report
	var sources := _sources.keys()
	sources.sort()
	var compiled: Array[Dictionary] = []
	var environment := _environment()
	var reuse: bool = _warm and _memo.get("environment") == environment and _memo.get("sources") == _sources and _memo.get("artifacts") == _witness.get("outputs") and _memo.get("live") == _collect_live
	_report.work = {"read":0,"compiled":0,"reused":0,"validated":0,"written":0,"import_cutoffs":0}
	_scope().track_import_projection = not _witness.is_empty()
	_scope().native_signal_tokens = _memo.get("signal_tokens",{}).duplicate()
	var entered := {}
	var stable := {}
	# Cold Play retains a full coherent source snapshot. Warm source reads are
	# lazy, and all compilers in the build share the same immutable snapshot.
	if not reuse:
		for source in sources: _snapshot(source)
	if not _report.diagnostics.is_empty(): return _report
	var compile_start := Time.get_ticks_usec()
	_report.timing = {"discovery_snapshot_us":compile_start-discovery_start}
	var invalid := _changed_consumers(entered,stable) if reuse else {}
	var entries := {}
	for source in sources:
		var key := _resource_path(source)
		var previous: Dictionary = _memo.get("entries",{}).get(key,{})
		var reusable: bool = reuse and not invalid.has(key) and _native_metadata_current(previous,stable)
		if reusable:
			_report.work.reused += 1
			entries[key] = _advance_observations(previous,stable)
		else:
			entries[key] = entered[key] if entered.has(key) else _compile_entry(source)
			if entries[key].is_empty(): return _report
			if not entries[key].result.ok:
				for diagnostic in entries[key].result.diagnostics: _fail_source(diagnostic)
				continue
		compiled.append({"source":source,"output":output_for(source),"result":entries[key].result,"entry":entries[key],"reused":reusable})
	if not _report.diagnostics.is_empty(): return _report

	_report.work.read = _scope().texts.size()
	if Profile.is_enabled(): Profile.elapsed("build.compile",compile_start)
	var dependencies_start := Time.get_ticks_usec()
	_report.timing.compile_us = dependencies_start-compile_start
	compiled = _validation_order(compiled)
	if Profile.is_enabled(): Profile.elapsed("build.dependencies",dependencies_start)
	if not _report.diagnostics.is_empty(): return _report
	var publication_start := Time.get_ticks_usec()
	_report.timing.graph_us = publication_start-dependencies_start
	var writes: Dictionary = {}
	for item in compiled:
		_report.outputs.append(item.output)
		var entry: Dictionary = entries[_resource_path(item.source)]
		if not entry.has("outputs"):
			entry.outputs = [item.result.code.to_utf8_buffer(),item.result.source_map.serialize().to_utf8_buffer()]
		writes[item.output] = entry.outputs[0]
		writes[item.output + ".map.json"] = entry.outputs[1]
	for path in retired:
		if not writes.has(path): writes[path] = null
	_report.background_artifacts = {}
	for path in writes:
		if writes[path] != null: _report.background_artifacts[_resource_path(path)] = preload("background_changes.gd").digest(writes[path])
	for path in writes:
		if not _safe(_project.path_join(path)): return _report
	# Stage new bytes; retain old files by rename so rollback preserves their
	# content and timestamps. No filesystem notifications until commit succeeds.
	var stage := _project.path_join(".godot/estragon/transaction-%d" % get_instance_id())
	_staging = stage
	if not _safe(stage): return _report
	if DirAccess.make_dir_recursive_absolute(stage) != OK:
		_fail("Cannot create native Gogo staging directory")
		return _report
	var operations: Array[Dictionary] = []
	for path in writes:
		var target := _project.path_join(path)
		var exists := FileAccess.file_exists(target)
		var bytes: Variant = writes[path]
		if bytes == null and not exists: continue
		if exists:
			var old_file := FileAccess.open(target, FileAccess.READ)
			if old_file == null:
				_fail("Cannot read existing generated output: " + path)
				_cleanup(operations)
				return _report
			var old_bytes := old_file.get_buffer(old_file.get_length())
			old_file.close()
			if path.ends_with(".gd"): _previous_code[path] = old_bytes.get_string_from_utf8()
			if bytes != null and old_bytes == bytes: continue
		var operation := {"path": path, "target": target, "old": stage.path_join("old-%d" % operations.size()), "new": stage.path_join("new-%d" % operations.size()), "existed": exists, "installed": false, "backed_up": false}
		if not _safe(operation.old) or not _safe(operation.new): return _report
		operations.append(operation)
		if bytes != null:
			var file := FileAccess.open(operation.new, FileAccess.WRITE)
			if file == null:
				_fail("Cannot stage generated output: " + path)
				_cleanup(operations)
				return _report
			file.store_buffer(bytes)
			file.flush()
			var write_error := file.get_error()
			file.close()
			if write_error != OK:
				_fail("Cannot write generated output: " + path)
				_cleanup(operations)
				return _report
	for operation in operations:
		if DirAccess.make_dir_recursive_absolute(operation.target.get_base_dir()) != OK:
			_fail("Cannot create generated directory: " + operation.path)
			break
		if operation.existed:
			if DirAccess.rename_absolute(operation.target, operation.old) != OK:
				_fail("Cannot back up generated output: " + operation.path)
				break
			operation.backed_up = true
		if writes[operation.path] != null:
			if DirAccess.rename_absolute(operation.new, operation.target) != OK:
				_fail("Cannot publish generated output: " + operation.path)
				break
			operation.installed = true
	var cache_state: Array[Dictionary] = []
	var isolated := Validation.supports_isolated_path()
	_report.isolated_preflight = {"status": "UNTESTED" if isolated else "BLOCKED", "reason": "" if isolated else "Unavailable native path API; mandatory transactional actual-path validation used instead"}
	var validation_start := Time.get_ticks_usec()
	_report.timing.stage_us = validation_start-publication_start
	if _report.diagnostics.is_empty():
		for item in compiled:
			if isolated:
				var started := Time.get_ticks_usec() if Profile.is_enabled() else 0
				var checked := Validation.validate(item.result, _resource_path(item.output))
				if Profile.is_enabled(): Profile.elapsed("build.isolated_reload",started)
				for diagnostic in checked.diagnostics: _fail_source(diagnostic)
				if not checked.ok:
					_report.isolated_preflight.status = "FAIL"
					break
			# Owner-approved older-engine capability contract: isolated validation is unavailable,
			# never simulated with a cached Script. Native actual-path reload is
			# mandatory, including no-op builds, before this transaction can commit.
			_report.work.validated += 1
			var actual_started := Time.get_ticks_usec() if Profile.is_enabled() else 0
			_refresh_cache(item, cache_state)
			if Profile.is_enabled(): Profile.elapsed("build.actual_reload",actual_started)
			if not _report.diagnostics.is_empty(): break
	if Profile.is_enabled(): Profile.elapsed("build.validation",validation_start)
	_report.timing.actual_path_us = Time.get_ticks_usec()-validation_start
	if not _report.diagnostics.is_empty():
		_rollback(operations)
		_restore_cache(cache_state)
	else:
		if isolated and not compiled.is_empty(): _report.isolated_preflight.status = "PASS"
		for operation in operations: _report.changed.append(operation.path)
		_report.ok = true
		_report.work.written = operations.size()
		var bookkeeping := Time.get_ticks_usec() if Profile.is_enabled() else 0
		var reverse := {}
		for item in compiled:
			var key := _resource_path(item.source)
			var paths: Array = entries[key].reads.keys() + _dependency_closure(_resource_path(item.output))
			for path in paths:
				var authored: String = _authored_dependency(path)
				if not reverse.has(authored): reverse[authored] = []
				if not key in reverse[authored]: reverse[authored].append(key)
		if not _witness.is_empty():
			_memo.clear()
			_memo.merge({"entries":entries,"sources":_sources,"environment":environment,"files":_witness.files,
				"artifacts":_report.background_artifacts,"live":_collect_live,"reverse":reverse,
				"signal_tokens":_scope().native_signal_tokens,"native_tokens":_native_tokens})
		if _collect_live:
			var live := {}
			for item in compiled:
				live[item.output] = item.result.live.duplicate()
				live[item.output].dependencies = _dependency_closure(_resource_path(item.output))+entries[_resource_path(item.source)].reads.keys().filter(func(path): return path!=_resource_path(item.source)).map(func(path): return _resource_path(output_for(str(path).trim_prefix("res://"))) if str(path).ends_with(".gogo") else path)
				live[item.output].dependencies.sort()
			_report.live_environment = environment
			_report.live = live
		if Profile.is_enabled(): Profile.elapsed("build.bookkeeping",bookkeeping)
	_cleanup(operations)
	return _report

func _compile_entry(source: String) -> Dictionary:
	var scope = _scope()
	scope.reads = {}
	scope.native_reads = {}
	scope.observed = {}
	scope.projected_reads = {}
	scope.opaque_reads = {}
	var before: int = _report.diagnostics.size()
	if not scope.texts.has(source): _snapshot(source)
	if _report.diagnostics.size()!=before: return {}
	_report.work.compiled += 1
	var result := Compiler.compile(scope.read(source),source,_resource_path(output_for(source)),scope,_collect_live)
	return {"result":result,"reads":scope.reads,"native":scope.native_reads,"observed":scope.observed,
		"projected_reads":scope.projected_reads,"opaque_reads":scope.opaque_reads}

func _projected_edge(entry: Dictionary, path: String) -> bool:
	return entry.get("projected_reads",{}).has(path) and not entry.get("opaque_reads",{}).has(path)

func _changed_consumers(entered: Dictionary, stable: Dictionary) -> Dictionary:
	var invalid := {}
	var pending: Array = []
	var changed: Array = _witness.files.keys()
	changed.sort()
	for path in changed:
		if _memo.files.get(path)==_witness.files[path]: continue
		invalid[path] = true
		pending.append(path)
		var source: String = _scope().authored(path)
		var previous: Dictionary = _memo.entries.get(path,{})
		if not _sources.has(source) or previous.is_empty() or previous.result.import_projection.is_empty(): continue
		var entry := _compile_entry(source)
		if entry.is_empty(): continue
		entered[path] = entry
		if entry.result.ok and entry.result.import_projection==previous.result.import_projection:
			stable[path] = _witness.files[path]
	# Previous metadata reads include inherited component paths. Preserve the
	# conservative reverse closure for unknown, exported-layout and native-only
	# edges, including dependencies reached through a recompiled consumer.
	while not pending.is_empty():
		var path: String = pending.pop_back()
		for dependent in _memo.reverse.get(path,[]):
			if invalid.has(dependent): continue
			if stable.has(path) and _projected_edge(_memo.entries.get(dependent,{}),path):
				_report.work.import_cutoffs += 1
				continue
			invalid[dependent] = true
			pending.append(dependent)
	return invalid

func _advance_observations(entry: Dictionary, stable: Dictionary) -> Dictionary:
	var next := entry
	for path in stable:
		if not entry.observed.has(path) or not _projected_edge(entry,path): continue
		if is_same(next,entry):
			next = entry.duplicate()
			next.observed = entry.observed.duplicate()
		next.observed[path] = stable[path]
	return next

func _snapshot(source: String) -> void:
	var input := FileAccess.open(_project.path_join(source), FileAccess.READ)
	if input == null:
		_fail(source + ": cannot read source (" + error_string(FileAccess.get_open_error()) + ")")
		return
	_report.work.read += 1
	_scope().texts[source] = input.get_as_text()

func _environment() -> Dictionary:
	var external := {}
	for path in _witness.get("files",{}):
		# A source sidecar is resolved through the editor's class/UID inventory.
		# All other observed native dependencies are conservative build inputs.
		if not str(path).ends_with(".gogo"):
			external[path] = _witness.files[path]
	return {"external":external,"classes":_witness.get("classes",[])}

func _native_metadata_current(entry: Dictionary, stable: Dictionary) -> bool:
	if entry.is_empty(): return false
	for path in entry.observed:
		if not _observed_now.has(path):
			_observed_now[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "<missing>"
		if entry.observed[path]==_observed_now[path]: continue
		if stable.get(path)!=_observed_now[path] or not _projected_edge(entry,path): return false
	for path in entry.native:
		var script: Script = entry.native[path]
		if script==null: return false
		var id := script.get_instance_id()
		if not _native_checked.has(id):
			_native_checked[id] = ResourceLoader.has_cached(path) and ResourceLoader.load(path,"GDScript")==script and script.can_instantiate() and script.source_code.replace("\r\n","\n")==FileAccess.get_file_as_string(path).replace("\r\n","\n")
		if not _native_checked[id]: return false
	return true

func _authored_dependency(path: String) -> String:
	var output := path.trim_prefix("res://")
	if output.get_base_dir().get_file()=="generated":
		var source := output.get_base_dir().get_base_dir().path_join(output.get_file().get_basename()+".gogo")
		if _sources.has(source): return _resource_path(source)
	return path

func _rollback(operations: Array[Dictionary]) -> void:
	for index in range(operations.size() - 1, -1, -1):
		var operation := operations[index]
		if operation.installed and DirAccess.remove_absolute(operation.target) != OK:
			_fail("Cannot remove rejected output during rollback: " + operation.path)
		if operation.backed_up and DirAccess.rename_absolute(operation.old, operation.target) != OK:
			_fail("Cannot restore output; backup retained at " + operation.old)
			operation.backed_up = false # Preserve the backup for manual recovery.

func _cleanup(operations: Array[Dictionary]) -> void:
	for operation in operations:
		DirAccess.remove_absolute(operation.new)
		if operation.backed_up: DirAccess.remove_absolute(operation.old)
	DirAccess.remove_absolute(_staging)

func _resource_path(output: String) -> String:
	return "res://" + output if _project == ProjectSettings.globalize_path("res://").trim_suffix("/") else _project.path_join(output)

func _refresh_cache(item: Dictionary, state: Array[Dictionary]) -> void:
	# GDScript also has an internal cache not exposed by get_cached_ref().
	# Loading the validated path retrieves its existing Script identity.
	var path := _resource_path(item.output)
	var was_cached := ResourceLoader.has_cached(path)
	var script: GDScript
	if not Validation.supports_isolated_path() and not was_cached and not _previous_code.has(item.output):
		# First publication has no previous resource to preserve. Establish the
		# actual native path inside the transaction and compile exactly once.
		script = GDScript.new()
		script.resource_path = path
	else:
		script = ResourceLoader.load(path, "GDScript") as GDScript
	if script == null:
		_fail("Cannot load validated generated script: " + item.output)
		return
	# Matching source bytes cannot prove which implementation is compiled.
	# Reload the actual Script even on no-op builds; keep_state preserves owners.
	state.append({"script": script, "previous": script.source_code if was_cached else _previous_code.get(item.output), "output": item.output})
	var checked := Validation.reload_script(item.result, script, true)
	for diagnostic in checked.diagnostics: _fail_source(diagnostic)

func _restore_cache(state: Array[Dictionary]) -> void:
	for item in state:
		if item.previous == null:
			# Failed first publication must not leave an invalid cached resource.
			item.script.resource_path = ""
		else: item.script.source_code = item.previous
	for item in state:
		if item.previous != null and item.script.reload(true) != OK: _fail("Cannot restore cached script: " + item.output)

func _validation_order(compiled: Array[Dictionary]) -> Array[Dictionary]:
	var by_path: Dictionary = {}
	for item in compiled:
		by_path[_resource_path(item.output)] = item
		# Reused output has the same path and native class/UID environment.
		# Keep its exact graph edges and original diagnostic positions.
		if item.reused and item.entry.has("dependencies"):
			item.dependency_locations = item.entry.dependency_locations
			item.dependencies = item.entry.dependencies
		else:
			item.dependency_locations = {}
			item.dependencies = Dependencies.paths(item.result.code,_resource_path(item.output),item.dependency_locations,false,_dependency_tokens)
			item.entry.dependencies = item.dependencies
			item.entry.dependency_locations = item.dependency_locations
	var ordered: Array[Dictionary] = []
	var visited: Dictionary = {}
	for item in compiled: _visit_dependencies(_resource_path(item.output),item,by_path,visited,[],ordered)
	return ordered

func _dependency_closure(path: String) -> Array:
	if _closures.has(path): return _closures[path]
	var pending: Array = Array(_resolved_edges.get(path,[]))
	var visited := {}
	while not pending.is_empty():
		var dependency: String = pending.pop_back()
		if visited.has(dependency): continue
		visited[dependency] = true
		pending.append_array(Array(_resolved_edges.get(dependency,[])))
	var closure := visited.keys()
	_closures[path] = closure
	return closure

func _dependency_error(item: Dictionary, path: String, message: String) -> void:
	var generated = item.dependency_locations.get(path)
	var point = item.result.source_map.original_position(generated.line,generated.column) if generated != null else null
	var source = item.result.source_map.source
	var diagnostic := preload("../compiler/model.gd").Diagnostic.new()
	diagnostic.source_name = source.name
	diagnostic.span = source.span(point.index if point!=null else 0)
	diagnostic.message = message
	_fail_source(diagnostic)

func _visit_dependencies(path: String, origin: Dictionary, by_path: Dictionary, visited: Dictionary, chain: Array, ordered: Array[Dictionary]) -> void:
	if not _report.diagnostics.is_empty(): return
	if visited.get(path,0)==1:
		_dependency_error(origin,path,"Cyclic Gogo/source preload dependency: "+" -> ".join(chain+[path]))
		return
	if visited.get(path,0)==2: return
	visited[path] = 1
	var dependencies: PackedStringArray = []
	if by_path.has(path):
		origin = by_path[path]
		dependencies = origin.dependencies
	elif path.get_base_dir().get_file()=="generated" and (FileAccess.file_exists(path+".map.json") or FileAccess.file_exists(path.get_base_dir().get_base_dir().path_join(path.get_file().get_basename()+".gogo"))):
		_dependency_error(origin,path,"Gogo dependency is missing or outside configured source roots: "+path)
		return
	elif path.ends_with(".gd") and FileAccess.file_exists(path) and ProjectSettings.globalize_path(path).begins_with(_project+"/"):
		if not _safe(ProjectSettings.globalize_path(path)): return
		dependencies = Dependencies.paths(FileAccess.get_file_as_string(path),path,{},false,_native_tokens)
	_resolved_edges[path] = dependencies
	for dependency in dependencies: _visit_dependencies(dependency,origin,by_path,visited,chain+[path],ordered)
	visited[path] = 2
	if by_path.has(path): ordered.append(by_path[path])

## Same discovery exclusions/containment as builds; no writes or config changes.
static func creation_check(path: String) -> Dictionary:
	var relative := path.trim_prefix("res://")
	if not path.begins_with("res://") or path.get_extension() != "gogo" or "\\" in relative or ":" in relative:
		return {"ok":false,"message":"Choose a .gogo file beneath res://."}
	for part in relative.split("/"):
		if part.is_empty() or not part.is_valid_filename() or part.begins_with(".") or part in EXCLUDED: return {"ok":false,"message":"This path is invalid or excluded from Gogo compilation. Choose a valid filename in a configured source root."}
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		return {"ok":false,"message":"A file or directory already exists. New Gogo Component never overwrites existing source; choose another filename."}
	if not DirAccess.dir_exists_absolute(path.get_base_dir()): return {"ok":false,"message":"Create/select an existing project directory first."}
	var check := new()
	check._project = ProjectSettings.globalize_path("res://").trim_suffix("/")
	if not check._safe(ProjectSettings.globalize_path(path)): return {"ok":false,"message":"Unsafe source path: "+str(check._report.diagnostics)}
	if not FileAccess.file_exists("res://"+CONFIG):
		return {"ok":not relative.begins_with("addons/"),"message":"Default discovery excludes the top-level addons directory; choose a project source directory."}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string("res://"+CONFIG)) != OK: return {"ok":false,"message":CONFIG+": "+json.get_error_message()}
	var config: Variant = json.data
	if not config is Dictionary or config.size() != 2 or config.get("version") != 1 or not config.get("source_roots") is Array or config.source_roots.is_empty():
		return {"ok":false,"message":CONFIG+": expected version 1 and nonempty source_roots."}
	var eligible := false
	for root in config.source_roots:
		if not root is String or root.is_empty() or root.is_absolute_path() or ":" in root or "\\" in root: return {"ok":false,"message":CONFIG+": invalid source root"}
		for part in root.split("/"):
			if part.begins_with(".") or part in EXCLUDED: return {"ok":false,"message":CONFIG+": invalid source root"}
		if relative == root or relative.begins_with(root.trim_suffix("/")+"/"): eligible = true
	return {"ok":eligible,"message":"Choose a location included by gogo.config.json source_roots: "+str(config.source_roots)}
