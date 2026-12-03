@tool
extends RefCounted
## Saved-byte witness for background notifications only. Never authorizes Play.
const Profile=preload("profile.tres")
const Scope=preload("../compiler/project_sources.gd")
const Parser=preload("../compiler/parser.gd")
const Source=preload("../compiler/source.gd")
const Model=preload("../compiler/model.gd")
const Dependencies=preload("script_dependencies.gd")
var _inputs: Dictionary={}
var _outputs: Dictionary={}
var _sources: Dictionary={}
var _owned_sources: Dictionary={}
var _classes: Array=[]
var _edges: Dictionary={}
var _failed: Dictionary={}
var _initialized:=false
static func digest(bytes: PackedByteArray) -> String:
    var hash=HashingContext.new()
    hash.start(HashingContext.HASH_SHA256)
    hash.update(bytes)
    return hash.finish().hex_encode()
func _hash(path: String) -> String:
    if Profile.is_enabled():Profile.add("background.hash")
    if path.begins_with("uid://"):
        var uid=ResourceUID.text_to_id(path)
        return ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else "<unresolved-uid>"
    return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "<missing>"
func _inventory() -> Dictionary:
    var scope=Scope.new()
    scope.discover()
    return {"sources":scope.sources,"errors":scope.errors}
func _class_inventory() -> Array:
    var result: Array=[]
    for item in ProjectSettings.get_global_class_list():result.append(JSON.stringify(item))
    result.sort()
    return result
func _observe(inventory: Dictionary) -> Dictionary:
    var files: Dictionary={}
    for path in _inputs:files[path]=_hash(path)
    for source in inventory.sources:files["res://"+source]=_hash("res://"+source)
    for path in ["res://gogo.config.json","res://project.godot"]:files[path]=_hash(path)
    var outputs: Dictionary={}
    for path in _outputs:outputs[path]=_hash(path)
    return {"files":files,"outputs":outputs,"classes":_class_inventory(),"inventory":inventory}
func poll() -> Dictionary:
    if not Profile.is_enabled():return _poll()
    var start=Time.get_ticks_usec()
    var result=_poll()
    Profile.elapsed("background.check",start)
    return result
func _poll() -> Dictionary:
    var current=_observe(_inventory())
    if current==_failed:return {"changed":false,"inputs":[],"inventory":false}
    var changed: Array=[]
    for path in current.files:
        if not _inputs.has(path) or current.files[path]!=_inputs[path]:changed.append(path)
    var inventory: bool=current.inventory.sources!=_sources or current.classes!=_classes or not current.inventory.errors.is_empty() or changed.any(func(path):return str(path).begins_with("uid://"))
    var dirty: bool=not _initialized or inventory or not changed.is_empty() or current.outputs!=_outputs
    if Profile.is_enabled():Profile.add("background.changed" if dirty else "background.unchanged")
    return {"changed":dirty,"inputs":changed,"inventory":inventory,"snapshot":current}
func _path(raw: String) -> String:
    var parts=raw.split("::")
    var path: String=parts[-1]
    if path.begins_with("uid://"):
        var uid=ResourceUID.text_to_id(path)
        return ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else path
    return path.simplify_path()
func _code_ranges(node, text: String, code: PackedStringArray) -> void:
    if node is Model.Code:
        code.append(text.substr(node.span.start.index,node.span.end.index-node.span.start.index))
    elif node is Model.GdExpression:
        for part in node.parts:_code_ranges(part,text,code)
    elif node is Model.Component:
        for attribute in node.attributes:_code_ranges(attribute.value,text,code)
        for child in node.children:_code_ranges(child,text,code)
        for child in node.text_body:_code_ranges(child,text,code)
    elif node is Model.Layout:
        _code_ranges(node.root,text,code)
    elif node is Model.Bindable and node.initializer!=null:
        _code_ranges(node.initializer,text,code)
func _dependencies(path: String, hash: String) -> Array:
    if _edges.has(path) and _edges[path].hash==hash:return _edges[path].paths
    var paths: Array=[]
    if FileAccess.file_exists(path):
        if path.ends_with(".gd"):
            paths=Array(Dependencies.paths(FileAccess.get_file_as_string(path),path,{},true))
        elif path.ends_with(".gogo"):
            # Reuse compiler code ranges, never regex/lex mixed markup as GD.
            var source=Source.new(FileAccess.get_file_as_string(path),path)
            var parser=Parser.new(source)
            parser.parse()
            var code: PackedStringArray=[]
            if parser.module!=null:
                for part in parser.module.parts:
                    _code_ranges(part,source.text,code)
            paths=Array(Dependencies.paths("\n".join(code),Scope.output_for(path),{},true))
        elif path.get_extension() in ["tscn","tres","res","scn"]:
            for dependency in ResourceLoader.get_dependencies(path):
                var parts=dependency.split("::")
                if parts[0].begins_with("uid://"):paths.append(parts[0])
                paths.append(_path(dependency))
    _edges[path]={"hash":hash,"paths":paths}
    return paths
func begin(snapshot: Dictionary = {}) -> Dictionary:
    var inventory: Dictionary=snapshot.inventory if snapshot.has("inventory") else _inventory()
    var files: Dictionary={}
    var observed: Dictionary=snapshot.get("files",{})
    var pending: Array=["res://gogo.config.json","res://project.godot"]
    for source in inventory.sources:pending.append("res://"+source)
    for item in ProjectSettings.get_global_class_list():pending.append(str(item.path))
    # Keep unresolved/previous edges during invalid-source recovery. A repaired
    # dependency must wake a failed build even when the Gogo bytes are unchanged.
    if not _failed.is_empty():
        for path in _inputs:pending.append(path)
    while not pending.is_empty():
        var path: String=pending.pop_back()
        if files.has(path):continue
        # Native global-class inventory can name one of our outputs. Its
        # authored bytes are input; treating generated bytes as input would
        # turn our own successful write into another background build.
        var authored_source=path.get_base_dir().get_base_dir().path_join(path.get_file().get_basename()+".gogo")
        if path.get_base_dir().get_file()=="generated" and FileAccess.file_exists(authored_source):
            pending.append(authored_source)
            continue
        var hash: String=observed[path] if observed.has(path) else _hash(path)
        files[path]=hash
        if path.begins_with("uid://"):
            var resolved=_path(path)
            if resolved!=path:pending.append(resolved)
            continue
        for dependency in _dependencies(path,hash):
            var authored: String=dependency.get_base_dir().get_base_dir().path_join(dependency.get_file().get_basename()+".gogo")
            if dependency.get_base_dir().get_file()=="generated" and FileAccess.file_exists(authored):pending.append(authored)
            else:pending.append(dependency)
        if FileAccess.file_exists(path) and path.get_extension() not in ["import","uid"]:
            pending.append(path+".import")
            pending.append(path+".uid")
    var recovery=files.duplicate()
    for path in _inputs:
        if not recovery.has(path):recovery[path]=_hash(path)
    var outputs: Dictionary=snapshot.get("outputs",{})
    if not snapshot.has("outputs"):
        for path in _outputs:outputs[path]=_hash(path)
    var classes: Array=snapshot.classes if snapshot.has("classes") else _class_inventory()
    return {"files":files,"recovery":recovery,"outputs":outputs,"classes":classes,"sources":inventory.sources,"inventory":inventory}
func retired(before: Dictionary) -> Array:
    var result: Array=[]
    for source in _owned_sources:
        if before.sources.has(source):continue
        var output: String=Scope.output_for(source)
        if _outputs.has("res://"+output):
            result.append(output)
            result.append(output+".map.json")
            if FileAccess.file_exists("res://"+output+".uid"):result.append(output+".uid")
    return result
func accept(before: Dictionary, report: Dictionary) -> void:
    _initialized=true
    _inputs=before.files
    _classes=before.classes
    _sources=before.sources
    if report.ok:
        _owned_sources=before.sources.duplicate()
        _outputs=report.background_artifacts.duplicate()
        for path in _edges.keys():
            if not _inputs.has(path):_edges.erase(path)
        _failed.clear()
    else:
        # Remember an unchanged failed attempt, not a successful validation.
        # Explicit builds never consult this witness.
        _inputs=before.recovery
        _failed={"files":before.recovery,"outputs":before.outputs,"classes":before.classes,"inventory":before.inventory}
