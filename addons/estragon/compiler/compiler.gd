@tool
extends RefCounted
## Pure native compilation. Semantic validation/loading is an explicit next step.
const Model = preload("model.gd")
const Source = preload("source.gd")
const Frontend = preload("frontend.gd")
const Emitter = preload("emitter.gd")
const SourceMap = preload("source_map.gd")
const LiveBoundaries = preload("live_boundaries.gd")

class Compilation extends RefCounted:
	var code: String
	var source_map: SourceMap
	var live: Dictionary
	var import_projection := ""
	var diagnostics: Array[Model.Diagnostic] = []
	var analysis_notes: Dictionary = {}
	var ok: bool:
		get: return diagnostics.is_empty() and source_map != null

static func compile(source: String, source_name: String = "<source>", output_path: String = "", project_sources = null, collect_live := false) -> Compilation:
	var result := Compilation.new()
	var profile = project_sources.profiler if project_sources!=null else null
	var started := Time.get_ticks_usec() if profile!=null else 0
	var file := Source.new(source, source_name, output_path, project_sources)
	if profile!=null: profile.elapsed("frontend.index",started)
	var frontend := Frontend.analyze_source(file)
	result.diagnostics = frontend.diagnostics
	result.analysis_notes = file.analysis_notes
	result.import_projection = frontend.import_projection
	if not frontend.ok: return result
	# Only immutable text/index data belongs in a retained source map.
	file.project = null
	if profile!=null: started = Time.get_ticks_usec()
	var emitter := Emitter.new(frontend.module,file,collect_live)
	result.source_map = emitter.emit()
	if profile!=null:
		profile.elapsed("compiler.emit",started)
		started = Time.get_ticks_usec()
	if collect_live and not emitter.live_islands.is_empty():
		result.live = LiveBoundaries.describe(result.source_map, emitter.live_islands, emitter.live_factories, emitter._factory_class, emitter._element_class, frontend.module.indentation, profile)
	result.code = result.source_map.code
	if collect_live:
		if result.live.is_empty(): result.live = {"contract":LiveBoundaries.signature(result.code), "methods":{}, "source":source_name,"code":result.code.sha256_text()}
		result.live.native_code = result.code.replace("\r\n","\n").sha256_text()
	if profile!=null and collect_live: profile.elapsed("compiler.live",started)
	return result
