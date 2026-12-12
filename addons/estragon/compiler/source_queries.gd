@tool
extends RefCounted
## Versioned, editor-independent authored reference queries. See SOURCE_QUERIES.md.
const Symbols = preload("authored_symbols.gd")
const Model = preload("model.gd")
const Source = preload("source.gd")
const Resolver = preload("native/resolver.gd")
const ProjectSources = preload("project_sources.gd")
const Lexer = preload("lexer.gd")
const ApplicationRename = preload("application_rename.gd")
const CAPABILITY_VERSION := 1
const REFLECTION := ["get","set","get_indexed","set_indexed","call","callv","call_deferred","call_thread_safe","set_deferred","has_method","has_signal","connect","disconnect","is_connected","emit_signal","Callable","Signal","tween_property","tween_method"]
const NAMED_DISPATCH := ["get","set","call","callv","call_deferred","call_thread_safe","set_deferred","has_method","has_signal","connect","disconnect","is_connected","emit_signal"]
const RESERVED := ["build_view","render_complete","to_data","_gogo_data_changed","PI","TAU","INF","NAN","void","trait","namespace","yield","bool","int","float","String","StringName","Array","Dictionary","Variant","Vector2","Vector2i","Vector3","Vector3i","Vector4","Vector4i","Rect2","Rect2i","Transform2D","Transform3D","Basis","Color","Quaternion","Plane","AABB","Projection","NodePath","RID","Object","Signal","Callable"]

var _snapshot := ""
var _context := ""
var _closed := false
var _documents := {}
var _parsed := {}
var _sources: ProjectSources
var _resolvers := {}
var _declarations := {}
var _occurrences := {}
var _references := {}
var _uncertain := {}
var _reflection := []
var _unsupported := []
var _globals := {}
var _indexed := false
var _native_contracts := {}
var _application_witness := ""
var _application_config := ""

static func capabilities() -> Dictionary:
	return {"version":CAPABILITY_VERSION,"coordinates":"utf32","operations":["references","prepare_rename"],
		"application_rename":ApplicationRename.VERSION}

## Complete revisioned inventory. Exact text matches reuse the authored parse;
## project-wide links are refreshed lazily so alias/inheritance edits cannot
## leave identities from the previous snapshot in a response.
func update(snapshot: String, documents: Dictionary, project_root: String = "res://", closed_world := false) -> Dictionary:
	if snapshot.is_empty() or project_root.is_empty(): return _reply("invalid_snapshot")
	var project := ProjectSources.new(project_root)
	project.exact_snapshot = true
	project.discovered = true
	var next := {}
	for path in documents:
		var document: Variant = documents[path]
		if not path is String or not path.begins_with("res://") or path!=path.simplify_path() or not (path.ends_with(".gogo") or path.ends_with(".gd")):
			return _reply("invalid_path")
		if not document is Dictionary or not document.get("text") is String or not document.get("revision") is String or document.revision.is_empty():
			return _reply("invalid_document")
		if _documents.has(path) and _documents[path].revision==document.revision and _documents[path].text!=document.text:
			return _reply("revision_conflict",{"path":path})
		var relative: String = path.trim_prefix("res://")
		if relative.begins_with("/") or "\\" in relative or ":" in relative or ".." in relative.split("/"):
			return _reply("invalid_path")
		var resource := project.resource(relative)
		project.overrides[resource] = document.text
		# Resolver paths use res:// for the active project and absolute paths
		# for an alternate project root. Accept either as an exact overlay key.
		project.overrides[path] = document.text
		if path.ends_with(".gogo"): project.sources[relative] = true
		next[path] = {"text":document.text,"revision":document.revision,"editable":path.ends_with(".gogo") and document.get("editable",true)==true}
	if snapshot==_snapshot and (_documents!=next or project.root!=_context or closed_world!=_closed):
		return _reply("revision_conflict")
	var parses := {}
	var reused := 0
	for path in next:
		if _documents.has(path) and _documents[path].text==next[path].text and _parsed.has(path):
			parses[path] = _parsed[path]
			reused += 1
	_snapshot = snapshot
	_application_witness = ""
	_context = project.root
	_closed = closed_world
	_documents = next
	_parsed = parses
	_sources = project
	_resolvers.clear()
	_indexed = false
	return _reply("ok",{"reused_documents":reused})

func references(snapshot: String, path: String, line: int, column: int) -> Dictionary:
	if snapshot.is_empty() or snapshot!=_snapshot: return _reply("stale_snapshot")
	if not _documents.has(path): return _reply("unsupported",{"reason":"outside_snapshot"})
	_index()
	var document = _parsed[path]
	var offset: int = document.file.index_at_code_point(line,column)
	if offset<0: return _reply("invalid_position")
	if not document.valid: return _reply("unsupported",{"reason":"invalid_authored_source"})
	for item in _occurrences.get(path,[]):
		if offset<item.span.start.index: break
		if offset>=item.span.end.index: continue
		if item.status!="resolved": return _reply(item.status,{"reason":item.reason,"selection":_location(path,item.span,item.role)})
		var declaration: Dictionary = item.declaration
		var locations: Array = []
		for use in _references.get(declaration.id,[]):
			locations.append(_location(use.path,use.span,use.role))
		var limitations := _limitations(declaration)
		return _reply("resolved",{
			"symbol":_public_symbol(declaration),
			"selection":_location(path,item.span,item.role),
			"references":locations,
			"complete":limitations.is_empty(),
			"limitations":limitations,
		})
	return _reply("unsupported",{"reason":"no_authored_symbol"})

func prepare_rename(snapshot: String, path: String, line: int, column: int, replacement: String) -> Dictionary:
	return _prepare_rename(snapshot,path,line,column,replacement,false)

## Attest and bind the complete managed application context to this overlay.
func qualify_application(snapshot: String, inventory: Dictionary) -> Dictionary:
	_application_witness = ""
	if snapshot.is_empty() or snapshot!=_snapshot: return _reply("stale_snapshot")
	_index()
	var result: Dictionary = ApplicationRename.qualify(self,inventory)
	_application_witness = result.get("witness","")
	_application_config = inventory.get("project_config_sha256","") if not _application_witness.is_empty() else ""
	var status: String = result.status
	result.erase("status")
	var reply := _reply(status,result)
	reply.application_rename = ApplicationRename.VERSION
	return reply

func prepare_application_rename(snapshot: String, witness: String, path: String, line: int, column: int, replacement: String) -> Dictionary:
	var result: Dictionary
	if snapshot.is_empty() or snapshot!=_snapshot: result = _reply("stale_snapshot")
	elif witness.is_empty() or witness!=_application_witness or _application_config!=ApplicationRename.current_config():
		result = _reply("stale_application_inventory")
	else: result = _prepare_rename(snapshot,path,line,column,replacement,true)
	result.application_rename = ApplicationRename.VERSION
	result.witness = witness
	return result

func _prepare_rename(snapshot: String, path: String, line: int, column: int, replacement: String, application: bool) -> Dictionary:
	var result := references(snapshot,path,line,column)
	if result.status!="resolved": return result
	var symbol: Dictionary = result.symbol
	if not symbol.editable or symbol.kind=="class_name":
		return _reply("unsupported",{"reason":"read_only_or_global_declaration","symbol":symbol})
	if not _valid_identifier(replacement):
		return _reply("invalid_identifier",{"symbol":symbol})
	var declaration: Dictionary = _declarations[symbol.id]
	var limitations: Array = result.limitations
	if application and declaration.member:
		if not ApplicationRename.supports(self,declaration):
			return _reply("unsupported",{"reason":"unsupported_application_declaration","symbol":symbol})
		limitations = limitations.filter(func(item): return item.reason!="open_source_inventory")
	if not limitations.is_empty():
		return _reply("incomplete",{"symbol":symbol,"limitations":limitations})
	if replacement==symbol.name: return _reply("ok",{"symbol":symbol,"edits":[]})
	if declaration.member and replacement.begins_with("_"):
		return _reply("invalid_identifier",{"symbol":symbol})
	# Reject existing spellings that might capture a reference, including a
	# previously unresolved use, native member, or introduced bindable signal.
	var introduced := [replacement]
	if declaration.has("generated_signal"): introduced.append(replacement+"_changed")
	for name in introduced:
		if ClassDB.class_exists(name) or _globals.has(name) or not _uncertain.get(name,[]).is_empty():
			return _reply("collision",{"name":name})
		if declaration.member and _reflection.any(func(site): return site.get("name","")==name):
			return _reply("collision",{"name":name})
		for document in _parsed.values():
			if declaration.member or document.file.name==declaration.path:
				if document.names.has(name) or _spells(document,name) or declaration.member and ApplicationRename.component_id_collision(document,name):
					return _reply("collision",{"name":name})
				for owner in document.class_scopes:
					if _native_member(_base(document,owner),name): return _reply("collision",{"name":name})
	var edits: Array = []
	for location in [symbol.declaration]+result.references:
		if not _documents[location.path].editable:
			return _reply("unsupported",{"reason":"read_only_reference","symbol":symbol})
		if location.text!=symbol.name:
			return _reply("unsupported",{"reason":"non_identifier_reference","symbol":symbol})
		edits.append({"path":location.path,"revision":location.revision,"range":location.range,"expected":location.text,"replacement":replacement})
	edits.sort_custom(func(a,b): return a.path<b.path if a.path!=b.path else a.range.start.offset<b.range.start.offset)
	return _reply("ok",{"symbol":symbol,"edits":edits})

func _valid_identifier(value: String) -> bool:
	if value.is_empty() or value in Lexer.KEYWORDS or value in RESERVED or value.begins_with("_Gogo") or ClassDB.class_exists(value):
		return false
	# Use the common 4.0 identifier validator for replacement spellings.
	# Authored references still retain their original Unicode code points.
	return value.is_valid_identifier() and not value.begins_with("Packed")

func _reply(status: String, fields: Dictionary = {}) -> Dictionary:
	var result := {"version":CAPABILITY_VERSION,"coordinates":"utf32","snapshot":_snapshot,"project":_context,"status":status}
	result.merge(fields)
	return result

func _location(path: String, span, role: String) -> Dictionary:
	var source: Source = _parsed[path].file
	return {"path":path,"revision":_documents[path].revision,"range":{
		"start":source.code_point(span.start),"end":source.code_point(span.end),
	},"role":role,"text":source.slice(span),"provenance":"authored"}

func _public_symbol(declaration: Dictionary) -> Dictionary:
	var result := {"id":declaration.id,"name":declaration.name,"kind":declaration.kind,"editable":false,"provenance":"native"}
	if declaration.has("span"):
		result.provenance = "authored"
		result.declaration = _location(declaration.path,declaration.span,"declaration")
		result.editable = _documents[declaration.path].editable
	elif declaration.has("source"):
		result.provenance = "authored_file"
		result.source = declaration.source
	return result

func _index() -> void:
	if _indexed: return
	_indexed = true
	_declarations.clear()
	_occurrences.clear()
	_references.clear()
	_uncertain.clear()
	_reflection.clear()
	_unsupported.clear()
	_globals.clear()
	var paths := _documents.keys()
	paths.sort()
	for path in paths:
		if not _parsed.has(path):
			var relative: String = path.trim_prefix("res://")
			var output := _sources.resource(ProjectSources.output_for(relative)) if path.ends_with(".gogo") else _sources.resource(relative)
			_parsed[path] = Symbols.new(path,_documents[path].text,output)
		var document = _parsed[path]
		var source := Source.new("",path,document.file.output_path,_sources)
		# Share exact coordinate and token tables from the authored parse.
		source.text = document.file.text
		source._lines = document.file._lines
		source._utf16 = document.file._utf16
		source.native_tokens = document.file.native_tokens
		var resolver := Resolver.new(source)
		resolver.source_only = true
		_resolvers[path] = resolver
		_occurrences[path] = []
		if not document.valid:
			_unsupported.append({"path":path,"reason":"invalid_authored_source"})
			continue
		# Resolver scan records lowering metadata on its module. Keep the
		# revision-cached syntax independent of this link pass.
		var module := Model.Module.new()
		module.parts.assign(document.module.parts)
		module.identifiers = document.module.identifiers.duplicate()
		resolver.scan(module)
		if not source.diagnostics.is_empty(): _unsupported.append({"path":path,"reason":"unresolved_import"})
		if not document.global_name.is_empty():
			if not _globals.has(document.global_name): _globals[document.global_name] = []
			_globals[document.global_name].append(path)
		for declaration in document.declarations.values():
			_declarations[declaration.id] = declaration
			var candidates := [] if document.opaque(declaration.span.start.index) else [declaration]
			_record(path,declaration.span,"declaration",candidates,declaration.name)
		for site in document.unsupported:
			_unsupported.append({"path":path,"reason":site.reason,"range":_location(path,site.span,"unsupported").range})
	for path in paths:
		var document = _parsed[path]
		if not document.valid: continue
		_code(document)
		for component in document.components: _component(document,component)
		_occurrences[path].sort_custom(func(a,b): return a.span.start.index<b.span.start.index)

func _record(path: String, span, role: String, candidates: Array, name: String, reason := "unresolved_identity") -> void:
	var item := {"path":path,"span":span,"role":role}
	if candidates.size()==1:
		item.status = "resolved"
		item.declaration = candidates[0]
		if role!="declaration":
			var id: String = candidates[0].id
			if not _references.has(id): _references[id] = []
			_references[id].append(item)
	else:
		item.status = "ambiguous" if candidates.size()>1 or reason=="ambiguous_component" else "unsupported"
		item.reason = "multiple_declarations" if candidates.size()>1 else reason
		if not _uncertain.has(name): _uncertain[name] = []
		_uncertain[name].append(item)
	_occurrences[path].append(item)

func _native_member(native: String, name: String) -> bool:
	return not _native_owner(native,name).is_empty()

func _native_owner(native: String, name: String) -> String:
	while not native.is_empty() and ClassDB.class_exists(native):
		if _native_names(native).has(name): return native
		native = ClassDB.get_parent_class(native)
	return ""

func _native_names(native: String) -> Dictionary:
	if not _native_contracts.has(native):
		var members := {}
		for method in ClassDB.class_get_method_list(native,true): members[method.name] = true
		for signal_contract in ClassDB.class_get_signal_list(native,true): members[signal_contract.name] = true
		for property in ClassDB.class_get_property_list(native,true): members[property.name] = true
		for constant in ClassDB.class_get_integer_constant_list(native,true): members[constant] = true
		_native_contracts[native] = members
	return _native_contracts[native]

func _native(native: String, name: String, kind: String) -> Array:
	if kind=="native_member":
		native = _native_owner(native,name)
		if native.is_empty(): return []
	return [{"id":"native:%s:%s" % [native,name],"name":name,"kind":kind,"member":true}]

func _document_at(path: String):
	var relative: String = path.trim_prefix("res://") if path.begins_with("res://") else _sources.authored(path)
	var direct := "res://"+relative
	if relative.get_base_dir().get_file()=="generated":
		var authored := "res://"+relative.get_base_dir().get_base_dir().path_join(relative.get_file().get_basename()+".gogo")
		if _parsed.has(authored): return _parsed[authored]
	return _parsed.get(direct)

func _base(document, owner: int) -> String:
	var token = document.bases.get(owner)
	if token==null: return "RefCounted"
	if token.kind=="string":
		var path: String = token.text.substr(1,token.text.length()-2)
		return path if path.is_absolute_path() else document.file.output_path.get_base_dir().path_join(path).simplify_path()
	var aliases: Dictionary = _resolvers[document.file.name].aliases
	if aliases.has(token.text): return aliases[token.text]
	return token.text

func _class_member(document, owner: int, name: String, visited: Array = []) -> Array:
	if not document.valid or owner<0: return []
	var key := [document.file.name,owner]
	if key in visited: return []
	var own: Array = document.own(name,owner,document.file.text.length()+1)
	if not own.is_empty(): return own
	var base := _base(document,owner)
	if ClassDB.class_exists(base):
		return _native(base,name,"native_member") if _native_member(base,name) else []
	var parent = _document_at(base) if base.is_absolute_path() else null
	if parent!=null: return _class_member(parent,0,name,visited+[key])
	var classes: Array = _globals.get(base,[])
	if classes.size()==1: return _class_member(_parsed[classes[0]],0,name,visited+[key])
	if owner!=0:
		var local: Array = document.own(base,0,document.file.text.length())
		if local.size()==1 and local[0].kind=="class": return _class_member(document,local[0].body,name,visited+[key])
	return []

func _lexical(document, name: String, offset: int) -> Array:
	var scope: int = document.lexical._scope(offset)
	while not document.class_scopes.has(scope):
		if document.initializing(name,scope,offset): return []
		var local: Array = document.own(name,scope,offset)
		if not local.is_empty(): return local
		scope = document.lexical.scopes[scope].parent
	var own := _class_member(document,scope,name)
	if not own.is_empty(): return own
	if scope!=0:
		var outer: Array = document.own(name,0,offset)
		var static_names := outer.filter(func(item): return item.kind in ["class","class_name","const"])
		if not static_names.is_empty(): return static_names
	if _globals.has(name):
		var candidates: Array = []
		for path in _globals[name]:
			candidates.append_array(_parsed[path].own(name,0,offset))
		return candidates
	if ClassDB.class_exists(name): return _native(name,name,"native_class")
	return []

func _typed_member(document, receiver: String, name: String, offset: int) -> Array:
	if receiver=="self": return _class_member(document,document.owner(offset),name)
	if receiver=="super":
		# Do not accidentally select an overriding method in the current class.
		return []
	var values := _lexical(document,receiver,offset)
	if values.size()!=1: return []
	var value: Dictionary = values[0]
	if not value.has("path"):
		return _native(receiver,name,"native_member") if _native_member(receiver,name) else []
	var declaration_document = _parsed[value.path]
	var type: String = value.get("type","")
	var aliases: Dictionary = _resolvers[value.path].aliases
	var alias: String = aliases.get(value.name if value.kind=="const" and value.scope==0 and type in ["","Script","GDScript"] else type,"")
	if not alias.is_empty():
		var target = _document_at(alias)
		if target!=null: return _class_member(target,0,name)
	if value.kind in ["class_name","class"]:
		return _class_member(declaration_document,value.get("body",0),name)
	if type in ["","Variant"]: return []
	var lexical_type := _lexical(declaration_document,type,value.type_at)
	if lexical_type.size()==1 and lexical_type[0].kind in ["class_name","class"]:
		var target: Dictionary = lexical_type[0]
		return _class_member(_parsed[target.path],target.get("body",0),name)
	if ClassDB.class_exists(type) and _native_member(type,name): return _native(type,name,"native_member")
	return []

func _code(document) -> void:
	var path: String = document.file.name
	for site in document.uses:
		var token: Model.Token = site.token
		var name := token.text
		var offset := token.span.start.index
		if site.kind=="index":
			var receiver := _lexical(document,site.receiver,offset)
			if receiver.size()==1 and receiver[0].get("type","") in ["Array","Dictionary","String","StringName"]:
				continue
			_mark_dynamic(path,token.span,"dynamic_index",site.get("literal",""))
			continue
		if site.next=="(" and name in REFLECTION and not _direct_callable_operation(document,site,offset):
			_mark_dynamic(path,token.span,"reflection_or_dynamic_dispatch",site.get("first_string","") if name in NAMED_DISPATCH else "")
		var candidates := []
		if document.opaque(offset):
			pass
		elif site.kind=="member":
			if not site.chained: candidates = _typed_member(document,site.receiver,name,offset)
		elif site.kind=="code":
			candidates = _lexical(document,name,offset)
		_record(path,token.span,site.kind,candidates,name)

func _mark_dynamic(path: String, span, reason: String, literal: String) -> void:
	var site := {"path":path,"reason":reason,"range":_location(path,span,"dynamic").range}
	if not literal.is_empty() and not literal.begins_with(literal[0].repeat(3)) and "\\" not in literal:
		site.name = literal.substr(1,literal.length()-2)
	_reflection.append(site)

func _direct_callable_operation(document, site: Dictionary, offset: int) -> bool:
	if site.kind!="member" or site.chained: return false
	var target := _lexical(document,site.receiver,offset)
	if target.size()!=1: return false
	var method: String = site.token.text
	var member: Dictionary = target[0]
	return (member.kind=="func" or member.get("type","")=="Callable") and method in ["call","callv","call_deferred"] or (member.kind=="signal" or member.get("type","")=="Signal") and method in ["connect","disconnect","is_connected"]

func _component(document, component) -> void:
	var path: String = document.file.name
	var resolver: Resolver = _resolvers[path]
	# A failed tag must not hide independently resolvable siblings.
	resolver.file.diagnostics.clear()
	var resolved := resolver.resolve(component.name,component.name_span)
	var target = _document_at(resolved.get("gogo_path","")) if not resolved.is_empty() else null
	var candidates := []
	if not resolved.is_empty():
		if resolver.aliases.has(component.name) or resolver.native_aliases.has(component.name):
			candidates = document.own(component.name,0,component.name_span.start.index)
		elif resolved.get("gogo_path","").is_empty():
			candidates = _native(resolved.native,component.name,"native_class")
		elif target!=null:
			candidates = [{"id":"source:"+target.file.name,"name":component.name,"kind":"component_file","source":target.file.name}]
	if document.opaque(component.name_span.start.index): candidates = []
	_record(path,component.name_span,"opening_tag",candidates,component.name,
		"ambiguous_component" if not resolver.file.diagnostics.is_empty() and "Ambiguous" in resolver.file.diagnostics[0].message else "unresolved_component")
	if component.closing_name_span!=null:
		_record(path,component.closing_name_span,"closing_tag",candidates,component.name)
	for attribute in component.attributes:
		var name: String = attribute.name
		if attribute.kind=="spread":
			_reflection.append({"path":path,"reason":"spread_keys","range":_location(path,attribute.name_span,"dynamic").range})
			continue
		var members := []
		if target!=null:
			members = _class_member(target,0,name)
			members = members.filter(func(item): return item.kind in ["var","bindable","signal","native_member"])
		elif not resolved.is_empty() and _native_member(resolved.native,name):
			members = _native(resolved.native,name,"native_member")
		var role := "ggx_property"
		if not resolved.is_empty() and (resolved.get("signals",{}).has(name) or ClassDB.class_has_signal(resolved.native,name)): role = "ggx_signal"
		_record(path,attribute.name_span,role,members,name)

func _spells(document, name: String) -> bool:
	for site in document.uses:
		if site.token.text==name: return true
	for component in document.components:
		if component.name==name: return true
		for attribute in component.attributes:
			if attribute.name==name: return true
	return false

func _limitations(declaration: Dictionary) -> Array:
	if not declaration.has("path"): return [{"reason":"native_declaration"}]
	var limitations := []
	var path: String = declaration.path
	var name: String = declaration.name
	if declaration.member:
		if not _closed: limitations.append({"reason":"open_source_inventory"})
		if name.begins_with("_") or name in RESERVED: limitations.append({"reason":"engine_or_framework_contract"})
		if declaration.get("data_shape",false): limitations.append({"reason":"serialized_data_shape"})
		if declaration.get("external_contract",false): limitations.append({"reason":"serialized_or_rpc_declaration"})
		if _overrides(_parsed[path],declaration,name): limitations.append({"reason":"override_or_unresolved_base"})
		for site in _reflection:
			if site.get("name",name)==name or site.get("name","")==declaration.get("generated_signal","?"):
				limitations.append({"path":site.path,"reason":site.get("reason","dynamic_index"),"range":site.range})
		for site in _uncertain.get(name,[]):
			limitations.append({"path":site.path,"reason":site.reason,"range":_location(site.path,site.span,site.role).range})
		if declaration.has("generated_signal"):
			for document in _parsed.values():
				if _spells(document,declaration.generated_signal):
					limitations.append({"path":document.file.name,"reason":"generated_bindable_signal_reference"})
	for site in _unsupported:
		if site.path==path and not declaration.member or declaration.member and site.reason!="unsupported_scope":
			limitations.append(site)
	if not declaration.member:
		var document = _parsed[path]
		var scope: Dictionary = document.lexical.scopes[declaration.scope]
		for site in _uncertain.get(name,[]):
			var offset: int = site.span.start.index
			if site.path==path and offset>=scope.start and offset<scope.end and site.role=="code":
				limitations.append({"path":path,"reason":site.reason,"range":_location(path,site.span,site.role).range})
	return limitations

func _overrides(document, declaration: Dictionary, name: String) -> bool:
	if declaration.kind!="func": return false
	for candidate in _declarations.values():
		if candidate.id!=declaration.id and candidate.member and candidate.kind=="func" and candidate.name==name:
			# Renaming one implementation of a virtual dispatch family needs
			# receiver and inheritance proofs beyond the initial API.
			return true
	var base := _base(document,declaration.scope)
	var seen := {}
	while not ClassDB.class_exists(base):
		if seen.has(base): return true
		seen[base] = true
		var parent = _document_at(base) if base.is_absolute_path() else null
		var paths: Array = _globals.get(base,[])
		if parent==null and paths.size()==1: parent = _parsed[paths[0]]
		if parent==null or not parent.valid: return true
		base = _base(parent,0)
	return _native_member(base,name)
