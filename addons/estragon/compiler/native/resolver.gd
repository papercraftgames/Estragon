@tool
extends RefCounted
## Static Node type metadata. Never instantiate authored classes or use editor/tree.
const Model = preload("../model.gd")
const Lexer = preload("../lexer.gd")
const Source = preload("../source.gd")
const Parser = preload("../parser.gd")
const Bindable = preload("../bindable.gd")
const ProjectSources = preload("../project_sources.gd")
var visiting: Dictionary = {}
var file
var aliases: Dictionary = {}
var preload_sites: Dictionary = {}
var native_aliases: Dictionary = {}
var _globals: Variant = null
var globals: Dictionary:
	get:
		if _globals==null:
			_globals = {}
			if project==null or not project.exact_snapshot:
				for item in ProjectSettings.get_global_class_list():
					if FileAccess.file_exists(str(item.path)): _globals[str(item["class"])] = str(item.path)
		return _globals
var symbols: Dictionary = {}
var project
var _module
var source_only := false
var include_members := true

func _init(source) -> void:
	file = source
	project = source.project
	source_only = project != null and project.source_only

func global_path(name: String) -> String:
	if project!=null and project.source_only: return project.snapshot_globals.get(name,"")
	if not source_only: return globals.get(name,"")
	if project!=null and project.exact_snapshot: return ""
	if not include_members and ClassDB.class_exists(name): return ""
	# Native filesystem refresh can retain a deleted entry. Check the
	# requested identity without probing every registered Script on disk.
	for item in ProjectSettings.get_global_class_list():
		if item["class"]==name and _source_exists(str(item.path)): return item.path
	return ""

func _code_tokens(module: Model.Module) -> Array:
	var groups: Array = []
	for part in module.parts:
		if not part is Model.Code: continue
		var lexer := Lexer.new(file)
		var tokens: Array = []
		var cursor: int = part.span.start.index
		while cursor < part.span.end.index:
			var token = lexer.next_token(cursor)
			if token == null: return groups
			cursor = token.span.end.index
			if token.kind not in ["whitespace", "comment", "newline", "continuation"]: tokens.append(token)
		groups.append(tokens)
	return groups

func scan(module: Model.Module) -> void:
	_scan_imports(module,_code_tokens(module))

func _scan_imports(module: Model.Module, groups: Array) -> void:
	_module = module
	# Only top-level lexical declarations in authored Code ranges are imports.
	# No evaluation or regex parsing of mixed source.
	for tokens in groups:
		for index in range(tokens.size()-1):
			if tokens[index].text in ["var","const","func","signal","class","class_name","for"] and tokens[index+1].kind == "identifier": symbols[tokens[index+1].text] = true
			if index>0 and tokens[index].text == ":" and tokens[index-1].kind == "identifier": symbols[tokens[index-1].text] = true
		for index in range(tokens.size() - 5):
			var token = tokens[index]
			if token.text != "const" or file.text.substr(file.line_start(token.span.start.line), token.span.start.index - file.line_start(token.span.start.line)) != "": continue
			var name: String = tokens[index + 1].text
			var next: int = index + 2
			# Optional explicit Script/GDScript annotation.
			if tokens[next].text == ":": next += 2
			if next + 4 >= tokens.size() or tokens[next].text != "=" or tokens[next + 1].text != "preload" or tokens[next + 2].text != "(" or tokens[next + 3].kind != "string" or tokens[next + 4].text != ")": continue
			if aliases.has(name):
				file.fail("Ambiguous duplicate preload alias " + name, tokens[index + 1].span.start.index)
				return
			var raw: String = tokens[next + 3].text
			var path: String
			if project!=null and project.source_only:
				# Exact live metadata uses simple literal paths. Do not enter
				# GDScript's reload/compiler cache from an editor worker thread.
				if "\\" in raw:
					file.fail("Escaped preload paths are outside live source metadata",tokens[next+3].span.start.index,tokens[next+3].span.end.index)
					file.diagnostics[0].code = "dependency_outside_snapshot"
					return
				var delimiter := 3 if raw.begins_with(raw[0].repeat(3)) else 1
				path = raw.substr(delimiter,raw.length()-2*delimiter)
			else:
				# Build decodes only a lexer-proven string literal.
				var literal := GDScript.new()
				literal.source_code = "@tool\nextends RefCounted\nstatic func value() -> String:\n\treturn " + raw + "\n"
				if literal.reload() != OK:
					file.fail("Invalid preload path literal", tokens[next + 3].span.start.index)
					return
				path = literal.call("value")
			if path.begins_with("uid://"):
				if project!=null and project.exact_snapshot:
					file.fail("Preload UID is outside the authored snapshot path inventory",tokens[next+3].span.start.index)
					if project.source_only: file.diagnostics[0].code = "dependency_outside_snapshot"
					return
				var uid := ResourceUID.text_to_id(path)
				if not ResourceUID.has_id(uid):
					file.fail("Unknown preload UID: "+path,tokens[next+3].span.start.index)
					return
				path = ResourceUID.get_id_path(uid)
				# Baseline Godot resolves ResourceUIDs but cannot preload Scripts by
				# UID. Emit the resolved path at this exact lexical literal on both
				# engines; authored source and native Resource identity stay intact.
				module.resource_imports.append({"span":tokens[next+3].span,"path":path})
			elif not path.is_absolute_path():
				var output: String = file.generated_path()
				path = output.get_base_dir().path_join(path).simplify_path()
			if not path.is_absolute_path(): path = "res://" + path
			aliases[name] = path.simplify_path()
			preload_sites[tokens[next+1].span.start.index] = aliases[name]
			if ClassDB.class_exists(name) and not module.import_aliases.has(name):
				var private_name := "_GogoImport_"+str(module.import_aliases.size())
				while module.identifiers.has(private_name): private_name += "_"
				module.identifiers.append(private_name)
				module.import_aliases[name] = private_name
		for index in range(tokens.size()-3):
			if tokens[index].text!="const" or tokens[index].span.start.column!=1 or tokens[index+2].text!="=": continue
			var target: String = tokens[index+3].text
			if index+4<tokens.size() and tokens[index+4].span.start.line==tokens[index+3].span.start.line: continue
			# Script aliases retain lexical meaning even when their name shadows a
			# native class. Never classify Other=Button as native behind an import.
			if aliases.has(target): aliases[tokens[index+1].text] = aliases[target]
			elif ClassDB.class_exists(target): native_aliases[tokens[index+1].text] = target

func scope():
	if project == null: project = ProjectSources.new()
	return project

func resolve(name: String, span: Model.Span, project_tags: bool = true) -> Dictionary:
	if native_aliases.has(name):
		var native: String = native_aliases[name]
		if not ClassDB.is_parent_class(native,"Node") or not ClassDB.can_instantiate(native): return _fail("Non-constructible native alias "+name,span)
		return {"native":native,"script":null,"native_alias":native}
	if aliases.has(name):
		var explicit := _script(name,aliases[name],span,project_tags)
		if explicit.is_empty(): return explicit
		if _module.import_aliases.has(name): explicit.runtime_alias = _module.import_aliases[name]
		return _import(name,explicit,explicit.get("gogo_path",""),span) if project_tags else explicit
	if project_tags:
		var candidates: Array = scope().named(name)
		if not project.errors.is_empty(): return _fail("Cannot index project Gogo sources: "+str(project.errors),span)
		if not candidates.is_empty():
			var registered := global_path(name)
			var same_global: bool = candidates.size()==1 and registered==project.resource(ProjectSources.output_for(candidates[0]))
			if candidates.size()!=1 or symbols.has(name) or ClassDB.class_exists(name) or not registered.is_empty() and not same_global:
				return _fail("Ambiguous project Gogo component "+name+": "+", ".join(candidates)+"; select a source with an explicit uniquely named preload alias",span)
			var source: String = candidates[0]
			var path: String = project.resource(ProjectSources.output_for(source))
			if project.authored(file.name) == source: return _fail("Self-reference in Gogo component "+source,span)
			var result := _gogo(name,path,project.resource(source),span)
			if not result.is_empty(): result.project_source = project.resource(source)
			return _import(name,result,path,span)
	var registered := global_path(name)
	if not registered.is_empty():
		var global := _script(name,registered,span,project_tags)
		return _import(name,global,global.get("gogo_path",""),span) if project_tags else global
	if not ClassDB.class_exists(name): return _fail("Unknown Node GGX component %s; use a native class or explicit preload alias" % JSON.stringify(name), span)
	if project_tags and (not ClassDB.is_parent_class(name, "Node") or not ClassDB.can_instantiate(name)):
		return _fail("Unknown or non-constructible Node GGX type " + name, span)
	return {"native": name, "script": null}

func _import(name: String, result: Dictionary, path: String, span: Model.Span) -> Dictionary:
	if result.is_empty() or path.is_empty(): return result
	var alias: String
	if _module.project_imports.has(path): alias = _module.project_imports[path].alias
	else:
		alias = "_GogoProject_"+str(_module.project_imports.size())
		while _module.identifiers.has(alias): alias += "_"
		_module.identifiers.append(alias)
		_module.project_imports[path] = {"alias":alias,"span":span}
	result.project_alias = alias
	for property in result.get("properties",{}).values():
		if str(property.get("class_name",""))==name or str(property.get("class_name","")).begins_with(name+"."): property["class_name"] = alias+str(property["class_name"]).trim_prefix(name)
	return result

func source_path(path: String) -> String:
	if path.get_extension()!="gd" or path.get_base_dir().get_file()!="generated": return path
	var authored := path.get_base_dir().get_base_dir().path_join(path.get_file().get_basename()+".gogo")
	if _source_exists(authored): return authored
	return "" if _source_exists(path+".map.json") else path

func _source_exists(path: String) -> bool:
	return (source_only and scope().overrides.has(path)) or scope().observe(path)

func _script(name: String, path: String, span: Model.Span, check_constructor: bool = true) -> Dictionary:
	if project!=null and project.trusted_scripts.has(path):
		return _script_metadata(name,project.trusted_scripts[path],span,check_constructor)
	var authored := source_path(path)
	if authored.is_empty(): return _fail("Missing authored Gogo source for "+path,span)
	if authored!=path: return _gogo(name,path,authored,span,check_constructor)
	# Completion uses the same lexical metadata walk for ordinary Script bases;
	# it must not load authored scripts (including their static initializers).
	if source_only or project!=null and project.source_only:
		if path.ends_with(".gd") and _source_exists(path):
			var lexical := _gogo(name,path,path,span,check_constructor)
			if project.source_only: lexical.erase("gogo_path")
			return lexical
		_fail("GGX script is outside the available authored sources: "+path,span)
		if project!=null and project.source_only: file.diagnostics[0].code = "dependency_outside_snapshot"
		return {}
	if not ResourceLoader.exists(path, "GDScript"): return _fail("GGX script import not found: " + path, span)
	var script = load(path)
	if project!=null and script is GDScript: project.native_reads[path] = script
	# CACHE_MODE_IGNORE still changes GDScript's internal cache on tested Godot.
	# Never mutate an application's live Script during metadata analysis.
	if script is GDScript and script.source_code.replace("\r\n","\n") != FileAccess.get_file_as_string(path).replace("\r\n","\n"):
		return _fail("Imported Script has unsynchronized disk/cache source; reload it in Godot before compiling GGX: " + path, span)
	return _script_metadata(name,script,span,check_constructor)

func _script_metadata(name: String, script, span: Model.Span, check_constructor: bool) -> Dictionary:
	if not script is GDScript or check_constructor and (not ClassDB.is_parent_class(script.get_instance_base_type(), "Node") or not ClassDB.can_instantiate(script.get_instance_base_type())):
		return _fail("GGX hierarchy script must be a constructible Node: " + name, span)
	if not Engine.is_editor_hint() and not script.can_instantiate(): return _fail("GGX hierarchy script must be a constructible Node: "+name,span)
	if script.has_method("is_abstract") and script.call("is_abstract"): return _fail("Abstract GGX component: "+name,span)
	var required := false
	for method in script.get_script_method_list():
		if method.name == "_init":
			required = method.args.size() > method.default_args.size()
			break
	if check_constructor and required: return _fail("GGX construction requires a zero-argument initializer: " + name, span)
	return {"native": script.get_instance_base_type(), "script": script,"required_initializer":required}

func _gogo(name: String, path: String, authored: String, span: Model.Span, check_constructor: bool = true) -> Dictionary:
	if visiting.has(path): return _fail("Cyclic Gogo component inheritance: "+path,span)
	visiting[path] = true
	# Explicit imports can reach this path before project-tag lookup initializes
	# the optional scope. Initialize it before testing its source index.
	scope()
	var profile = scope().profiler
	var started := Time.get_ticks_usec() if profile!=null else 0
	var text: String = scope().read_path(authored,ProjectSources.Read.COMPONENT)
	var source := Source.new(text,authored,path,project)
	var module: Model.Module
	if authored.ends_with(".gd"):
		# Ordinary GDScript can use Gogo keywords (such as layout) as
		# identifiers. Index its native tokens without parsing GGX.
		module = Model.Module.new()
		var code := Model.Code.new()
		code.span = source.span(0,text.length())
		module.parts.append(code)
	else:
		module = Parser.new(source).parse()
		if module!=null: Bindable.new(source).apply(module)
	if profile!=null: profile.elapsed("resolver.authored_parse",started)
	if module == null or not source.diagnostics.is_empty():
		visiting.erase(path)
		return _fail("Invalid authored Gogo component metadata: "+authored,span)
	var imported = get_script().new(source)
	imported.visiting = visiting
	imported.source_only = source_only
	imported.include_members = include_members
	var groups: Array = imported._code_tokens(module)
	imported._scan_imports(module,groups)
	if not source.diagnostics.is_empty():
		visiting.erase(path)
		return _fail("Invalid authored Gogo component metadata: "+authored,span)
	var tokens: Array = []
	for group in groups: tokens.append_array(group)
	var base := {}
	var declared_name := ""
	if include_members:
		for index in range(tokens.size()-1):
			if tokens[index].text=="class_name" and tokens[index].span.start.column==1: declared_name = tokens[index+1].text
	for index in range(tokens.size()-1):
		if tokens[index].text!="extends" or tokens[index].span.start.column!=1: continue
		var target = tokens[index+1]
		if target.kind=="string":
			var literal: String = target.text.substr(1,target.text.length()-2)
			if not literal.is_absolute_path(): literal = path.get_base_dir().path_join(literal).simplify_path()
			base = imported._script(name,literal,span,false)
		else: base = imported.resolve(target.text,span,false)
		break
	visiting.erase(path)
	if base.is_empty(): return _fail("Gogo component requires an explicit constructible Node base: "+authored,span)
	if check_constructor and (not ClassDB.is_parent_class(base.native,"Node") or not ClassDB.can_instantiate(base.native)): return _fail("GGX hierarchy script must be a constructible Node: "+name,span)
	var required: bool = base.get("required_initializer",false)
	var properties: Dictionary = base.get("properties",{}).duplicate()
	var signals: Dictionary = base.get("signals",{}).duplicate()
	var members: Dictionary = base.get("members",{}).duplicate()
	var composition: bool = base.get("composition",false)
	var declarations: Array = []
	for index in range(tokens.size()-1):
		var token = tokens[index]
		if token.text == "@" and token.span.start.column == 1 and tokens[index+1].text == "abstract": return _fail("Abstract Gogo component: "+authored,span)
		if token.text=="func" and token.span.start.column==1 and tokens[index+1].text=="_init":
			required = false
			var depth := 1
			var parameter := false
			var optional := false
			for item in tokens.slice(index+3):
				if item.text in ["(","[","{"]: depth += 1
				elif item.text in [")","]","}"]:
					depth -= 1
					if depth==0:
						if parameter and not optional: required = true
						break
				elif depth==1:
					if item.text=="=": optional = true
					elif item.text==",":
						if parameter and not optional: required = true
						parameter = false
						optional = false
					else: parameter = true
		if token.span.start.column==1 and token.text=="func" and tokens[index+1].text=="build_view": composition = true
		# Completion gets display members from its own declaration index.
		if not include_members: continue
		if token.text=="signal" and token.span.start.column==1:
			signals[tokens[index+1].text] = {"name":tokens[index+1].text}
			if scope().source_only:
				var signature := parameter_bounds(tokens,index+2)
				if not signature.is_empty(): signals[tokens[index+1].text].arity = signature.maximum
				elif index+2>=tokens.size() or tokens[index+2].span.start.line>tokens[index+1].span.start.line:
					signals[tokens[index+1].text].arity = 0
		var is_static: bool = index>0 and tokens[index-1].text=="static" and tokens[index-1].span.start.column==1 and tokens[index-1].span.start.line==token.span.start.line
		if (token.span.start.column==1 or is_static) and token.text in ["var","const","func","signal","class","enum"]:
			members[tokens[index+1].text] = true
		var start: int = source.line_start(token.span.start.line)
		if token.text!="var" or is_static or source.text.substr(start,1) in [" ","\t"]: continue
		if index+3>=tokens.size() or tokens[index+2].text!=":":
			if scope().source_only: declarations.append({"name":tokens[index+1].text,"type_name":"Variant","signal_name":"","untyped":true})
			continue
		var end: int = index+3
		while end+1<tokens.size() and tokens[end+1].span.start.line==token.span.start.line and tokens[end+1].text not in ["=",":"]: end += 1
		declarations.append({"name":tokens[index+1].text,"type_name":source.text.substr(tokens[index+3].span.start.index,tokens[end].span.end.index-tokens[index+3].span.start.index),"signal_name":""})
	if check_constructor and required: return _fail("GGX construction requires a zero-argument initializer: "+name,span)
	var id_signals: Dictionary = base.get("id_signals",{}).duplicate()
	for part in module.parts: _id_members(part,members,id_signals)
	if not include_members: return {"composition":composition,"native":base.native,"script":base.script,"required_initializer":required,"gogo_path":path,"id_signals":id_signals}
	for part in module.parts:
		if part is Model.Bindable: declarations.append(part)
	for part in declarations:
		var type: String = part.type_name
		var kind: int = {"bool":TYPE_BOOL,"int":TYPE_INT,"float":TYPE_FLOAT,"String":TYPE_STRING,"StringName":TYPE_STRING_NAME,"Vector2":TYPE_VECTOR2,"Vector2i":TYPE_VECTOR2I,"Rect2":TYPE_RECT2,"Rect2i":TYPE_RECT2I,"Vector3":TYPE_VECTOR3,"Vector3i":TYPE_VECTOR3I,"Transform2D":TYPE_TRANSFORM2D,"Vector4":TYPE_VECTOR4,"Vector4i":TYPE_VECTOR4I,"Plane":TYPE_PLANE,"Quaternion":TYPE_QUATERNION,"AABB":TYPE_AABB,"Basis":TYPE_BASIS,"Transform3D":TYPE_TRANSFORM3D,"Projection":TYPE_PROJECTION,"Color":TYPE_COLOR,"NodePath":TYPE_NODE_PATH,"RID":TYPE_RID,"Callable":TYPE_CALLABLE,"Signal":TYPE_SIGNAL,"Dictionary":TYPE_DICTIONARY,"Array":TYPE_ARRAY,"PackedByteArray":TYPE_PACKED_BYTE_ARRAY,"PackedInt32Array":TYPE_PACKED_INT32_ARRAY,"PackedInt64Array":TYPE_PACKED_INT64_ARRAY,"PackedFloat32Array":TYPE_PACKED_FLOAT32_ARRAY,"PackedFloat64Array":TYPE_PACKED_FLOAT64_ARRAY,"PackedStringArray":TYPE_PACKED_STRING_ARRAY,"PackedVector2Array":TYPE_PACKED_VECTOR2_ARRAY,"PackedVector3Array":TYPE_PACKED_VECTOR3_ARRAY,"PackedColorArray":TYPE_PACKED_COLOR_ARRAY}.get(type,TYPE_OBJECT)
		if type=="Variant": kind = TYPE_NIL
		if type.begins_with("Array["): kind = TYPE_ARRAY
		var qualified := ""
		if kind==TYPE_OBJECT:
			if type==declared_name: qualified = name
			elif imported.aliases.has(type.get_slice(".",0)):
				var root_name := type.get_slice(".",0)
				qualified = name+"."+module.import_aliases.get(root_name,root_name)+type.trim_prefix(root_name)
			elif ClassDB.class_exists(type.get_slice(".",0)) or not imported.global_path(type.get_slice(".",0)).is_empty(): qualified = type
			else: qualified = name+"."+type
		properties[part.name] = {"name":part.name,"type":kind,"class_name":qualified,"usage":PROPERTY_USAGE_DEFAULT | (PROPERTY_USAGE_NIL_IS_VARIANT if type=="Variant" else 0),"source_writable":true,"source_bindable":not part.signal_name.is_empty()}
		if part is Dictionary and part.get("untyped",false): properties[part.name].source_untyped = true
		if not part.signal_name.is_empty(): signals[part.signal_name] = {"name":part.signal_name,"args":[{"type":kind},{"type":kind}]}
	signals.merge(id_signals,false)
	if composition: signals["render_complete"] = {"name":"render_complete","args":[]}
	return {"members":members,"composition":composition,"native":base.native,"script":base.script,"properties":properties,"signals":signals,"required_initializer":required,"gogo_path":path,"id_signals":id_signals}

func _fail(message: String, span: Model.Span) -> Dictionary:
	file.fail(message, span.start.index, span.end.index)
	return {}

## A declaration's positional bounds. Parenthesized defaults and typed
## collections can contain commas, so only the parameter-list depth counts.
static func parameter_bounds(tokens: Array, opening: int) -> Dictionary:
	if opening>=tokens.size() or tokens[opening].text!="(": return {}
	var depth := 1
	var maximum := 0
	var minimum := 0
	var present := false
	var defaulted := false
	for index in range(opening+1,tokens.size()):
		var text: String = tokens[index].text
		if depth==1 and not present and text not in [")",","]:
			if tokens[index].kind!="identifier": return {}
			present = true
		if text in ["(","[","{"]: depth += 1
		elif text in [")","]","}"]: depth -= 1
		if depth==1 and text=="=": defaulted = true
		if depth==0 or depth==1 and text==",":
			if present:
				maximum += 1
				if not defaulted: minimum += 1
			present = false
			defaulted = false
		if depth==0: return {"maximum":maximum,"minimum":minimum}
	return {}

# Godot 4.0 reports TYPE_NIL even for typed GDScript signal arguments.
# Recover only this lexical declaration contract; native reload remains the
# semantic authority. Never instantiate a control to inspect its signals.
func signal_contract(script: Script, event: Dictionary) -> Dictionary:
	var args: Array = event.get("args",[])
	if args.is_empty() or not args.any(func(arg): return arg.type==TYPE_NIL) or not script is GDScript: return event
	var tokens := _signal_tokens(script)
	for index in range(tokens.size()-3):
		if tokens[index].text!="signal" or tokens[index].span.start.column!=1 or tokens[index+1].text!=event.name: continue
		if tokens[index+2].text!="(": return event
		var argument_cursor := index+3
		var result := event.duplicate(true)
		for arg in range(args.size()):
			if argument_cursor+3>=tokens.size() or tokens[argument_cursor].kind!="identifier" or tokens[argument_cursor+1].text!=":": return event
			result.args[arg].type = {"bool":TYPE_BOOL,"int":TYPE_INT,"float":TYPE_FLOAT,"String":TYPE_STRING}.get(tokens[argument_cursor+2].text,TYPE_NIL)
			argument_cursor += 3
			if arg<args.size()-1:
				if tokens[argument_cursor].text!=",": return event
				argument_cursor += 1
		if tokens[argument_cursor].text==")": return result
	# Older native metadata can list inherited signals on the leaf Script.
	# Recover the declaration from its real base rather than treating NIL as
	# proof that a valid inherited Bool endpoint is unobservable.
	var base = script.get_base_script()
	return signal_contract(base,event) if base!=null else event

# On 4.0 native signal metadata can omit argument types. A component can
# ask for several signals from the same large base Script, so tokenize the
# exact native source once per compilation snapshot.
func _signal_tokens(script: GDScript) -> Array:
	var code := script.source_code
	var cache: Dictionary = scope().native_signal_tokens
	if cache.has(code): return cache[code]
	if cache.size()>=64: cache.clear()
	var source := Source.new(code,script.resource_path)
	var lexer := Lexer.new(source)
	var tokens: Array = []
	var cursor := 0
	while cursor<source.text.length():
		var token = lexer.next_token(cursor)
		if token==null: return []
		cursor = token.span.end.index
		if token.kind not in ["whitespace","newline","comment","continuation"]: tokens.append(token)
	cache[code] = tokens
	return tokens

# Declaration names only, for inherited conflict checks; no evaluation or Nodes.
func _id_members(node, members: Dictionary, signals: Dictionary) -> void:
	if node is Model.Component:
		for attribute in node.attributes:
			if attribute.name=="id" and attribute.value is Model.Literal and attribute.value.value is String:
				var name: String = attribute.value.value
				if name.is_valid_identifier():
					var event := name+"_changed"
					members[name] = true
					members[event] = true
					signals[event] = {"name":event,"args":[{"type":TYPE_OBJECT},{"type":TYPE_OBJECT}]}
			if attribute.value is Model.GdExpression: _id_members(attribute.value,members,signals)
		for child in node.children: _id_members(child,members,signals)
		for child in node.text_body: _id_members(child,members,signals)
	elif node is Model.GdExpression:
		for part in node.parts: _id_members(part,members,signals)
