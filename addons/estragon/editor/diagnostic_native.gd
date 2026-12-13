@tool
extends RefCounted
## Engine-specific admission and validation of a private project snapshot.
const Source = preload("../compiler/source.gd")
const Lexer = preload("../compiler/lexer.gd")
const Validation = preload("../compiler/script_validation.gd")
const PIN := "5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88"
const RECEIPT := "res://.estragon-diagnostics/result.json"
const MAX_WAIT_MSEC := 4000

static func available() -> bool:
	var engine := Engine.get_version_info()
	return engine.string=="4.7-stable (official)" and engine.hash==PIN \
		and ClassDB.class_exists("Logger") and ClassDB.class_has_method("DirAccess","create_temp") \
		and OS.has_method("execute_with_pipe") and ClassDB.has_method("class_call_static") \
		and Validation.supports_isolated_path()

# Only the admitted closure enters the mirror. Built-in native classes and
# the bundled runtime are the only implicit dependencies of this profile.
static func imports(code: String, path: String) -> Dictionary:
	if code.to_utf8_buffer().has(0) or "\u0085" in code or "\u2028" in code or "\u2029" in code:
		return {"reason":"unsupported_native_lexical_input"}
	var lexer := Lexer.new(Source.new(code,path))
	var tokens: Array = []
	var cursor := 0
	while cursor < code.length():
		var token := lexer.next_token(cursor)
		if token == null: return {"reason":"native_lexical_input_incomplete"}
		cursor = token.span.end.index
		if token.kind not in ["whitespace","comment","newline","continuation"]: tokens.append(token)
	var paths := {}
	var names := {}
	for index in tokens.size():
		var token = tokens[index]
		if token.kind != "identifier": continue
		var next = tokens[index+1] if index+1<tokens.size() else null
		names[token.text] = true
		if token.text == "_static_init" or token.text == "static" and next != null and next.text=="var":
			return {"reason":"authored_static_initialization"}
		if token.text == "tool" and index>0 and tokens[index-1].text=="@":
			return {"reason":"authored_tool_script"}
		if token.text == "r" and next != null and next.kind=="string" and token.span.end.index==next.span.start.index:
			return {"reason":"unsupported_native_raw_string"}
		var literal
		if token.text == "preload":
			if index+3>=tokens.size() or next.text!="(" or tokens[index+2].kind!="string" or tokens[index+3].text!=")":
				return {"reason":"nonliteral_native_preload"}
			literal = tokens[index+2]
		elif token.text == "extends" and next!=null and next.kind=="string":
			literal = next
		if literal == null: continue
		var dependency := _dependency(path,literal.text)
		if dependency.is_empty(): return {"reason":"unsupported_native_resource_path"}
		paths[dependency] = true
	return {"paths":paths.keys(),"identifiers":names}

static func _dependency(script_path: String, literal: String) -> String:
	var path := literal.substr(1,literal.length()-2)
	if path.is_empty(): return ""
	var relative := path.trim_prefix("res://")
	for character in relative:
		if character not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./ -": return ""
	if relative.begins_with("/"): return ""
	var base := "" if path.begins_with("res://") else script_path.trim_prefix("res://").get_base_dir()
	var parts: Array = []
	for part in base.path_join(relative).split("/",false):
		if part == "..":
			if parts.is_empty(): return ""
			parts.pop_back()
		elif part != ".":
			if part.begins_with("."): return ""
			parts.append(part)
	return "res://" + "/".join(parts)

static func check(path: String, scripts: Dictionary, globals: Dictionary, warnings: Dictionary, cancelled: Callable) -> Dictionary:
	if not available(): return {"reason":"native_capability_unavailable"}
	var folder = ClassDB.call("class_call_static","DirAccess","create_temp","estragon-diagnostics",false)
	if folder == null: return {"reason":"native_mirror_unavailable"}
	var root: String = folder.get_current_dir()
	var sdk: String = (Validation as Script).resource_path.get_base_dir().get_base_dir()
	var bridge := root.path_join(".estragon-diagnostics")
	var setup := Time.get_ticks_usec()
	var settings := 'config_version=5\n[application]\nconfig/name="Estragon semantic snapshot"\n'
	if not warnings.is_empty():
		settings += "\n[debug]\n"
		for name in warnings:
			settings += "gdscript/warnings/"+name+"="+var_to_str(warnings[name])+"\n"
	if DirAccess.make_dir_recursive_absolute(bridge)!=OK \
		or not _write(root.path_join("project.godot"),settings) \
		or not _copy_runtime(sdk.path_join("runtime"),root.path_join(sdk.trim_prefix("res://")).path_join("runtime")) \
		or DirAccess.copy_absolute(sdk.path_join("compiler/diagnostic_worker.gd.txt"),bridge.path_join("worker.gd"))!=OK \
		or DirAccess.copy_absolute(sdk.path_join("compiler/diagnostic_capture.gd.txt"),bridge.path_join("capture.txt"))!=OK:
		return {"reason":"native_mirror_setup_failed"}
	for script_path in scripts:
		if cancelled.call(): return {"reason":"cancelled"}
		var target := root.path_join(str(script_path).trim_prefix("res://"))
		if DirAccess.make_dir_recursive_absolute(target.get_base_dir())!=OK or not _write(target,scripts[script_path]):
			return {"reason":"native_mirror_write_failed"}
	if not globals.is_empty():
		var config := ConfigFile.new()
		var classes: Array[Dictionary] = []
		for name in globals:
			classes.append({"class":StringName(name),"base":&"Object","path":globals[name],"language":&"GDScript","is_tool":false,"is_abstract":false,"icon":""})
		config.set_value("","list",classes)
		if DirAccess.make_dir_recursive_absolute(root.path_join(".godot"))!=OK \
			or config.save(root.path_join(".godot/global_script_class_cache.cfg"))!=OK:
			return {"reason":"native_global_cache_setup_failed"}
	var setup_usec := Time.get_ticks_usec()-setup
	if cancelled.call(): return {"reason":"cancelled"}
	# Only the SDK-owned worker is a main script. It never starts a scene.
	var start := Time.get_ticks_usec()
	var args := PackedStringArray(["--headless","--debug","--ignore-error-breaks","--skip-breakpoints",
		"--path",root,"--log-file",bridge.path_join("engine.log"),
		"--script","res://.estragon-diagnostics/worker.gd","--",path])
	var process: Dictionary = OS.call("execute_with_pipe",OS.get_executable_path(),args,false)
	if process.is_empty(): return {"reason":"native_worker_unavailable"}
	var pid: int = process.pid
	while OS.is_process_running(pid):
		if cancelled.call() or Time.get_ticks_usec()-start>MAX_WAIT_MSEC*1000:
			OS.kill(pid)
			return {"reason":"cancelled" if cancelled.call() else "native_worker_timeout"}
		# Drain redirected output. The Logger receipt is the diagnostic authority.
		process.stdio.get_buffer(8192)
		process.stderr.get_buffer(8192)
		OS.delay_msec(8)
	var receipt: Variant = JSON.parse_string(FileAccess.get_file_as_string(root.path_join(RECEIPT.trim_prefix("res://"))))
	if not receipt is Dictionary: return {"reason":"native_worker_no_receipt"}
	receipt.mirror_usec = setup_usec
	receipt.worker_usec = Time.get_ticks_usec()-start
	return receipt

static func _write(path: String, content: String) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null: return false
	file.store_string(content)
	file.flush()
	return file.get_error()==OK

static func _copy_runtime(source: String, target: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(target)!=OK: return false
	var directory := DirAccess.open(source)
	if directory == null: return false
	for child in directory.get_directories():
		if not child.begins_with(".") and not _copy_runtime(source.path_join(child),target.path_join(child)): return false
	for child in directory.get_files():
		if child.get_extension() in ["gd","tres","svg"] and DirAccess.copy_absolute(source.path_join(child),target.path_join(child))!=OK:
			return false
	return true
