@tool
extends RefCounted
## Native source -> typed frontend result. No emitter, subprocess or editor state.
const Model = preload("model.gd")
const Source = preload("source.gd")
const Parser = preload("parser.gd")
const Bindable = preload("bindable.gd")
const Validator = preload("validator.gd")
const Composition = preload("composition.gd")
const Layouts = preload("layouts.gd")
const RenderCalls = preload("render_calls.gd")
const ImportAliases = preload("import_aliases.gd")
const ComponentIDs = preload("component_ids.gd")
const Data = preload("data.gd")

static func analyze(text: String, source_name: String = "<source>", output_path: String = "", project_sources = null) -> Model.Result:
	return analyze_source(Source.new(text,source_name,output_path,project_sources))

static func analyze_source(file: Source) -> Model.Result:
	var project_sources = file.project
	var profile = project_sources.profiler if project_sources!=null else null
	file.native_tokens = {}
	var start := Time.get_ticks_usec() if profile!=null else 0
	var parser := Parser.new(file)
	var result := Model.Result.new()
	var module := parser.parse()
	for diagnostic in file.diagnostics: diagnostic.origin = "syntax"
	var authored_layouts: Layouts
	if profile!=null: profile.elapsed("frontend.parse",start)
	if module!=null and project_sources!=null and project_sources.track_import_projection:
		result.import_projection = _import_projection(file,module)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		authored_layouts = Layouts.new(file)
		authored_layouts.apply(module,true)
		if profile!=null: profile.elapsed("frontend.layouts",start)
	if module != null:
		if profile!=null: start = Time.get_ticks_usec()
		Bindable.new(file).apply(module)
		if profile!=null: profile.elapsed("frontend.bindable",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		Composition.new(file).apply(module)
		if profile!=null: profile.elapsed("frontend.composition",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		Validator.new(file,authored_layouts).validate(module)
		if profile!=null: profile.elapsed("frontend.validate",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		ComponentIDs.new(file).apply(module)
		if profile!=null: profile.elapsed("frontend.ids",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		ImportAliases.new(file).apply(module)
		if profile!=null: profile.elapsed("frontend.aliases",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		RenderCalls.new(file).apply(module)
		if profile!=null: profile.elapsed("frontend.render_calls",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		Data.new(file).apply(module,authored_layouts)
		if profile!=null: profile.elapsed("frontend.data",start)
	result.tokens = parser.lexer.tokens
	result.diagnostics = file.diagnostics
	result.module = module if result.diagnostics.is_empty() else null
	if profile!=null: profile.add("frontend.authored_native_tokens",file.native_tokens.size())
	file.native_tokens = null
	return result

# Component metadata, return types and the data-shape flag only consume
# GDScript ranges, bindable declarations and literal IDs. These visual values
# never enter those results. Preserve every other source slice, including
# markup structure, expression code, lexical names and all line breaks.
# Exported layouts have different consumers, so retain their complete source.
static func _import_projection(file: Source, module: Model.Module) -> String:
	var holes: Array[Model.Span] = []
	if not _visual_literals(module.parts,holes) or holes.is_empty(): return ""
	holes.sort_custom(func(a,b): return a.start.index<b.start.index)
	var pieces: Array[String] = []
	var cursor := 0
	for span in holes:
		if span.start.index<cursor: return ""
		pieces.append(file.text.substr(cursor,span.start.index-cursor))
		cursor = span.end.index
	pieces.append(file.text.substr(cursor))
	return JSON.stringify(pieces).sha256_text()

static func _visual_literals(parts: Array, holes: Array[Model.Span]) -> bool:
	for part in parts:
		if part is Model.Layout: return false
		if part is Model.GdExpression and not _visual_literals(part.parts,holes): return false
		if part is Model.Bindable and part.initializer!=null:
			# Initializers are declaration inputs. A layout inside one falls
			# outside the ordinary component-body certificate.
			var ignored: Array[Model.Span] = []
			if not _visual_literals(part.initializer.parts,ignored): return false
		if not part is Model.Component: continue
		for attr in part.attributes:
			if attr.value is Model.GdExpression and not _visual_literals(attr.value.parts,holes): return false
			if attr.value is Model.Literal and attr.value.value is String and attr.name in ["text","background_color","border_color","color","width","height","x","y","left","right","top","bottom"]:
				if attr.value.span.start.line==attr.value.span.end.line: holes.append(attr.value.span)
		for child in part.children:
			if child is Model.Literal and child.kind=="body-text" and child.span.start.line==child.span.end.line and not str(child.value).strip_edges().is_empty(): holes.append(child.span)
		if not _visual_literals(part.children,holes): return false
	return true
