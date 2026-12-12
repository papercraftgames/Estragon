@tool
extends RefCounted
## Application rename evidence policy. Symbol resolution and edits remain in
## SourceQueries. The supported native surface can grow with focused proofs.
const ProjectSources = preload("project_sources.gd")
const Source = preload("source.gd")
const Model = preload("model.gd")
const VERSION := 1
const BASES := ["RefCounted","Node","Node2D","Node3D","Control","Label","Button"]
const NATIVE_TAGS := ["Node","Node2D","Node3D","Control","Label","Button","ColorRect","HBoxContainer","VBoxContainer"]
const VALUES := ["bool","int","float","String","StringName","Vector2","Vector2i","Vector3","Vector3i","Vector4","Vector4i",
	"Rect2","Rect2i","Color","Array","Dictionary","PackedStringArray"]
const BUILTINS := ["abs","absf","absi","clamp","clampf","clampi","min","minf","mini","max","maxf","maxi","round","roundi","roundf","print","str"]
const NATIVE_METHODS := {"Node":["get_window","get_node","get_node_or_null","add_child","remove_child","is_inside_tree","queue_free"],
	"Object":["get_instance_id"]}
const NATIVE_FIELDS := {"Node":["name","owner"],"Node2D":["position","rotation","scale"],
	"Node3D":["position","rotation","scale"],"Control":["position","size"],"Label":["text"],"Button":["text","disabled"]}
const SDK_NODES := ["estragon_2d","estragon_3d","rect","text","button","vbox","hbox"]

static func qualify(queries, inventory: Dictionary) -> Dictionary:
	if inventory.get("managed")!=true or not inventory.get("documents") is Dictionary \
		or not inventory.get("serialized") is Array or not inventory.get("external") is Array \
		or not _digest(inventory.get("project_config_sha256")) or not _digest(inventory.get("sdk_sha256")):
		return _fail("incomplete_inventory")
	if not inventory.serialized.is_empty():
		return _fail("serialized_scene_or_resource",{"input":inventory.serialized[0]})
	if not inventory.external.is_empty():
		return _fail("external_caller_or_dependency",{"input":inventory.external[0]})
	if queries._context!=ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/"):
		return _fail("target_worker_required")
	if inventory.project_config_sha256!=current_config():
		return _fail("project_config_revision_mismatch")
	for setting in ProjectSettings.get_property_list():
		if str(setting.name).begins_with("autoload/"):
			return _fail("external_autoload",{"setting":setting.name})
	if ProjectSettings.get_setting("application/run/main_loop_type","SceneTree")!="SceneTree":
		return _fail("external_main_loop")
	var paths: Array = queries._documents.keys()
	paths.sort()
	if paths.is_empty() or inventory.documents.size()!=paths.size(): return _fail("incomplete_inventory")
	var witness := [VERSION,queries._snapshot,queries._context,inventory.project_config_sha256,inventory.sdk_sha256]
	for path in paths:
		var document: Dictionary = queries._documents[path]
		var digest: String = document.text.sha256_text()
		var supplied = inventory.documents.get(path)
		if not supplied is Dictionary or supplied.get("revision")!=document.revision or supplied.get("sha256")!=digest:
			return _fail("inventory_revision_mismatch",{"path":path})
		if not path.ends_with(".gogo") or not document.editable:
			return _fail("external_caller_or_dependency",{"path":path})
		witness.append([path,document.revision,digest])
	var launcher: Variant = inventory.get("launcher")
	var launcher_problem := _launcher(queries,launcher)
	if not launcher_problem.is_empty(): return launcher_problem
	var configured_scene: String = ProjectSettings.get_setting("application/run/main_scene","")
	if not configured_scene.is_empty() and configured_scene!=launcher.path:
		return _fail("unsupported_configured_main_scene",{"path":configured_scene})
	witness.append([launcher.path,launcher.entry,launcher.text.sha256_text()])
	for problem in queries._unsupported:
		return _fail(problem.reason,problem)
	for path in paths:
		var problem := _source(queries,queries._parsed[path])
		if not problem.is_empty(): return problem
	return {"status":"ok","witness":JSON.stringify(witness).sha256_text()}

static func current_config() -> String:
	return FileAccess.get_sha256("res://project.godot")

static func supports(queries, declaration: Dictionary) -> bool:
	if declaration.scope!=0: return false
	if declaration.kind in ["var","bindable","func"]: return true
	if declaration.kind!="const": return false
	var path: String = queries._resolvers[declaration.path].aliases.get(declaration.name,"")
	return not path.is_empty() and queries._document_at(path)!=null

static func component_id_collision(document, name: String) -> bool:
	for component in document.components:
		for attribute in component.attributes:
			if attribute.name!="id" or not attribute.value is Model.Literal or not attribute.value.value is String: continue
			var id: String = attribute.value.value
			if name==id or name==id+"_changed": return true
	return false

static func _launcher(queries, launcher) -> Dictionary:
	if not launcher is Dictionary or not launcher.get("entry") is String or not launcher.get("path") is String or not launcher.get("text") is String:
		return _fail("missing_managed_launcher")
	var entry: String = launcher.entry
	if not queries._parsed.has(entry) or not queries._parsed[entry].valid:
		return _fail("incomplete_inventory",{"path":entry})
	var output := ProjectSources.output_for(entry.trim_prefix("res://"))
	if launcher.path!="res://"+output.get_base_dir().path_join("launch.tscn"):
		return _fail("unsupported_launcher",{"path":launcher.path})
	var native: String = queries._base(queries._parsed[entry],0)
	if native not in BASES or not ClassDB.is_parent_class(native,"Node"):
		return _fail("unsupported_launcher_base",{"path":entry})
	var expected := '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path=%s id="1"]\n\n[node name="Application" type="%s"]\n' % [JSON.stringify("res://"+output),native]
	if ClassDB.is_parent_class(native,"Control"):
		expected += "anchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\ngrow_horizontal = 2\ngrow_vertical = 2\n"
	expected += 'script = ExtResource("1")\n'
	if launcher.text!=expected: return _fail("serialized_scene_or_resource",{"path":launcher.path})
	return {}

static func _source(queries, document) -> Dictionary:
	var path: String = document.file.name
	var resolver = queries._resolvers[path]
	var base: String = queries._base(document,0)
	if base not in BASES and queries._document_at(base)==null:
		return _fail("external_or_unsupported_base",{"path":path,"base":base})
	if document.class_scopes.size()>1 or not document.global_name.is_empty():
		return _fail("unsupported_nested_or_global_class",{"path":path})
	# Use the compiler's exact native tokens and resolver-owned preload path
	# identities. Strings and comments do not act as a spelling denylist.
	var syntax: Array = document.native_syntax
	for i in range(syntax.size()):
		var token = syntax[i]
		var previous = syntax[i-1] if i>0 else null
		var next = syntax[i+1] if i+1<syntax.size() else null
		# Godot's Object membership operator checks property, method and
		# signal names. These keyword-led accesses are not v1 binder sites.
		if token.kind=="identifier" and token.text=="in":
			return _site(queries,path,token,"unsupported_membership_or_iteration")
		if token.text=="[":
			return _site(queries,path,token,"unsupported_index_dispatch")
		if token.text=="." and (previous!=null and previous.kind=="newline" or next!=null and next.kind=="newline"):
			return _site(queries,path,token,"unsupported_multiline_receiver")
		if token.kind=="identifier" and token.text in ["Animation","AnimationPlayer","AnimationLibrary","NodePath"]:
			return _site(queries,path,token,"unsupported_animation_or_node_path")
		if token.text=="^" and next!=null and next.kind=="string":
			return _site(queries,path,token,"unsupported_animation_or_node_path")
		if token.text=="@":
			if next==null or next.text not in ["bindable","onready","warning_ignore"]:
				return _site(queries,path,token,"unsupported_annotation")
		if token.kind!="identifier" or token.text not in ["preload","load"]: continue
		var imported: String = resolver.preload_sites.get(token.span.start.index,"")
		if imported.is_empty():
			return _site(queries,path,token,"unsupported_resource_loading")
		if queries._document_at(imported)==null and _sdk_script(imported).is_empty():
			return _site(queries,path,token,"external_caller_or_dependency")
	for component in document.components:
		var tag: String = component.name
		var imported: String = resolver.aliases.get(tag,"")
		var sdk_tag := _sdk_script(imported)
		if not imported.is_empty():
			if queries._document_at(imported)==null and sdk_tag not in SDK_NODES:
				return _fail("unsupported_ggx_target",queries._location(path,component.name_span,"opening_tag"))
		else:
			var resolved: Dictionary = resolver.resolve(tag,component.name_span)
			if resolved.is_empty() or (resolved.get("gogo_path","").is_empty() and resolved.native not in NATIVE_TAGS):
				return _fail("unsupported_ggx_target",queries._location(path,component.name_span,"opening_tag"))
		for attribute in component.attributes:
			if attribute.kind=="spread" or attribute.name=="script":
				return _fail("unsupported_ggx_dynamic_keys_or_script",queries._location(path,attribute.name_span,"ggx_property"))
	for site in document.uses:
		var problem := _operation(queries,document,site)
		if not problem.is_empty(): return problem
	return {}

static func _operation(queries, document, site: Dictionary) -> Dictionary:
	var token = site.token
	var path: String = document.file.name
	var name: String = token.text
	var offset: int = token.span.start.index
	if site.kind=="opaque_key": return {}
	var candidates: Array = []
	if site.kind=="code": candidates = queries._lexical(document,name,offset)
	elif not site.chained: candidates = queries._typed_member(document,site.receiver,name,offset)
	var target: Dictionary = candidates[0] if candidates.size()==1 else {}
	if target.has("path"):
		if site.next!="(" or target.kind=="func": return {}
		return _site(queries,path,token,"unresolved_callable")
	if site.kind=="code":
		if site.next=="(" and name in BUILTINS+VALUES: return {}
		if site.next!="(" and (name in VALUES+BASES or name in ["Element","Variant","PI","TAU","INF","NAN"]): return {}
		if target.get("kind")=="native_member" and _native_allowed(queries,target,name,site.next=="("): return {}
	elif site.kind=="member":
		if not site.chained and name=="new" and site.next=="(":
			var receivers: Array = queries._lexical(document,site.receiver,offset)
			if receivers.size()==1 and _constructor(queries,receivers[0]): return {}
		if target.get("kind")=="native_member" and _native_allowed(queries,target,name,site.next=="("): return {}
		if not site.chained and name in ["call","call_deferred"] and site.next=="(":
			var receivers: Array = queries._lexical(document,site.receiver,offset)
			if receivers.size()==1 and receivers[0].kind=="func": return {}
		if site.has("zero_arg_receiver") and site.next!="(" and name in ["title","size"]:
			var receiver = site.zero_arg_receiver
			var methods: Array = queries._lexical(document,receiver.text,receiver.span.start.index)
			if receiver.text=="get_window" and methods.size()==1 and methods[0].id=="native:Node:get_window" \
				and queries._native_member("Window",name): return {}
	return _site(queries,path,token,"unsupported_native_dispatch" if site.next=="(" or site.kind=="member" else "unresolved_application_identity")

static func _constructor(queries, receiver: Dictionary) -> bool:
	if receiver.kind=="native_class": return receiver.name in BASES
	if receiver.kind!="const" or receiver.scope!=0: return false
	var path: String = queries._resolvers[receiver.path].aliases.get(receiver.name,"")
	return not path.is_empty() and queries._document_at(path)!=null

static func _native_allowed(queries, target: Dictionary, name: String, call: bool) -> bool:
	var owner: String = target.id.get_slice(":",1)
	var contracts := NATIVE_METHODS if call else NATIVE_FIELDS
	if name not in contracts.get(owner,[]): return false
	return ClassDB.class_has_method(owner,name) if call else queries._native_member(owner,name)

static func _sdk_script(path: String) -> String:
	if path.is_empty(): return ""
	var root := (Source as Script).resource_path.get_base_dir().get_base_dir()
	var absolute := ProjectSettings.globalize_path(path).simplify_path()
	var relative := absolute.trim_prefix(ProjectSettings.globalize_path(root).simplify_path()+"/")
	if relative=="runtime/composition/element.gd": return "Element"
	if relative.get_base_dir()=="runtime/node" and relative.get_extension()=="gd":
		var name := relative.get_file().get_basename()
		if name in SDK_NODES: return name
	return ""

static func _digest(value) -> bool:
	return value is String and value.length()==64 and value.to_lower()==value and value.is_valid_hex_number(false)

static func _site(queries, path: String, token, reason: String) -> Dictionary:
	return _fail(reason,queries._location(path,token.span,"application_boundary"))

static func _fail(reason: String, fields: Dictionary = {}) -> Dictionary:
	var value := fields.duplicate()
	value.status = "incomplete"
	value.reason = reason
	return value
