@tool
extends EditorPlugin
## Real editor Play entry points and child-game proof, autosave disabled.
var SOURCE := "res://examples/counter/Counter.gogo"

var OUTPUT := "res://examples/counter/generated/Counter.gd"
const PROOF := "res://.godot/c3-play.json"
const ZIP_PLUGIN := "res://addons/estragon/editor/plugin.cfg"
var _interface: EditorInterface
var _failed := false
var _checks := 0
var _counter: CodeEdit
var _background: CodeEdit
var _source: String
var _background_source: String
var _plugin: EditorPlugin
var _ready_proof: Dictionary = {}

func _enter_tree() -> void:
	_interface = get_editor_interface()
	_run.call_deferred()

func _check(value: bool, message: String) -> void:
	_checks += 1
	print("PACKAGE_EDITOR_CHECK ", message, ": ", value)
	if not value: _failed = true

func _wait(seconds: float = 0.1) -> void:
	await get_tree().create_timer(seconds).timeout

func _until(condition: Callable, message: String) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		if condition.call(): return true
		await get_tree().process_frame
	_check(false, message)
	return false

func _find_plugin() -> bool:
	for node in get_tree().root.find_children("*", "EditorPlugin", true, false):
		if node.get_script() != null and node.get_script().resource_path == "res://addons/estragon/editor/plugin.gd":
			_plugin = node
	return _plugin != null and _plugin.last_report.get("ok", false) and not _plugin._building and not _plugin._filesystem_busy() and not _plugin._extensions_pending

func _selected_tree(path: String) -> Tree:
	for tree in _interface.get_file_system_dock().find_children("*", "Tree", true, false):
		var selected: TreeItem = tree.get_selected()
		if selected != null and selected.get_metadata(0) is String and selected.get_metadata(0) == path:
			return tree
	return null

func _code_ready(path: String) -> bool:
	var editor := _interface.get_script_editor().get_current_editor()
	if editor == null: return false
	var code := editor.get_base_editor() as CodeEdit
	return code != null and code.text == FileAccess.get_file_as_string(path) and code.syntax_highlighter != null and code.syntax_highlighter.get_script() != null and code.syntax_highlighter.get_script().resource_path == "res://addons/estragon/editor/highlighter.gd"

func _open(path: String) -> CodeEdit:
	_interface.get_file_system_dock().navigate_to_path(path)
	if not await _until(func(): return _selected_tree(path) != null, "dock selects source"): return null
	_selected_tree(path).item_activated.emit()
	if not await _until(func(): return _code_ready(path), "Gogo editor and highlighter ready"): return null
	return _interface.get_script_editor().get_current_editor().get_base_editor() as CodeEdit

func _uid() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(OUTPUT + ".uid") if FileAccess.file_exists(OUTPUT + ".uid") else PackedByteArray()

func _proof_ready() -> bool:
	if not FileAccess.file_exists(PROOF): return false
	var parsed := JSON.new()
	# File creation precedes store_string/close; incomplete JSON is not readiness.
	if parsed.parse(FileAccess.get_file_as_string(PROOF)) != OK: return false
	if not parsed.data is Dictionary or parsed.data.is_empty(): return false
	_ready_proof = parsed.data
	return true

func _clear_proof() -> void:
	_ready_proof = {}
	if FileAccess.file_exists(PROOF): DirAccess.remove_absolute(PROOF)

func _play(mode: String) -> void:
	if mode == "project": _interface.play_main_scene()
	else: _interface.play_current_scene()

func _stop() -> void:
	_interface.stop_playing_scene()
	await _until(func(): return not _interface.is_playing_scene() and not _plugin._building and not _plugin._filesystem_busy(), "child stopped and editor filesystem idle")

func _success(mode: String, value: int) -> void:
	var scenario_started := Time.get_ticks_msec()
	_clear_proof()
	_play(mode)
	if await _until(_proof_ready, mode + " child executes current GGX"):
		var proof := _ready_proof
		_check(_interface.is_playing_scene() and proof.count==value and proof.text=="Count: %d" % value and proof.native, mode+" executes newest Gogo native layout")
	await _stop()
	print("CI_EDITOR_TIMING success_", mode, " ", (Time.get_ticks_msec() - scenario_started) / 1000.0)

func _blocked(mode: String, diagnostic: String) -> void:
	var scenario_started := Time.get_ticks_msec()
	_clear_proof()
	var previous := FileAccess.get_file_as_bytes(OUTPUT)
	var map := FileAccess.get_file_as_bytes(OUTPUT + ".map.json")
	var timestamp := FileAccess.get_modified_time(OUTPUT)
	var uid := _uid()
	var cached = load(OUTPUT)
	var cached_source: String = cached.source_code
	_play(mode)
	await _wait(0.8)
	_check(not _interface.is_playing_scene() and not FileAccess.file_exists(PROOF), mode + " blocks stale child execution: " + diagnostic)
	_check(not _plugin.last_report.ok and diagnostic in str(_plugin.last_report.diagnostics), mode + " reports useful failure: " + diagnostic)
	_check(FileAccess.get_file_as_bytes(OUTPUT) == previous and FileAccess.get_file_as_bytes(OUTPUT + ".map.json") == map and FileAccess.get_modified_time(OUTPUT) == timestamp and _uid() == uid, "failed Play preserves generated code/map/UID/timestamp")
	_check(load(OUTPUT) == cached and cached.source_code == cached_source, "failed Play preserves Script identity/source")

	print("CI_EDITOR_TIMING rejected_", mode, " ", (Time.get_ticks_msec() - scenario_started) / 1000.0)

func _run() -> void:
	if OS.get_environment("ESTRAGON_ZIP_CONSUMER") == "1":
		await _zip_run()
		_finish()
		return
	if not await _until(_find_plugin,"native addon startup"):
		_finish()
		return
	# Let queued editor settings/layout notifications settle after extension registration.
	await get_tree().process_frame
	await get_tree().process_frame
	_interface.get_editor_settings().set_setting("run/auto_save/save_before_running",false)
	_interface.get_editor_settings().set_setting("text_editor/behavior/files/autosave_interval_secs",0)
	_counter = await _open(SOURCE)
	_check(_counter!=null,"real native Gogo CodeEdit")
	if _counter==null:
		_finish()
		return
	_check(_counter.syntax_highlighter != null and _counter.syntax_highlighter.get_script().resource_path == "res://addons/estragon/editor/highlighter.gd","real Gogo tab associated with native highlighter")
	_source = FileAccess.get_file_as_string(SOURCE)
	_interface.open_scene_from_path("res://examples/counter/Counter.tscn")
	await _until(func(): return _interface.get_edited_scene_root() != null and _interface.get_edited_scene_root().scene_file_path == "res://examples/counter/Counter.tscn" and not _plugin._filesystem_busy(), "requested scene ready")
	for mode in ["project","current"]:
		_counter.text = _source.replace("var count: int = 0","var count: int = 7")
		await _success(mode,7)
		_check(FileAccess.get_file_as_string(SOURCE)==_counter.text,"normal Play saves latest native Counter")
		_counter.text = _source.replace("<Button name=","<Gradient name=")
		await _blocked(mode,"Counter.gogo:")
		_counter.text = _source.replace("pressed={increment}","pressed={missing_handler}")
		await _blocked(mode,"Counter.gogo:")
		_counter.text = _source.replace("height={8.0}", 'height={"wrong type"}')
		await _blocked(mode,"Counter.gogo:")
		_counter.text = _source.replace("build_view() -> Element","build_view() -> Node")
		await _blocked(mode,"eager Node-returning GGX is unsupported")
		_counter.text = _source
		await _success(mode,0)
		var moved := SOURCE+".backup"
		DirAccess.rename_absolute(SOURCE,moved)
		DirAccess.make_dir_absolute(SOURCE)
		_counter.text = _source.replace("var count: int = 0","var count: int = 99")
		await _blocked(mode,"Counter.gogo:")
		DirAccess.remove_absolute(SOURCE)
		DirAccess.rename_absolute(moved,SOURCE)
		_counter.text = _source
		await _success(mode,0)
	_finish()

func _menu_item(root: Node, label: String, neighbor := "") -> Dictionary:
	for popup in root.find_children("*", "PopupMenu", true, false):
		var item := -1
		var other := neighbor.is_empty()
		for index in range(popup.item_count):
			if popup.get_item_text(index).trim_suffix("…").trim_suffix("...") == label:
				item = index
			if popup.get_item_text(index) == neighbor:
				other = true
		if other and item >= 0:
			return {"menu": popup, "id": popup.get_item_id(item)}
	return {}

func _zip_plugin_row() -> Dictionary:
	for tree in get_tree().root.find_children("*", "Tree", true, false):
		var root: TreeItem = tree.get_root()
		if root == null: continue
		for item in root.get_children():
			var path_found := false
			var version_found := false
			var status := -1
			for column in range(tree.columns):
				if item.get_metadata(column) == ZIP_PLUGIN and item.get_text(column) == "Estragon":
					path_found = true
				if item.get_text(column) == OS.get_environment("ESTRAGON_EXPECTED_PACKAGE_VERSION"):
					version_found = true
				if item.get_cell_mode(column) == TreeItem.CELL_MODE_CHECK and item.is_editable(column):
					status = column
			if path_found and version_found and status >= 0:
				return {"row": item, "status": status}
	return {}

func _zip_proof(step: String) -> bool:
	var file := "res://.godot/zip-" + step
	return FileAccess.file_exists(file) and FileAccess.get_file_as_string(file) == "ok"

func _zip_reload_clean_source() -> void:
	var scripts := _interface.get_script_editor()
	scripts.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _wait()
	# On 4.0 the native editor can prompt when the pre-Play FileAccess save
	# changed the timestamp. The generated Counter may also need reloading.
	for dialog in scripts.find_children("*", "ConfirmationDialog", true, false):
		if not dialog.visible or dialog.get_ok_button().text != "Reload": continue
		for tree in dialog.find_children("*", "Tree", true, false):
			var root: TreeItem = tree.get_root()
			if root == null: continue
			var names: Array[String] = []
			for file in root.get_children():
				names.append(file.get_text(0))
			if SOURCE.get_file() in names and names.all(func(name): return name in [SOURCE.get_file(), OUTPUT.get_file()]):
				dialog.get_ok_button().pressed.emit()
				_check(true, "stock Reload refreshes the clean Counter after pre-Play save")
				return

func _zip_play(mode: String) -> void:
	for step in ["clicked", "live"]:
		var file: String = "res://.godot/zip-" + step
		if FileAccess.file_exists(file):
			_check(DirAccess.remove_absolute(file) == OK, "clear previous " + step + " proof")
	var authored := _source + "\n# ZIP unsaved " + mode + " Play proof\n"
	_counter.text = authored
	_play(mode)
	if not await _until(func(): return _zip_proof("clicked") and "connected" in _plugin._live_view.status, mode + " Play launches child with pointer input and Live View"):
		await _stop()
		return
	_check(FileAccess.get_file_as_string(SOURCE) == authored, mode + " Play saves the current Gogo buffer")
	if not await _until(func(): return not _plugin._filesystem_busy() and not _plugin._rescan_pending and _plugin._timer.is_stopped(), "editor settles before stock Save"):
		await _stop()
		return
	await _zip_reload_clean_source()
	_plugin._scene_components.open_source(SOURCE)
	if not await _until(func(): return _code_ready(SOURCE) and _counter.is_visible_in_tree(), "authored Counter tab is active during Play"):
		await _stop()
		return
	var updated := authored.replace("Estragon native Gogo Counter", "Estragon ZIP Live View")
	_counter.text = updated
	var save := _menu_item(_interface.get_script_editor(), "Save", "Save All")
	_check(not save.is_empty(), "stock Script File Save action")
	if not save.is_empty():
		save.menu.id_pressed.emit(save.id)
		if await _until(func(): return _counter.text.contains("Estragon ZIP Live View") and FileAccess.get_file_as_string(SOURCE) == _counter.text, "stock Save writes the authored Gogo edit"):
			if await _until(func(): return _zip_proof("live"), mode + " child renders saved title and retains count and Nodes"):
				_check(_interface.is_playing_scene() and FileAccess.get_file_as_string(OUTPUT).contains("Estragon ZIP Live View"), "saved Gogo edit reaches code and the running game")
	await _stop()

func _zip_run() -> void:
	var settings := _menu_item(_interface.get_base_control(), "Project Settings")
	_check(not settings.is_empty(), "stock Project Settings menu")
	if settings.is_empty(): return
	settings.menu.id_pressed.emit(settings.id)
	if not await _until(func(): return not _zip_plugin_row().is_empty(), "stock Plugins panel discovers the ZIP addon and release version"): return
	var entry := _zip_plugin_row()
	var row: TreeItem = entry.row
	_check(not row.is_checked(entry.status), "standard plugin path is discovered before activation")
	var settings_window := row.get_tree().get_window()
	if settings_window != get_tree().root:
		settings_window.hide()
	_interface.set_plugin_enabled(ZIP_PLUGIN, true)
	if not await _until(_find_plugin, "discovered addon activates and compiles cold source"): return
	_check(FileAccess.file_exists(OUTPUT) and FileAccess.file_exists(OUTPUT + ".map.json"), "cold plugin activation generates code and source map")
	var filesystem := _interface.get_resource_filesystem()
	if not await _until(func(): return not filesystem.is_scanning() and filesystem.get_file_type(SOURCE) == "TextFile", "cold plugin activation indexes authored Gogo as TextFile"): return
	_check(true, "cold plugin activation indexes authored Gogo as TextFile")
	_plugin._scene_components.open_source(SOURCE)
	if not await _until(func(): return _code_ready(SOURCE), "installed addon opens authored Gogo in the native editor"): return
	_counter = _interface.get_script_editor().get_current_editor().get_base_editor() as CodeEdit
	_check(_counter != null, "authored Gogo tab has matching source and native highlighter")
	_source = FileAccess.get_file_as_string(SOURCE)
	var scene := "res://examples/counter/Counter.tscn"
	var restored := DirAccess.rename_absolute(scene + ".pending", scene) == OK
	_check(restored, "Counter scene becomes available after cold compilation")
	if not restored: return
	ProjectSettings.set_setting("application/run/main_scene", scene)
	_check(ProjectSettings.save() == OK, "restored Counter is configured as the main scene")
	# The runner restored a fixture file outside the editor. Index that scene
	# only after proving that the installed plugin indexed Gogo by itself.
	await _wait()
	filesystem.scan()
	if not await _until(func(): return _find_plugin() and filesystem.get_file_type(scene) == "PackedScene", "restored Counter scene is indexed"): return
	_interface.open_scene_from_path(scene)
	if not await _until(func(): return _interface.get_edited_scene_root() != null and _interface.get_edited_scene_root().scene_file_path == scene and not _plugin._filesystem_busy(), "restored Counter opens as the current scene"): return
	_interface.get_editor_settings().set_setting("run/auto_save/save_before_running", false)
	_interface.get_editor_settings().set_setting("text_editor/behavior/files/autosave_interval_secs", 0)
	await _zip_play("current")
	if not _failed: await _zip_play("project")

func _finish() -> void:
	print("PACKAGE_EDITOR_ASSERTIONS ",_checks)
	if not _failed: print("PACKAGE_EDITOR_OK")
	get_tree().quit(1 if _failed else 0)
