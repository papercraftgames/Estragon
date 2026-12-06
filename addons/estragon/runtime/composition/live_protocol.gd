@tool
extends RefCounted
## Wire values shared by the native stager and receiver.
const VERSION := 1
const DIRECTORY := "res://.godot/estragon/live/"
const MAX_ARTIFACT := 4194304
const MAX_MESSAGE := 262144
const MAX_MODULES := 128
const MAX_FAMILIES := 1024
const LOCAL_ENV := "ESTRAGON_STANDALONE_LIVE_VIEW"

static func capabilities() -> Dictionary:
	return {"protocol": VERSION, "local_debug": OS.has_feature("editor") and OS.is_debug_build(),
		"max_message_bytes": MAX_MESSAGE, "max_artifact_bytes": MAX_ARTIFACT}

static func project() -> String:
	return ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")

static func launch_value(token: String) -> String:
	return "%s:%s" % [token, project()] if token_valid(token) else ""

static func token_valid(value: String) -> bool:
	return _digest_valid(value)

static func _digest_valid(value: Variant) -> bool:
	if not value is String or value.length() != 64:
		return false
	for character in value:
		if not character in "0123456789abcdef":
			return false
	return true

static func session_directory(token: String) -> String:
	return DIRECTORY + token.sha256_text()

static func artifact(token: String, revision: int, module: String) -> String:
	return session_directory(token).path_join(str(revision) + "-" + module.sha256_text() + ".gd")

static func safe_path(path: String) -> bool:
	# Native export packs include runtime resources without the compiler.
	var root := project()
	var current := ProjectSettings.globalize_path(path).simplify_path()
	if not current.begins_with(root + "/"):
		return false
	while current != root:
		var directory := DirAccess.open(current.get_base_dir())
		if directory != null and directory.has_method("is_link") and directory.call("is_link", current.get_file()):
			return false
		current = current.get_base_dir()
	return true

static func _relative(path: Variant) -> bool:
	if not path is String or path.is_empty() or path.length() > 1024 or path.is_absolute_path() \
			or ":" in path or "\\" in path or path.simplify_path() != path:
		return false
	for part in path.split("/"):
		if part.is_empty() or part.begins_with("."):
			return false
		for character in part:
			if character.unicode_at(0) < 32:
				return false
	return true

static func module_valid(path: Variant) -> bool:
	return _relative(path) and path.ends_with(".gd") and path.get_base_dir().get_file() == "generated"

static func _authored_path(module: String) -> String:
	return module.get_base_dir().get_base_dir().path_join(module.get_file().get_basename() + ".gogo")

static func _family_valid(family: Variant) -> bool:
	if not family is String or family.length() > 1200:
		return false
	var parts: PackedStringArray = family.split("::")
	if parts.size() != 2 or not _relative(parts[0]) or not parts[0].ends_with(".gogo"):
		return false
	var method := parts[1]
	return method.is_valid_identifier() or RegEx.create_from_string("^[\\p{L}_][\\p{L}\\p{N}\\p{M}_]*\\z").search(method) != null

static func valid_payload(modules: Dictionary, removed: Array) -> bool:
	if modules.size() > MAX_MODULES or removed.size() > MAX_FAMILIES:
		return false
	var families := {}
	var bytes := 0
	for family in removed:
		if not _family_valid(family) or families.has(family):
			return false
		families[family] = true
		bytes += family.to_utf8_buffer().size()
	for module in modules:
		if not module_valid(module):
			return false
		var entry = modules[module]
		if not entry is Dictionary or entry.size() != 4 or not _digest_valid(entry.get("digest")) \
				or not _digest_valid(entry.get("receiver")) or not entry.get("dependencies") is Dictionary \
				or not entry.get("methods") is Dictionary or entry.methods.is_empty() \
				or entry.dependencies.size() > MAX_MODULES or entry.methods.size() > MAX_FAMILIES:
			return false
		bytes += module.to_utf8_buffer().size() + 128
		for dependency in entry.dependencies:
			if not module_valid(dependency) or not _digest_valid(entry.dependencies[dependency]):
				return false
			bytes += dependency.to_utf8_buffer().size() + 64
		var source := _authored_path(module)
		for family in entry.methods:
			if not _family_valid(family) or families.has(family) or not family.begins_with(source + "::") \
					or entry.methods[family] != "_live_" + family.get_slice("::", 1):
				return false
			families[family] = true
			bytes += family.to_utf8_buffer().size() + str(entry.methods[family]).to_utf8_buffer().size()
		if families.size() > MAX_FAMILIES or bytes > MAX_MESSAGE:
			return false
	# Structural limits above bound serialization cost, including hostile input.
	return var_to_bytes([modules, removed]).size() <= MAX_MESSAGE

static func valid_result(result: Dictionary) -> bool:
	if result.size() > 16 or not result.get("rejected") is int:
		return false
	for key in ["hosts", "renders", "writes", "created", "freed", "touched", "native_load_us", "render_commit_us", "rejected"]:
		if result.has(key) and (not result[key] is int or result[key] < 0):
			return false
	if result.get("rejected") > 1 or result.has("post_commit") and (not result.post_commit is bool \
			or result.post_commit and result.rejected != 1):
		return false
	var reason = result.get("reason", "")
	if not reason is String or reason.length() > 8192 or result.rejected == 1 and reason.is_empty():
		return false
	var deferred = result.get("deferred", {})
	var families = result.get("families", [])
	if not deferred is Dictionary or not families is Array or deferred.size() > MAX_FAMILIES or families.size() > MAX_FAMILIES:
		return false
	for family in families:
		if not _family_valid(family):
			return false
	for family in deferred:
		if not _family_valid(family) or not deferred[family] is String or deferred[family].length() > 8192:
			return false
	# Only known keys cross the acknowledgement boundary.
	for key in result:
		if key not in ["hosts", "renders", "writes", "created", "freed", "touched", "native_load_us",
				"render_commit_us", "rejected", "post_commit", "reason", "deferred", "families"]:
			return false
	return var_to_bytes(result).size() <= MAX_MESSAGE
