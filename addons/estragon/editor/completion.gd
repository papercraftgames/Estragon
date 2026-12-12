@tool
extends RefCounted
const Profile = preload("profile.tres")
## Lexical declarations + public ClassDB metadata. No authored Script loads/new().
const ComponentIDs = preload("../compiler/component_ids.gd")
const Parser = preload("../compiler/parser.gd")
const Model = preload("../compiler/model.gd")
const Layouts = preload("../compiler/layouts.gd")
const Validator = preload("../compiler/validator.gd")
const Source = preload("../compiler/source.gd")
const Context = preload("lexical_context.gd")
const Catalog = preload("components.gd")
const Imports = preload("imports.gd")
const Build = preload("build_service.gd")
const ProjectSources = preload("../compiler/project_sources.gd")
const Resolver = preload("../compiler/native/resolver.gd")
var _project_overrides: Dictionary = {}
var project_index:
	set(value):
		project_index = value
		_project_overrides = value.overrides.duplicate() if value!=null else {}
		_index_stale = true
		_project_items_ready = false
		_analysis.clear()
var _project_items_cache: Array = []
var _project_items_ready := false
var _index_stale := true
var sources: Dictionary = {}
var metadata: Dictionary = {}
var metadata_reads := 0
var _script_cache: Dictionary = {}
var _disk_texts: Dictionary = {}
var _member_cache: Dictionary = {}
var _node_cache: Dictionary = {}
var _source_context: Dictionary = {}
var _layout_cache: Dictionary = {}
var _lexical: RefCounted
var _analysis_text := ""
var _analysis_path := ""
var _analysis_sources: Dictionary = {}
var _analysis: Dictionary = {}
var _ids_indexed := false
var _classes: PackedStringArray = []
var _text := ""
var _path := ""
var _symbols: Dictionary = {}
var _aliases: Dictionary = {}
var _plain_aliases: Dictionary = {}
var _layout_names: Dictionary = {}
var _layout_spans: Array = []
var _has_layout := false
var _has_component_ids := false
var _owners: Dictionary = {}
var _scoped: Dictionary = {}
var _blocks: Dictionary = {}
var _base := "Node"
var _native_cache: Dictionary = {}
var _types = Validator.new(Source.new(""))
var _identifier = preload("../compiler/lexer.gd").new(Source.new(""))

func _init() -> void:
	_classes = ClassDB.get_class_list()
func invalidate() -> void:
	project_index = null
	_project_items_ready = false
	_text = ""
	_path = ""
	_native_cache.clear()
	_script_cache.clear()
	_disk_texts.clear()
	_member_cache.clear()
	_node_cache.clear()
	_source_context.clear()
	_layout_cache.clear()
	_analysis.clear()
	_analysis_sources.clear()
	metadata.clear()
func _tokens(text: String, attributes: Dictionary = {}) -> Array:
	var context: RefCounted = _lexical if _lexical!=null and text==_text else Context.new()
	context.update(text)
	var result: Array = []
	for index in range(context.lines.size()):
		for token in context.line(index).tokens:
			if token.kind=="property" and token.text=="id": attributes.id = true
			if token.kind in ["comment","tag","property"]: continue
			if token.kind == "string" and not result.is_empty() and result[-1].kind == "string" and result[-1].row == index and result[-1].end == token.start:
				result[-1].text += token.text
				result[-1].end = token.end
			else:
				var item: Dictionary = token.duplicate()
				item.row = index
				item.indent = context.lines[index].length()-context.lines[index].strip_edges(true,false).length()
				result.append(item)
	return result
func _resolve_path(raw: String, source: String) -> String:
	if raw.length() < 2: return ""
	var value := raw.substr(1,raw.length()-2).c_unescape()
	if value.begins_with("uid://"):
		if project_index!=null and project_index.exact_snapshot: return ""
		var uid := ResourceUID.text_to_id(value)
		return ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else ""
	if value.is_absolute_path(): return value.simplify_path()
	var output := Build.output_for(source) if source.ends_with(".gogo") else source
	return output.get_base_dir().path_join(value).simplify_path()
func _declared_type(tokens: Array, start: int) -> String:
	if start>=tokens.size() or not tokens[start].text.is_valid_identifier(): return ""
	var type: String = tokens[start].text
	for index in range(start+1,mini(start+17,tokens.size()-1),2):
		if tokens[index].text!="." or not tokens[index+1].text.is_valid_identifier(): break
		type += "."+tokens[index+1].text
	return type
func _declarations(text: String, source: String) -> Dictionary:
	if not Profile.is_enabled(): return _declarations_profiled(text,source)
	var start := Time.get_ticks_usec()
	var result: Dictionary = _declarations_profiled(text,source)
	Profile.elapsed("completion.declarations",start)
	return result
func _declarations_profiled(text: String, source: String) -> Dictionary:
	var attributes := {}
	var tokens := _tokens(text,attributes)
	var lines := text.split("\n")
	# Indentation block identities distinguish a local declaration from names
	# in an exited/sibling block. Compute once with the declaration index.
	var blocks := {}
	var stack: Array = []
	for token in tokens:
		if blocks.has(token.row): continue
		while not stack.is_empty() and stack[-1].indent>token.indent: stack.pop_back()
		if token.indent>0 and (stack.is_empty() or stack[-1].indent<token.indent): stack.append({"indent":token.indent,"id":token.row})
		if token.indent==0: stack.clear()
		blocks[token.row] = stack.map(func(block): return block.id)
	var symbols: Dictionary = {}
	var aliases: Dictionary = {}
	var base := ""
	var owner := ""
	var owners: Dictionary = {}
	var scoped: Dictionary = {}
	var class_constants: Dictionary = {}
	for index in range(tokens.size()):
		var word: String = tokens[index].text
		if tokens[index].indent == 0 and not owners.has(tokens[index].row): owners[tokens[index].row] = ""
		elif not owners.has(tokens[index].row): owners[tokens[index].row] = owner
		if word == "extends" and tokens[index].indent == 0 and index+1 < tokens.size():
			base = _resolve_path(tokens[index+1].text,source) if tokens[index+1].kind == "string" else tokens[index+1].text
		if word not in ["var","const","func","signal","class_name","class"] or index+1 >= tokens.size(): continue
		var name: String = tokens[index+1].text
		if not name.is_valid_identifier(): continue
		var scope: String = owner if tokens[index].indent > 0 else ""
		if word == "func" and tokens[index].indent == 0:
			owner = name
			owners[tokens[index].row] = owner
		var type := ""
		if index+3 < tokens.size() and tokens[index+2].text == ":": type = _declared_type(tokens,index+3)
		symbols[name] = {"type":type,"owner":scope,"row":tokens[index].row,"block":blocks.get(tokens[index].row,[]),"writable":true,"kind":CodeEdit.KIND_FUNCTION if word == "func" else (CodeEdit.KIND_SIGNAL if word == "signal" else (CodeEdit.KIND_CONSTANT if word == "const" else (CodeEdit.KIND_CLASS if word in ["class","class_name"] else (CodeEdit.KIND_VARIABLE if not scope.is_empty() else CodeEdit.KIND_MEMBER))))}
		if word == "func":
			symbols[name].hint = lines[tokens[index].row].strip_edges().trim_prefix("func ").trim_suffix(":")
			var depth := 0
			for cursor in range(index+2,mini(index+258,tokens.size()-2)):
				if tokens[cursor].text == "(": depth += 1
				elif tokens[cursor].text == ")":
					depth -= 1
					if depth == 0:
						if tokens[cursor+1].text == "->": symbols[name].type = _declared_type(tokens,cursor+2)
						break
		if word == "signal":
			var args: Array = []
			for cursor in range(index+2,mini(index+28,tokens.size()-1)):
				if tokens[cursor].text == ")": break
				if tokens[cursor].text == ":": args.append(tokens[cursor+1].text)
			symbols[name].args = args
		if word == "var":
			var getter := false
			var setter := false
			for cursor in range(index+2,tokens.size()-1):
				if tokens[cursor].row > tokens[index].row and tokens[cursor].indent <= tokens[index].indent: break
				if tokens[cursor].text == "get" and tokens[cursor+1].text == ":": getter = true
				if tokens[cursor].text == "set": setter = true
			symbols[name].writable = not getter or setter
		if word == "const" and tokens[index].indent==0:
			if index+3<tokens.size() and tokens[index+2].text=="=" and (index+4==tokens.size() or tokens[index+4].row!=tokens[index+3].row):
				class_constants[name] = tokens[index+3].text
			for cursor in range(index+2,mini(index+7,tokens.size()-2)):
				if tokens[cursor].text == "preload" and tokens[cursor+1].text == "(" and tokens[cursor+2].kind == "string":
					aliases[name] = "" if aliases.has(name) else _resolve_path(tokens[cursor+2].text,source)
					break
		if not scoped.has(scope): scoped[scope] = {}
		scoped[scope][name] = symbols[name]
	# Typed arguments/local declarations also contribute names, never inferred values.
	for index in range(1,tokens.size()-2):
		if tokens[index].text == ":" and tokens[index-1].text.is_valid_identifier() and tokens[index+1].text.is_valid_identifier() and tokens[index+1].kind != "keyword" and tokens[index].row == tokens[index+1].row:
			var name: String = tokens[index-1].text
			var scope: String = owners.get(tokens[index].row,"")
			if not scoped.has(scope): scoped[scope] = {}
			if not scoped[scope].has(name): scoped[scope][name] = {"type":_declared_type(tokens,index+1),"owner":scope,"row":tokens[index].row,"block":blocks.get(tokens[index].row,[]),"kind":CodeEdit.KIND_VARIABLE}
			if not symbols.has(name): symbols[name] = scoped[scope][name]
	for name in class_constants:
		var target: String = class_constants[name]
		if aliases.has(target): aliases[name] = aliases[target]
		elif ClassDB.class_exists(target): aliases[name] = target
	return {"symbols":symbols,"scoped":scoped,"blocks":blocks,"aliases":aliases,"base":base,"owners":owners,"has_component_ids":attributes.has("id"),"has_layout":tokens.any(func(token):return token.text=="layout" and token.kind=="keyword")}

func _add_ids(text: String, source: String, members: Dictionary, symbols: Dictionary) -> void:
	if not source.ends_with(".gogo"): return
	var named_start := Time.get_ticks_usec() if Profile.is_enabled() else 0
	var named := analyze(text,source)
	if Profile.is_enabled(): Profile.elapsed("completion.component_ids",named_start)
	for declaration in named.ids:
		var info := {"type":declaration.type,"owner":"","row":declaration.row,"column":declaration.column,"source":source,"block":[],"writable":false,"kind":CodeEdit.KIND_MEMBER,"component_id":true}
		symbols[declaration.name] = info
		members[declaration.name] = info
	if named["signal"]:
		var info := {"type":"Signal","owner":"","row":0,"block":[],"kind":CodeEdit.KIND_SIGNAL,"args":[],"hint":"render_complete() — own native composition committed; IDs are current"}
		symbols.render_complete = info
		members.render_complete = info

func _index_ids() -> void:
	if _ids_indexed: return
	_ids_indexed = true
	if not _scoped.has(""): _scoped[""] = {}
	_add_ids(_text,_path,_scoped[""],_symbols)

func _scope():
	if project_index==null: project_index = ProjectSources.new()
	return project_index

func _discover() -> void:
	var project = _scope()
	if project.discovered: return
	if Profile.is_enabled(): Profile.add("completion.project_discovery")
	project.discover()

func _sync_project() -> void:
	var project = _scope()
	project.overrides = _project_overrides.duplicate()
	project.overrides.merge(sources,true)
	if _path.ends_with(".gogo"): project.overrides[_path] = _text

func analyze(text: String, path: String) -> Dictionary:
	if not _analysis.is_empty() and text==_analysis_text and path==_analysis_path and sources==_analysis_sources: return _analysis
	if Profile.is_enabled(): Profile.add("completion.syntax_revision")
	_sync_project()
	var previous: Dictionary = project_index.overrides.duplicate()
	project_index.overrides[path] = text
	var source := Source.new(text,path,"",project_index)
	var parser := Parser.new(source)
	var module = parser.parse()
	if module!=null: preload("../compiler/bindable.gd").new(source).apply(module)
	_analysis = ComponentIDs.index_module(source,module) if module!=null and source.diagnostics.is_empty() else {"ids":[],"signal":false,"diagnostics":source.diagnostics}
	project_index.overrides = previous
	_analysis_text = text
	_analysis_path = path
	_analysis_sources = sources.duplicate()
	return _analysis
func _index(text: String, source: String) -> void:
	if not _index_stale and text == _text and source == _path and _source_context==sources: return
	_member_cache.clear()
	_node_cache.clear()
	_layout_cache.clear()
	_project_items_ready = false
	_ids_indexed = false
	if _index_stale or _source_context!=sources:
		_script_cache.clear()
		_disk_texts.clear()
		if project_index!=null: project_index.texts.clear()
	_source_context = sources.duplicate()
	_text = text
	_path = source
	_sync_project()
	_index_stale = false
	if Profile.is_enabled(): Profile.add("completion.index_miss")
	var declarations := _declarations(text,source)
	_symbols = declarations.symbols
	_owners = declarations.owners
	_scoped = declarations.scoped
	_blocks = declarations.blocks
	_aliases = declarations.aliases
	_plain_aliases = _aliases.duplicate()
	_base = declarations.base
	_has_component_ids = declarations.has_component_ids
	_has_layout = declarations.get("has_layout",false)
func _script(path: String) -> Dictionary:
	if not project_index.overrides.has(path) and not _disk_texts.has(path):
		_disk_texts[path] = project_index.read_path(path)
		if Profile.is_enabled(): Profile.add("completion.script_read")
	var text: String = project_index.overrides.get(path,_disk_texts.get(path,""))
	if not _script_cache.has(path) or _script_cache[path].text != text:
		_script_cache[path] = {"text":text,"declarations":_declarations(text,path)}
	return _script_cache[path].declarations
func _type_name(info: Dictionary) -> String:
	var class_name_value: String = str(info.get("class_name",""))
	if not class_name_value.is_empty(): return class_name_value
	if info.get("type",TYPE_NIL) == TYPE_NIL: return "Variant" if int(info.get("usage",0)) & PROPERTY_USAGE_NIL_IS_VARIANT else "void"
	var normalized := info.duplicate()
	normalized.type = info.get("type",TYPE_NIL)
	return _types._native_type(normalized)
func _method_hint(method: Dictionary) -> String:
	var args: Array = []
	for arg in method.get("args",[]): args.append(str(arg.name)+": "+_type_name(arg))
	return str(method.name)+"("+", ".join(args)+") -> "+_type_name(method.get("return",{}))
# Bounded cached tokens at the caret. Strings stay opaque; comments and GGX
# delimiters cannot masquerade as code. Never parse the whole file per request.
func _chain_tokens(lexical: RefCounted, row: int, column: int) -> Array:
	var result: Array = []
	var budget := 4096
	for line in range(row,maxi(-1,row-16),-1):
		var limit: int = column if line==row else lexical.lines[line].length()
		budget -= limit
		if budget<0: return []
		var tokens: Array = []
		for token in lexical.line(line).tokens:
			if token.start>=limit: break
			if token.kind=="comment": continue
			var item: Dictionary = token.duplicate()
			if item.end>limit: item.text = item.text.left(limit-item.start)
			if item.kind=="string" and not tokens.is_empty() and tokens[-1].kind=="string" and tokens[-1].end==item.start:
				tokens[-1].text += item.text
				tokens[-1].end = item.end
			else: tokens.append(item)
		result = tokens+result
		if result.size()>256: return []
	return result
func _scope_members(row: int, self_only: bool = false) -> Dictionary:
	_index_ids()
	var result := _members(_base,_plain_aliases).duplicate()
	result.merge(_lexical_members(row,self_only),true)
	return result
func _lexical_members(row: int, self_only: bool = false) -> Dictionary:
	var result: Dictionary = _scoped.get("",{}).duplicate()
	if not self_only:
		for name in _scoped.get(_owners.get(row,""),{}):
			var item: Dictionary = _scoped[_owners.get(row,"")][name]
			var visible: bool = item.get("row",0)<=row
			for block in item.get("block",[]):
				if not _blocks.get(row,[]).has(block): visible = false
			if visible: result[name] = item
	return result
func _value_members(value: Dictionary) -> Dictionary:
	if value.get("self",false): return _scope_members(value.row,true)
	var type: String = value.get("type","")
	if type in ["","Variant","void"] or value.get("kind",-1)==CodeEdit.KIND_FUNCTION: return {}
	return _members(type,value.get("aliases",_aliases))
# Parse only a postfix expression ending at 'end'. Calls skip balanced argument
# tokens, and use the callable's proven return declaration, never argument values.
func _chain(tokens: Array, end: int, row: int, depth: int = 0) -> Dictionary:
	if end<0 or depth>=24: return {}
	var token: Dictionary = tokens[end]
	if token.text==")":
		var closes := []
		var opening := -1
		for index in range(end,-1,-1):
			var word: String = tokens[index].text
			if tokens[index].kind=="string": continue
			if word in [")","]","}"]: closes.append(word)
			elif word in ["(","[","{"]:
				if closes.is_empty() or closes.pop_back()!={"(":")","[":"]","{":"}"}[word]: return {}
				if closes.is_empty(): opening = index; break
		if opening<0: return {}
		if opening>0 and (tokens[opening-1].text.is_valid_identifier() and tokens[opening-1].text not in Context.KEYWORDS or tokens[opening-1].text==")"):
			var callable := _chain(tokens,opening-1,row,depth+1)
			if callable.is_empty() or callable.value.get("kind",-1)!=CodeEdit.KIND_FUNCTION: return {}
			var value: Dictionary = callable.value.duplicate()
			value.kind = CodeEdit.KIND_VARIABLE
			return {"start":callable.start,"value":value}
		var grouped := _chain(tokens,end-1,row,depth+1)
		if grouped.is_empty() or grouped.start!=opening+1: return {}
		grouped.start = opening
		return grouped
	if not token.text.is_valid_identifier() or token.kind in ["string","tag","property"]: return {}
	if end>0 and tokens[end-1].text==".":
		var receiver := _chain(tokens,end-2,row,depth+1)
		if receiver.is_empty(): return {}
		var members := _value_members(receiver.value)
		if not members.has(token.text): return {}
		return {"start":receiver.start,"value":members[token.text]}
	if token.text=="self": return {"start":end,"value":{"self":true,"row":row}}
	var scope := _scope_members(row)
	if scope.has(token.text):
		# A preload alias is also a const declaration. Its empty value type must
		# not hide the Script receiver; local/typed shadows remain authoritative.
		if _aliases.has(token.text) and scope[token.text].kind == CodeEdit.KIND_CONSTANT and scope[token.text].get("owner","").is_empty() and scope[token.text].get("type","").is_empty():
			return {"start":end,"value":{"type":token.text}}
		return {"start":end,"value":scope[token.text]}
	if ClassDB.class_exists(token.text) or _aliases.has(token.text): return {"start":end,"value":{"type":token.text}}
	return {}
func _receiver_members(tokens: Array, end: int, row: int) -> Dictionary:
	var receiver := _chain(tokens,end,row)
	if receiver.is_empty(): return {}
	# Do not infer from a suffix of an unsupported binary/index/cast expression.
	if receiver.start>0 and tokens[receiver.start-1].text in [".","]","+","-","*","/","%","as","is"]: return {}
	return _value_members(receiver.value)
func _callable_attribute(lexical: RefCounted, context: Dictionary, row: int, column: int) -> bool:
	if context.frames.is_empty() or context.frames[-1].mode!="tag": return false
	var tokens := _chain_tokens(lexical,row,column)
	for index in range(tokens.size()-1,-1,-1):
		if tokens[index].kind!="expression" or tokens[index].text!="{": continue
		if index<2 or tokens[index-1].text!="=" or tokens[index-2].kind!="property": return false
		var member: Dictionary = _tag_members(context.frames[-1].tag).get(tokens[index-2].text,{})
		return member.get("kind",-1)==CodeEdit.KIND_SIGNAL or member.get("type","")=="Callable"
	return false
func call_hint(text: String, source: String, lexical: RefCounted, row: int, column: int) -> String:
	_lexical = lexical
	lexical.update(text)
	var state: Dictionary = lexical.context(row,column)
	if state.mode=="tag" and not state.name_pending and state.tokens.any(func(token): return token.kind=="property" and token.text=="id"):
		_index(text,source)
		_aliases = _layout_aliases(text,source,row,_plain_aliases)
		var member: Dictionary = _tag_members(state.tag).get("id",{})
		if member.get("kind",-1)==CodeEdit.KIND_MEMBER and member.get("writable",true):
			return 'id="name" declares a typed component variable. Native id property: {...{"id": value}}'
	if state.suppressed or state.mode!="gd": return ""
	var tokens := _chain_tokens(lexical,row,column)
	var depth := 0
	for index in range(tokens.size()-1,-1,-1):
		if tokens[index].kind=="string": continue
		if tokens[index].text==")": depth += 1
		if tokens[index].text!="(": continue
		if depth>0: depth -= 1; continue
		_index(text,source)
		_aliases = _layout_aliases(text,source,row,_plain_aliases)
		var callable := _chain(tokens,index-1,row)
		return str(callable.value.get("hint","")) if not callable.is_empty() and callable.value.get("kind",-1)==CodeEdit.KIND_FUNCTION else ""
	return ""
func _members(type: String, aliases: Dictionary, visited: Array = [], include_ids: bool = true) -> Dictionary:
	var key := [aliases.has(type),aliases.get(type,type),include_ids]
	if visited.is_empty() and _member_cache.has(key): return _member_cache[key]
	var result := _members_uncached(type,aliases,visited,include_ids)
	if visited.is_empty(): _member_cache[key] = result
	return result
func _members_uncached(type: String, aliases: Dictionary, visited: Array, include_ids: bool) -> Dictionary:
	var name: String = aliases.get(type,type)
	if name.is_empty() or name in visited or visited.size() >= 12: return {}
	if ClassDB.class_exists(name):
		if _native_cache.has(name): return _native_cache[name]
		if Profile.is_enabled(): Profile.add("completion.native_reflection")
		var result: Dictionary = {}
		for prop in ClassDB.class_get_property_list(name):
			if str(prop.name).is_valid_identifier() and not (int(prop.usage) & (PROPERTY_USAGE_CATEGORY|PROPERTY_USAGE_GROUP|PROPERTY_USAGE_SUBGROUP)):
				result[prop.name] = {"type":_type_name(prop),"kind":CodeEdit.KIND_MEMBER,"value_type":prop.type,"writable":not (int(prop.usage)&PROPERTY_USAGE_READ_ONLY)}
		for method in ClassDB.class_get_method_list(name): result[method.name] = {"type":_type_name(method.get("return",{})),"kind":CodeEdit.KIND_FUNCTION,"hint":_method_hint(method)}
		for sig in ClassDB.class_get_signal_list(name): result[sig.name] = {"type":"","kind":CodeEdit.KIND_SIGNAL,"args":sig.args.map(func(arg): return arg.type)}
		# Native return/property identities cannot be redirected by an authored
		# alias that happens to have the same spelling as the native class.
		for member in result.values(): member.aliases = {}
		_native_cache[name] = result
		return result
	var resolver := _source_resolver()
	if not name.is_absolute_path():
		var global_path := resolver.global_path(name)
		if not global_path.is_empty(): return _members(global_path,{},visited+[name],include_ids)
		if not aliases.has(type) and visited.is_empty() and name.is_valid_identifier():
			var path := _project_path(name)
			if not path.is_empty(): return _members(path,{},visited+[name],include_ids)
		return {}
	name = resolver.source_path(name)
	if name.is_empty() or name in visited or not resolver._source_exists(name): return {}
	var declarations := _script(name)
	var result := _members(declarations.base,declarations.aliases,visited+[name],include_ids).duplicate(true)
	# Existing cached metadata only; never reload/new authored scripts.
	if not project_index.exact_snapshot and not project_index.overrides.has(name):
		var cached = metadata.get(name)
		if cached == null and ResourceLoader.has_method("get_cached_ref"): cached = ResourceLoader.call("get_cached_ref",name)
		if cached is Script and cached.source_code == _script_cache[name].text:
			metadata_reads += 1
			for prop in cached.get_script_property_list():
				if str(prop.name).is_valid_identifier() and not (int(prop.usage) & (PROPERTY_USAGE_CATEGORY|PROPERTY_USAGE_GROUP|PROPERTY_USAGE_SUBGROUP)): result[prop.name] = {"type":_type_name(prop),"kind":CodeEdit.KIND_MEMBER,"writable":not (int(prop.usage)&PROPERTY_USAGE_READ_ONLY)}
			for method in cached.get_script_method_list(): result[method.name] = {"type":_type_name(method.get("return",{})),"kind":CodeEdit.KIND_FUNCTION,"hint":_method_hint(method)}
	var fields: Dictionary = declarations.scoped.get("",{}).duplicate()
	if include_ids: _add_ids(_script_cache[name].text,name,fields,{})
	for field in fields:
		result[field] = fields[field].duplicate()
		result[field].aliases = declarations.aliases
	return result

func _source_resolver() -> Resolver:
	var resolver := Resolver.new(Source.new("",_path,"",_scope()))
	resolver.source_only = true
	return resolver

func _tag_info(type: String, aliases: Dictionary) -> Dictionary:
	var key := [type,aliases.get(type)]
	if _node_cache.has(key): return _node_cache[key]
	var resolver = _source_resolver()
	resolver.include_members = false
	var span: Model.Span = resolver.file.span(0)
	var info: Dictionary
	if aliases.has(type):
		var target: String = aliases[type]
		if ClassDB.class_exists(target):
			info = {"native":target} if ClassDB.is_parent_class(target,"Node") and ClassDB.can_instantiate(target) else {}
		elif target.is_absolute_path():
			info = resolver._script(type,target,span)
	else:
		# Bare names can collide with project files, even when ClassDB knows
		# the name. Only the name lookup needs the authored path inventory.
		_discover()
		resolver.symbols = _symbols
		resolver.scan(Model.Module.new())
		info = resolver.resolve(type,span)
	_node_cache[key] = info
	return info

func _tag_members(type: String) -> Dictionary:
	var info := _tag_info(type,_aliases)
	if info.is_empty(): return {}
	var members := _members(info.get("gogo_path",info.native),{},[],false)
	if info.get("composition",false) and not members.has("render_complete"):
		members = members.duplicate()
		members.render_complete = {"kind":CodeEdit.KIND_SIGNAL,"type":"Signal","args":[],"hint":"render_complete() — own native composition committed; IDs are current"}
	return members
func _project_items() -> Array:
	if not Profile.is_enabled(): return _project_items_profiled()
	var start := Time.get_ticks_usec()
	var result: Array = _project_items_profiled()
	Profile.elapsed("completion.project_items",start)
	return result
func _project_items_profiled() -> Array:
	if _project_items_ready: return _project_items_cache
	_discover()
	_project_items_ready = true
	_project_items_cache = []
	if not project_index.errors.is_empty(): return []
	var paths: Array = project_index.sources.keys()
	paths.sort()
	var resolver := _source_resolver()
	resolver.include_members = false
	for path in paths:
		var authored: String = project_index.resource(path)
		var name: String = str(path).get_file().get_basename()
		if authored == _path or not name.is_valid_identifier(): continue
		if Profile.is_enabled(): Profile.add("completion.project_classification")
		resolver.file.diagnostics.clear()
		var output: String = project_index.resource(ProjectSources.output_for(path))
		var info: Dictionary = resolver._gogo(name,output,authored,resolver.file.span(0))
		if info.is_empty(): continue
		_project_items_cache.append({"alias":name,"canonical":name+"Component","path":output,"source":authored,"native":info.native})
	return _project_items_cache
func _project_path(name: String) -> String:
	if not name.is_valid_identifier() or _symbols.has(name) or ClassDB.class_exists(name): return ""
	var info := _tag_info(name,{})
	return info.gogo_path if info.has("project_source") else ""
func _import_context(row: int) -> Dictionary:
	if _has_component_ids: _index_ids()
	var symbols := _symbols.duplicate()
	var aliases := _plain_aliases.duplicate()
	var scope := _lexical_members(row)
	for name in aliases.keys():
		if _layout_names.has(name) or scope.get(name,{})!=_scoped.get("",{}).get(name,{}): aliases.erase(name)
	for name in _layout_names: symbols[name] = {}
	return {"symbols":symbols,"aliases":aliases}
func _project_options(prefix: String, row: int) -> Dictionary:
	var result := {}
	var imports := _import_context(row)
	for item in _project_items():
		var alias: String = Imports.alias_for(item,imports.symbols,imports.aliases)
		if not str(item.alias).begins_with(prefix) and not alias.begins_with(prefix): continue
		var label: String = item.alias+" — Gogo Component — "+item.source+" ("+item.native+")"
		result[label] = {"kind":CodeEdit.KIND_CLASS,"insert":alias,"import":{"alias":alias,"path":item.path},"match":prefix}
	return result
func _catalog_options(prefix: String, tags: bool, row: int) -> Dictionary:
	var result: Dictionary = {}
	var imports := _import_context(row)
	var dimension := 3 if _base == "Node3D" or ClassDB.class_exists(_base) and ClassDB.is_parent_class(_base,"Node3D") else (2 if _base == "Node2D" or ClassDB.class_exists(_base) and ClassDB.is_parent_class(_base,"Node2D") else 0)
	for item in Catalog.ITEMS:
		if tags and (item.dimension == 0 or dimension != 0 and item.dimension != dimension): continue
		if not tags and item.dimension != 0: continue
		var alias: String = Imports.alias_for(item,imports.symbols,imports.aliases)
		var label: String = item.canonical if str(item.canonical).begins_with(prefix) and not str(item.alias).begins_with(prefix) else item.alias
		if not label.begins_with(prefix) and not alias.begins_with(prefix): continue
		if alias != item.alias: label += " (as "+alias+")"
		result[label+" — "+item.canonical+" ("+item.origin+")"] = {"kind":CodeEdit.KIND_CLASS,"insert":alias,"import":{"alias":alias,"path":Catalog.path(item)},"match":prefix}
	return result
func _path_options(left: String, context: Dictionary, source: String, row: int, column: int) -> Array:
	if context.quote.length() != 1: return []
	var start := -1
	for token in context.tokens:
		if token.kind == "string" and token.text == context.quote: start = token.start
	if start < 0: return []
	var before := left.left(start).strip_edges()
	var tokens := _tokens(before)
	if tokens.is_empty(): return []
	var allowed: bool = tokens[-1].text == "extends" or tokens.size() >= 2 and tokens[-1].text == "(" and tokens[-2].text in ["load","preload"]
	if not allowed: return []
	var value := left.substr(start+1)
	if "\\" in value or value.contains("\"") or value.contains("'") or value.begins_with("user://") or value.is_absolute_path() and not value.begins_with("res://"): return []
	var base := Build.output_for(source).get_base_dir()
	var slash := value.rfind("/")
	var directory := value.left(slash+1) if slash >= 0 else ""
	var prefix := value.substr(slash+1)
	var target := directory if directory.begins_with("res://") else base.path_join(directory).simplify_path()
	if not target.begins_with("res://") or target.contains("/../"): return []
	for part in target.trim_prefix("res://").split("/"):
		if part.begins_with("."): return []
	if target != "res://":
		var containment := Build.new()
		containment._project = ProjectSettings.globalize_path("res://").trim_suffix("/")
		if not containment._safe(ProjectSettings.globalize_path(target).trim_suffix("/")): return []
	var access := DirAccess.open(target)
	if access == null: return []
	var result: Array = []
	var extensions := ResourceLoader.get_recognized_extensions_for_type("")
	access.list_dir_begin()
	var name := access.get_next()
	while not name.is_empty() and result.size() < 256:
		if not name.begins_with(".") and name.begins_with(prefix) and (not access.has_method("is_link") or not access.call("is_link",name)) and (access.current_is_dir() or name.get_extension() in extensions):
			var is_dir := access.current_is_dir()
			var insert: String = context.quote+directory+name+("/" if is_dir else context.quote)
			result.append({"text":insert,"insert":insert,"kind":CodeEdit.KIND_FILE_PATH,"row":row,"start":start,"column":column,"path":true})
		name = access.get_next()
	access.list_dir_end()
	return result
func import_plan(text: String, source: String, requests: Array = [], caret_row: int = -1) -> Dictionary:
	_index(text,source)
	# candidates() leaves a cursor-specific merged type lookup. Rebuild from
	# lexical imports even on an unchanged/cached buffer before planning edits.
	_aliases = _layout_aliases(text,source,caret_row if caret_row>=0 else text.count("\n"),_plain_aliases)
	var imports := _import_context(caret_row if caret_row>=0 else text.count("\n"))
	if requests.is_empty():
		var lexical := Context.new()
		lexical.update(text)
		var file := Source.new(text,source)
		for row in range(lexical.lines.size()):
			_aliases = _layout_aliases(text,source,row,_plain_aliases)
			for token in lexical.line(row).tokens:
				if token.kind != "tag" or not token.text.is_valid_identifier(): continue
				var offset: int=file.line_start(row+1)+token.start
				if _layout_spans.any(func(span): return offset>=span.start.index and offset<span.end.index): continue
				if _aliases.has(token.text) or _symbols.has(token.text) or ClassDB.class_exists(token.text): continue
				var item := Catalog.named(token.text)
				# Bare native spellings keep their meaning; only deliberate popup
				# selection imports a colliding Estragon component such as Button.
				if not item.is_empty() and item.dimension != 0: requests.append({"alias":token.text,"path":Catalog.path(item)})
				if item.is_empty():
					var path := _project_path(token.text)
					if not path.is_empty(): requests.append({"alias":token.text,"path":path})
	return Imports.plan(text,source,requests,imports.symbols,imports.aliases,_tokens(text))
func definition(text: String, source: String, symbol: String) -> String:
	_index(text,source)
	if _plain_aliases.has(symbol):
		var target: String = _plain_aliases[symbol]
		if not target.is_absolute_path(): return target
		var resolver := _source_resolver()
		var authored := resolver.source_path(target)
		if project_index.exact_snapshot and (authored.is_empty() or not resolver._source_exists(authored)): return ""
		return authored
	_index_ids()
	if _symbols.get(symbol,{}).get("component_id",false): return source
	var path := _project_path(symbol)
	return _source_resolver().source_path(path) if not path.is_empty() else ""
func _grid_type(type: String, aliases: Dictionary, visited: Array = []) -> bool:
	var name: String = aliases.get(type,type)
	if name in visited or visited.size()>=12: return false
	var grid := Catalog.named("EstragonGrid")
	if not grid.is_empty() and name==Catalog.path(grid): return true
	if not name.is_absolute_path(): return false
	var resolver := _source_resolver()
	name = resolver.source_path(name)
	if name.is_empty() or name in visited or not resolver._source_exists(name): return false
	var declarations := _script(name)
	return _grid_type(declarations.base,declarations.aliases,visited+[name])

func candidates(text: String, source: String, lexical: RefCounted, row: int, column: int) -> Array:
	_lexical = lexical
	_index(text,source)
	_aliases = _layout_aliases(text,source,row,_plain_aliases)
	lexical.update(text)
	var context: Dictionary = lexical.context(row,column)
	if context.suppressed: return _path_options(lexical.lines[row].left(column),context,source,row,column)
	var left: String = lexical.lines[row].left(column)
	var prefix := ""
	var cursor := left.length()-1
	while cursor >= 0 and (_identifier.identifier_part(left[cursor]) or left[cursor] == ":"):
		prefix = left[cursor]+prefix
		cursor -= 1
	if context.mode == "tag" and context.closing: prefix = "/"+prefix
	var member_cursor := cursor
	while member_cursor>=0 and left[member_cursor] in [" ","\t"]: member_cursor -= 1
	var offered: Dictionary = {}
	if context.mode == "tag":
		if context.closing:
			if not context.tags.is_empty(): offered["/"+context.tags[-1]] = {"kind":CodeEdit.KIND_CLASS}
			# A paired closing-name edit has the same deliberate component choices
			# as an opening name. Missing/mismatched closers keep normal assistance.
			var position: int = Source.new(text,source).line_start(row+1)+column
			if lexical.paired_names(text).any(func(pair):return position>=pair.second.x and position<=pair.second.y):
				var choices := _catalog_options(prefix.trim_prefix("/"),true,row)
				choices.merge(_project_options(prefix.trim_prefix("/"),row))
				for label in choices:
					var item: Dictionary = choices[label].duplicate()
					item.insert = "/"+item.insert
					offered["/"+label] = item
		elif context.name_pending or not left.substr(maxi(0,left.rfind("<"))+1).contains(" ") and not left.substr(maxi(0,left.rfind("<"))+1).contains("\t"):
			for name in _classes:
				if ClassDB.is_parent_class(name,"Node") and ClassDB.can_instantiate(name): offered[name] = {"kind":CodeEdit.KIND_CLASS}
			for name in _aliases:
				if not _tag_info(name,_aliases).is_empty(): offered[name] = {"kind":CodeEdit.KIND_CLASS,"origin":"layout preset" if _layout_names.has(name) else "explicit Node preload"}
			for entry in ProjectSettings.get_global_class_list():
				var known := Catalog.named(str(entry["class"]))
				if not known.is_empty() and Catalog.path(known) == str(entry.path): continue
				if str(entry["class"]).begins_with(prefix) and not _tag_info(str(entry["class"]),{}).is_empty(): offered[entry["class"]] = {"kind":CodeEdit.KIND_CLASS,"origin":"project Node"}
			for item in Catalog.ITEMS:
				for alias in _aliases:
					if not _layout_names.has(alias) and _aliases[alias] == Catalog.path(item): offered.erase(alias)
			offered.merge(_catalog_options(prefix,true,row))
			# A bare native/global spelling with a project collision would fail
			# compilation. Offer a source-qualified explicit choice instead.
			_discover()
			var project_names := {}
			for path in project_index.sources: project_names[str(path).get_file().get_basename()] = true
			for name in offered.keys():
				if not _aliases.has(name) and project_names.has(name): offered.erase(name)
			offered.merge(_project_options(prefix,row))
		else:
			if _tag_info(context.tag,_aliases).is_empty(): return []
			var members := _tag_members(context.tag)
			if not context.tags.is_empty() and ["area","row","column","row_span","column_span"].any(func(name): return name.begins_with(prefix)):
				var parent := _tag_info(context.tags[-1],_aliases)
				if parent.has("gogo_path") and _grid_type(parent.gogo_path,{}):
					for name in ["area","row","column","row_span","column_span"]: offered[name] = {"kind":CodeEdit.KIND_MEMBER,"origin":"Grid child placement"}
			for name in members:
				if members[name].kind in [CodeEdit.KIND_MEMBER,CodeEdit.KIND_SIGNAL] and members[name].get("writable",true) and name not in ["owner","script"]: offered[name] = members[name]
			offered.key = {"kind":CodeEdit.KIND_MEMBER}
			offered.id = {"kind":CodeEdit.KIND_MEMBER,"origin":"Declare component variable","hint":'id="name" declares a typed component member. A real native id property uses {...{"id": value}}.'}
			if members.has("id") and members.id.kind==CodeEdit.KIND_MEMBER and members.id.get("writable",true):
				var value := '""' if members.id.get("type","") in ["String","StringName"] else ("0" if members.id.get("type","") in ["int","float"] else ("false" if members.id.get("type","")=="bool" else "null"))
				offered["id (native property via spread)"] = {"kind":CodeEdit.KIND_MEMBER,"insert":'{...{"id": '+value+'}}',"hint":'Native id property — spread only; explicit id="name" always declares a component variable.',"select_start":11,"select_length":value.length()}
	elif context.mode == "body": return []
	elif member_cursor >= 0 and left[member_cursor] == ".":
		var tokens := _chain_tokens(lexical,row,member_cursor)
		offered = _receiver_members(tokens,tokens.size()-1,row)

	else:
		for word in Context.KEYWORDS: offered[word] = {"kind":CodeEdit.KIND_PLAIN_TEXT}
		for name in _classes: offered[name] = {"kind":CodeEdit.KIND_CLASS}
		for native_type in range(1,TYPE_MAX):
			var type_name: String = _types._native_type({"type":native_type})
			if not type_name.is_empty(): offered[type_name] = {"kind":CodeEdit.KIND_CLASS}
		offered.Variant = {"kind":CodeEdit.KIND_CLASS}
		for entry in ProjectSettings.get_global_class_list(): offered[entry["class"]] = {"kind":CodeEdit.KIND_CLASS}
		offered.merge(_scope_members(row),true)
		offered.merge(_members(_base,_aliases),false)
		offered.merge(_catalog_options(prefix,false,row))
		if cursor >= 0 and left[cursor] == "@":
			offered.clear()
			for name in ["bindable","tool","export","export_range","onready","warning_ignore"]: offered[name] = {"kind":CodeEdit.KIND_PLAIN_TEXT}
	var result: Array = []
	var callable_attribute: bool = context.mode=="gd" and _callable_attribute(lexical,context,row,column)
	for name in offered:
		if (str(name).begins_with(prefix) or offered[name].has("match")) and (not str(name).begins_with("_") or prefix.begins_with("_") or _symbols.has(name)):
			var item: Dictionary = offered[name]
			var insert: String = item.get("insert",str(name).trim_prefix("bind:") if prefix.begins_with("bind:") else str(name))
			if context.mode=="gd" and member_cursor>=0 and left[member_cursor]=="." and item.kind==CodeEdit.KIND_FUNCTION and not callable_attribute and not lexical.lines[row].substr(column).strip_edges().begins_with("("):
				insert += "()"
			var display: String = str(name) if item.has("import") else (str(name)+" — "+str(item.origin) if item.has("origin") else str(name))
			if context.mode == "tag" and item.kind == CodeEdit.KIND_MEMBER and not str(item.get("type","")).is_empty(): display += " — "+str(item.type)
			if context.mode == "tag" and not item.has("import") and ClassDB.class_exists(insert): display += " — Godot "+ClassDB.get_parent_class(insert)
			result.append({"text":display,"insert":insert,"kind":item.kind,"row":row,"start":cursor if context.mode == "tag" and context.closing else cursor+1,"column":column,"hint":item.get("hint",""),"imports":[item["import"]] if item.has("import") else [],"select_start":item.get("select_start",-1),"select_length":item.get("select_length",0)})
	result.sort_custom(func(a,b): return a.text < b.text)
	return result

func _layout_aliases(text: String, source: String, row: int, existing: Dictionary) -> Dictionary:
	if not Profile.is_enabled(): return _layout_aliases_cached(text,source,row,existing)
	var start := Time.get_ticks_usec()
	var result: Dictionary = _layout_aliases_cached(text,source,row,existing)
	Profile.elapsed("completion.layouts",start)
	return result
func _layout_aliases_cached(text: String, source: String, row: int, existing: Dictionary) -> Dictionary:
	if not _has_layout:
		_layout_names.clear()
		_layout_spans.clear()
		return existing.duplicate()
	if _layout_cache.has(row):
		_layout_names = _layout_cache[row].names.duplicate()
		_layout_spans = _layout_cache[row].spans
		return _layout_cache[row].aliases.duplicate()
	var result := _layout_aliases_profiled(text,source,row,existing)
	if _layout_cache.size()>=64: _layout_cache.clear()
	_layout_cache[row] = {"aliases":result.duplicate(),"names":_layout_names.duplicate(),"spans":_layout_spans.duplicate()}
	return result
func _layout_aliases_profiled(text: String, source: String, row: int, existing: Dictionary) -> Dictionary:
	if Profile.is_enabled(): Profile.add("completion.layout_parse")
	# Completion is tolerant and source-only. Use completed declarations before
	# the edited line; incomplete markup must never execute/load authored code.
	var file := Source.new(text,source)
	var parser := Parser.new(file)
	parser.parse()
	var module = parser.module
	var index := Layouts.new(file)
	index.module = module
	index._index()
	var target := file.line_start(row+1)
	var result := existing.duplicate()
	_layout_names.clear()
	_layout_spans.clear()
	for part in module.parts:
		if part is Model.Layout: _layout_spans.append(part.span)
	var paths := {}
	for part in module.parts:
		if not part is Model.Layout or part.span.end.index>target: continue
		var names: Array = [part.root]
		for child in part.root.children:
			if child is Model.Component: names.append(child)
		for node in names:
			if not node.name.is_valid_identifier(): continue
			var binding := Model.Preset.new()
			binding.name = node.name
			binding.visible = part.span.end.index
			binding.scope = index._scope(part.span.start.index)
			var previous = index._visible(node.name,part.span.start.index)
			if previous!=null: binding.symbol = previous.symbol
			elif existing.has(node.name): binding.symbol = existing[node.name]
			else: binding.symbol = (preload("../runtime/node/grid.gd") as Script).resource_path if node==part.root else (preload("../runtime/node/box.gd") as Script).resource_path
			paths[node.name] = binding.symbol
			module.presets.append(binding)
	for name in paths:
		var binding = index._visible(name,target)
		if binding!=null:
			result[name] = binding.symbol
			_layout_names[name] = true
	return result

func definition_location(text: String, source: String, symbol: String, row: int) -> Dictionary:
	_index(text,source)
	if _plain_aliases.has(symbol): return {}
	var info: Dictionary = _scope_members(row,true).get(symbol,{})
	if not info.get("component_id",false): return {}
	return {"source":info.source,"row":info.row,"column":info.column}
