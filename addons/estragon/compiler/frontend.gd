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
	var profile = project_sources.profiler if project_sources!=null else null
	var start := Time.get_ticks_usec() if profile!=null else 0
	var file := Source.new(text, source_name, output_path, project_sources)
	if profile!=null:
		profile.elapsed("frontend.index",start)
		start = Time.get_ticks_usec()
	var parser := Parser.new(file)
	var result := Model.Result.new()
	var module := parser.parse()
	if profile!=null: profile.elapsed("frontend.parse",start)
	if module != null and file.diagnostics.is_empty():
		if profile!=null: start = Time.get_ticks_usec()
		Layouts.new(file).apply(module)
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
		Validator.new(file).validate(module)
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
		Data.new(file).apply(module)
		if profile!=null: profile.elapsed("frontend.data",start)
	result.tokens = parser.lexer.tokens
	result.diagnostics = file.diagnostics
	result.module = module if result.diagnostics.is_empty() else null
	return result
