@tool
extends RefCounted
## Explicit Godot semantic validation, separate from deterministic source emission.
## Uses native Logger only for the synchronous reload window; never spawns tools.
const Model = preload("model.gd")
const Compiler = preload("compiler.gd")

class Validation extends RefCounted:
	var generated_script: GDScript
	var diagnostics: Array[Model.Diagnostic] = []
	var ok: bool:
		get: return generated_script != null and diagnostics.is_empty()

# This source is text so old editors never parse unsupported native base/types.
# It contains only the bundled logger adapter, never authored application code.
static func _capture(path: String) -> Object:
	if not ClassDB.class_exists("Logger") or not ClassDB.class_exists("ScriptBacktrace"):
		return null
	if not OS.has_method("add_logger") or not OS.has_method("remove_logger"):
		return null
	var factory := GDScript.new()
	factory.source_code = FileAccess.get_file_as_string((Compiler as Script).resource_path.get_base_dir().path_join("diagnostic_capture.gd.txt"))
	if factory.reload() != OK: return null # Native errors remain visible.
	var logger = factory.new()
	logger.path = path
	return logger

static func supports_isolated_path() -> bool:
	return GDScript.new().has_method("set_path_cache")

static func validate(compilation: Compiler.Compilation, generated_path: String = "res://Generated.gd") -> Validation:
	var result := Validation.new()
	if not compilation.ok:
		result.diagnostics.assign(compilation.diagnostics)
		return result
	var script := GDScript.new()
	if not supports_isolated_path():
		var diagnostic := Model.Diagnostic.new()
		diagnostic.source_name = compilation.source_map.source.name
		diagnostic.span = compilation.source_map.source.span(0)
		diagnostic.message = "Isolated script-path preflight is unavailable on this Godot; no executable was returned or cached script modified. Builds require transactional native publication validation."
		result.diagnostics.append(diagnostic)
		return result
	# Resource's cache-only setter avoids ownership transfer. On 4.4/4.5 the
	# same-path ordinary setter also establishes GDScript's internal parser path.
	# Resource returns before touching cache ownership because paths already match.
	script.call("set_path_cache", generated_path)
	script.resource_path = generated_path
	return reload_script(compilation, script)

## Explicit editor publication step; callers retain Resource identity and state.
## validate() above remains isolated from the application's resource cache.
static func reload_script(compilation: Compiler.Compilation, script: GDScript, keep_state: bool = false) -> Validation:
	var result := Validation.new()
	if not compilation.ok:
		result.diagnostics.assign(compilation.diagnostics)
		return result
	script.source_code = compilation.code
	var logger = _capture(script.resource_path)
	if logger != null: OS.call("add_logger", logger)
	var error := script.reload(keep_state)
	var messages: Array = []
	if logger != null:
		OS.call("remove_logger", logger)
		messages = logger.snapshot()
	for message in messages:
		result.diagnostics.append(_native_diagnostic(compilation,message,script.resource_path))
	if error != OK and result.diagnostics.is_empty():
		var diagnostic := Model.Diagnostic.new()
		diagnostic.source_name = compilation.source_map.source.name
		diagnostic.span = compilation.source_map.source.span(0)
		diagnostic.message = "Godot rejected generated GDScript (%s); exact authored location unavailable here, inspect native engine diagnostics" % error_string(error)
		result.diagnostics.append(diagnostic)
	if error == OK and result.diagnostics.is_empty(): result.generated_script = script
	return result

static func _native_diagnostic(compilation: Compiler.Compilation, message: Dictionary, path: String) -> Model.Diagnostic:
	var map := compilation.source_map
	var diagnostic := Model.Diagnostic.new()
	diagnostic.source_name = map.source.name
	diagnostic.origin = "native"
	diagnostic.native = {"path":path,"line":message.line,"message":message.message,"precision":"line",
		"severity":message.get("severity","error"),"code":message.get("code","")}
	diagnostic.message = message.message
	diagnostic.span = map.original_line_span(message.line,not message.get("allow_unknown",false))
	var raw: String = message.message.trim_prefix("Parse Error: ")
	var parts := raw.split('"',true,2)
	if parts.size() == 3 and parts[1].ends_with("()"):
		var factory: Dictionary = map.factories.get(parts[1].trim_suffix("()"),{})
		if not factory.is_empty():
			if parts[0] in ["Too few arguments for ","Too many arguments for "]:
				diagnostic.span = null if message.get("allow_unknown",false) else factory.span
				diagnostic.message = "Internal Gogo compiler error in generated GGX factory: " + message.message
			elif parts[0] == "Invalid argument for " and parts[2].begins_with(" function: argument "):
				var detail := parts[2].trim_prefix(" function: argument ")
				var ordinal := detail.get_slice(" ",0)
				var index := int(ordinal) - 1
				if ordinal.is_valid_int() and index >= 0 and index < factory.arguments.size() and factory.arguments[index] != null:
					var argument: Dictionary = factory.arguments[index]
					diagnostic.span = argument.span
					diagnostic.native.precision = "range"
					var label: String = "GGX property or signal '%s'" % argument.property if not argument.property.is_empty() else "GGX expression"
					diagnostic.message = label + " " + detail.trim_prefix(ordinal + " ")
					var types := detail.split('"',true)
					if types.size()==5 and types[0].ends_with(" should be ") and types[2]==" but is ":
						diagnostic.native.expected_type = types[1]
						diagnostic.native.actual_type = types[3]
	if diagnostic.span == null and not message.get("allow_unknown",false):
		diagnostic.span = map.source.span(0)
		diagnostic.message += " (authored location unavailable)"
	return diagnostic
