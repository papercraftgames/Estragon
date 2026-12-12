@tool
extends RefCounted
## Shared static instance declarations for compiler and source-only editor index.
const Model = preload("model.gd")
const Lexer = preload("lexer.gd")
const Resolver = preload("native/resolver.gd")
var file
var resolver
var tokens: Array = []
var members := {}
var declarations: Array = []
func _init(source) -> void:
	file = source
func apply(module, source_only := false) -> void:
	resolver = Resolver.new(file)
	resolver.source_only = source_only
	resolver.scan(module)
	for part in module.parts:
		if part is Model.Bindable:
			if _reserved_metadata(part.name,part.name_span): return
			members[part.name] = part.name_span
			members[part.signal_name] = part.name_span
		if not part is Model.Code: continue
		var lexer := Lexer.new(file)
		var cursor: int = part.span.start.index
		while cursor<part.span.end.index:
			var token = lexer.next_token(cursor)
			if token==null: return
			cursor = token.span.end.index
			if token.kind not in ["whitespace","newline","comment","continuation"]: tokens.append(token)
	var base := {}
	for index in range(tokens.size()-1):
		var token = tokens[index]
		var prefix: String = file.text.substr(file.line_start(token.span.start.line),token.span.start.index-file.line_start(token.span.start.line))
		if token.span.start.column!=1 and prefix.strip_edges()!="static" and not prefix.begins_with("@"): continue
		if token.text in ["var","const","func","signal","class","class_name","enum"]:
			var name: String = tokens[index+1].text
			var name_span: Model.Span = tokens[index+1].span
			if _reserved_metadata(name,name_span): return
			members[name] = name_span
		if token.text=="extends":
			var target = tokens[index+1]
			if target.kind=="string":
				var path: String = target.text.substr(1,target.text.length()-2)
				if not path.is_absolute_path(): path = file.generated_path().get_base_dir().path_join(path).simplify_path()
				base = resolver._script("_base",path,target.span,false)
			else: base = resolver.resolve(target.text,target.span,false)
	var inherited: Dictionary = base.get("members",{}).duplicate()
	for name in base.get("signals",{}): inherited[name] = true
	if not base.is_empty():
		for name in ClassDB.class_get_integer_constant_list(base.native): inherited[name] = true
		for item in ClassDB.class_get_property_list(base.native): inherited[item.name] = true
		for item in ClassDB.class_get_method_list(base.native): inherited[item.name] = true
		for item in ClassDB.class_get_signal_list(base.native): inherited[item.name] = true
		var script = base.script
		while script!=null:
			for item in script.get_script_property_list(): inherited[item.name] = true
			for item in script.get_script_method_list(): inherited[item.name] = true
			for item in script.get_script_signal_list(): inherited[item.name] = true
			for name in script.get_script_constant_map(): inherited[name] = true
			script = script.get_base_script()
	module.inherited_composition = base.get("composition",false)
	module.composition = module.composition or module.inherited_composition
	if module.composition:
		if members.has("render_complete"):
			_error("render_complete is the generated post-commit signal; remove the conflicting declaration",_member_span("render_complete"))
			return
		var signals: Dictionary = base.get("signals",{}).duplicate()
		if not base.is_empty():
			for event in ClassDB.class_get_signal_list(base.native): signals[event.name] = event
			var script = base.script
			while script!=null:
				for event in script.get_script_signal_list(): signals[event.name] = event
				script = script.get_base_script()
		if inherited.has("render_complete") and (not signals.has("render_complete") or not signals.render_complete.get("args",[]).is_empty()):
			_error("Inherited render_complete conflicts with the zero-argument post-commit signal",tokens[0].span)
			return
		module.completion_signal = not signals.has("render_complete")
	for alias in module.import_aliases.values(): members[alias] = tokens[0].span
	for imported in module.project_imports.values(): members[imported.alias] = imported.span
	for binding in module.presets:
		members[binding.symbol] = binding.span
		if binding.scope==0: members[binding.name] = binding.span
	for event in base.get("id_signals",{}):
		if members.has(event):
			_error("Class declaration conflicts with inherited GGX ID signal: "+event,_member_span(event))
			return
	members.merge(inherited,true)
	members.render_complete = true
	for part in module.parts: _walk(part,module,false)
	module.component_ids = declarations
func _member_span(name: String) -> Model.Span:
	return members[name]

func _reserved_metadata(name: String, span: Model.Span) -> bool:
	if not name.begins_with("_GOGO_COMPONENT_IDS"): return false
	_error("Reserved compiler component declaration metadata prefix _GOGO_COMPONENT_IDS",span)
	return true
func _error(message: String, span) -> void:
	file.fail(message,span.start.index,span.end.index)
static func valid_name(name: String) -> bool:
	for kind in range(TYPE_MAX):
		if name==preload("validator.gd")._native_type({"type":kind}): return false
	var lexer := Lexer.new(preload("source.gd").new(name))
	if name.is_empty() or not lexer.identifier_start(name[0]): return false
	for character in name:
		if not lexer.identifier_part(character): return false
	return not ClassDB.class_exists(name) and not name.begins_with("_GOGO_") and not name in Lexer.KEYWORDS and not name in ["namespace","trait","yield","PI","TAU","INF","NAN","PackedVector4Array"]
func _walk(node, module, defaults: bool) -> void:
	if node is Model.GdExpression:
		for part in node.parts: _walk(part,module,defaults)
	elif node is Model.Layout:
		for binding in node.bindings:
			for group in binding.groups: _walk(group,module,true)
	elif node is Model.Component:
		for attribute in node.attributes:
			if attribute.name=="id":
				var value = attribute.value
				if defaults or attribute.kind=="boolean-shorthand" or not value is Model.Literal or not value.value is String or not valid_name(value.value):
					_error('GGX id requires an explicit quoted identifier in an instance expression. For a real native id property use a spread: {...{"id": value}}',attribute.span)
					return
				var scope := ""
				for index in range(tokens.size()):
					var token = tokens[index]
					if token.span.start.index>=node.span.start.index: break
					if token.span.start.column==1:
						if token.text=="static" or token.text=="class": scope = token.text
						elif token.text in ["func","var","const"]: scope = token.text
				if scope in ["static","class","const"]:
					_error("GGX id requires a declaring class instance; static/inner-class contexts are unsupported",attribute.span)
					return
				var name: String = value.value
				if members.has(name) or module.project_imports.values().any(func(imported): return imported.alias==name):
					_error("GGX id conflicts with an existing or inherited class member/declaration: "+name,attribute.span)
					return
				var event := name+"_changed"
				if members.has(event) or module.project_imports.values().any(func(imported): return imported.alias==event):
					_error("GGX id change signal conflicts with an existing or inherited class member/declaration: "+event,attribute.span)
					return
				members[name] = true
				members[event] = true
				module.identifiers.append(name)
				module.identifiers.append(event)
				var resolved: Dictionary = node.preset.resolved if node.preset!=null else resolver.resolve(node.name,node.name_span)
				if resolved.is_empty(): return
				var type: String = resolved.get("project_alias",resolved.get("runtime_alias",resolved.get("native_alias",node.name)))
				if node.preset!=null:
					var path: String = resolved.get("gogo_path",resolved.script.resource_path if resolved.script!=null else "")
					type = resolver._import(node.name,resolved,path,node.name_span).get("project_alias",resolved.native)
				declarations.append({"name":name,"type":type,"span":attribute.span,"node":node})
				attribute.kind = "component-id"
			if attribute.value is Model.GdExpression: _walk(attribute.value,module,defaults)
		for child in node.children: _walk(child,module,defaults)
		for child in node.text_body: _walk(child,module,defaults)

static func source_index(text: String, path: String, project = null) -> Dictionary:
	if project==null: project = preload("project_sources.gd").new()
	project.discover()
	var source = preload("source.gd").new(text,path,"",project)
	var parser = preload("parser.gd").new(source)
	parser.parse()
	var module = parser.module
	if module!=null: preload("bindable.gd").new(source).apply(module)
	return index_module(source,module)

static func index_module(source, module) -> Dictionary:
	# The editor may already have parsed/bindable-checked this exact revision.
	var path: String = source.name
	if module==null: return {"ids":[],"signal":false,"diagnostics":source.diagnostics}
	var layouts = preload("layouts.gd").new(source)
	layouts.source_only = true
	layouts.apply(module)
	preload("composition.gd").new(source).apply(module)
	var analysis = new(source)
	analysis.apply(module,true)
	var aliases: Dictionary = analysis.resolver.aliases.duplicate()
	for name in module.import_aliases: aliases[module.import_aliases[name]] = aliases.get(name,name)
	for imported in module.project_imports: aliases[module.project_imports[imported].alias] = imported
	var ids: Array = []
	for declaration in module.component_ids:
		ids.append({"name":declaration.name,"type":aliases.get(declaration.type,declaration.type),"row":declaration.span.start.line-1,"column":declaration.span.start.column-1,"source":path})
	return {"ids":ids,"signal":module.composition,"diagnostics":source.diagnostics}
