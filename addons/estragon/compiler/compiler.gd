@tool
extends RefCounted
## Pure native compilation. Semantic validation/loading is an explicit next step.
const Model = preload("model.gd")
const Source = preload("source.gd")
const Frontend = preload("frontend.gd")
const Emitter = preload("emitter.gd")
const SourceMap = preload("source_map.gd")
const LiveLiterals = preload("live_literals.gd")

class Compilation extends RefCounted:
	var code: String
	var source_map: SourceMap
	var live: Dictionary
	var diagnostics: Array[Model.Diagnostic] = []
	var ok: bool:
		get: return diagnostics.is_empty() and source_map != null

static func compile(source: String, source_name: String = "<source>", output_path: String = "", project_sources = null, collect_live := false) -> Compilation:
	var result := Compilation.new()
	var frontend := Frontend.analyze(source, source_name, output_path, project_sources)
	result.diagnostics = frontend.diagnostics
	if not frontend.ok: return result
	var file := Source.new(source, source_name, output_path)
	var emitter := Emitter.new(frontend.module,file,collect_live)
	result.source_map = emitter.emit()
	result.code = result.source_map.code
	if collect_live: result.live = LiveLiterals.describe(file,emitter.live_sites,result.code)
	return result
