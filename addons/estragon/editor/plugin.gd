@tool
extends EditorPlugin
const Profile = preload("profile.tres")
## Native ScriptEditor authoring and direct Godot compilation before every Play.

const BufferGuard = preload("buffer_guard.gd")
const BuildService = preload("build_service.gd")
var _background=preload("background_changes.gd").new()
var _dependency_tokens: Dictionary = {}
const HighlighterAssociation = preload("highlighter_association.gd")
const Highlighter = preload("highlighter.gd")
const Services = preload("language_services.gd")
const Navigation = preload("navigation.gd")
const NewScript = preload("new_script.gd")
const SceneComponents = preload("scene_components.gd")
const LiveView = preload("live_view.gd")
var _live_view: LiveView
var _warm_compiler: Dictionary = {}
var _scheduled_at := 0
var _live_status: Label
var _gogo_panel: VBoxContainer
var _waiting_saved_build := false
var _scene_components: RefCounted
var _services: Node
var _navigation: RefCounted
var _new_script: RefCounted
var _creation_menu: RefCounted
const TEXT_EXTENSIONS_SETTING := "docks/filesystem/textfile_extensions"

var _highlighter: EditorSyntaxHighlighter
var _interface: EditorInterface
var _highlighter_association: RefCounted
var _timer: Timer
var _diagnostics: RichTextLabel
var _building: bool = false
var _active: bool = false
var _extensions_pending: bool = true
var _rescan_pending: bool = false
var _play_save_failed: bool = false
const GeneratedEditors = preload("generated_editors.gd")
var _generated_editors: RefCounted
var last_report: Dictionary = {}
var build_count: int = 0


func _enter_tree() -> void:
	if _active: return
	_interface = get_editor_interface()
	_active = true
	_extensions_pending = true
	var settings := _interface.get_editor_settings()
	if settings.has_setting(TEXT_EXTENSIONS_SETTING):
		var existing := str(settings.get_setting(TEXT_EXTENSIONS_SETTING))
		var registered := false
		for extension in existing.split(","):
			if extension == "gogo":
				registered = true
		if not registered:
			settings.set_setting(TEXT_EXTENSIONS_SETTING, existing + ("," if not existing.is_empty() else "") + "gogo")
			_rescan_pending = true
	_highlighter = Highlighter.new(settings)
	_interface.get_script_editor().register_syntax_highlighter(_highlighter)
	_highlighter_association = HighlighterAssociation.new()
	_navigation = Navigation.new(_interface)
	_generated_editors = GeneratedEditors.new(self,_navigation,_highlighter_association)
	_highlighter_association.associated.connect(_reconcile_buffer)
	_highlighter_association.associated.connect(_generated_editors.attach)
	_services = Services.new(_interface,_navigation)
	add_child(_services)
	_services.diagnostics_changed.connect(_typing_report)
	_services.format_finished.connect(_format_report)
	_highlighter_association.associated.connect(_services.attach)
	_highlighter_association.start(_interface)
	_new_script = NewScript.new(_interface,_navigation)
	_new_script.start(self)
	_scene_components = SceneComponents.new(self,_navigation)
	_scene_components.start()
	_services.source_edited.connect(_scene_components.suspend_source)
	add_tool_menu_item("Attach/Change Gogo Component…",_scene_components.attach_selected)
	add_tool_menu_item("Add Gogo Component…",_scene_components.add_selected)
	add_tool_menu_item("New Gogo Component (2D)…",_new_script.show_dialog.bind("",false))
	add_tool_menu_item("New Gogo Component (3D)…",_new_script.show_dialog.bind("",true))
	# Never parse a script extending a newer native class on Godot 4.0.
	if has_method("add_context_menu_plugin") and has_method("remove_context_menu_plugin") and ClassDB.class_exists("EditorContextMenuPlugin") and "CONTEXT_SLOT_FILESYSTEM_CREATE" in ClassDB.class_get_integer_constant_list("EditorContextMenuPlugin"):
		var adapter := GDScript.new()
		adapter.source_code = FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir().path_join("creation_menu.gd.txt"))
		if adapter.reload() == OK:
			_creation_menu = adapter.new()
			_creation_menu.create = _new_script.show_dialog
			call("add_context_menu_plugin",3,_creation_menu) # CONTEXT_SLOT_FILESYSTEM_CREATE
	add_tool_menu_item("Add Missing Gogo Imports",_services.add_missing_imports)
	add_tool_menu_item("Format Gogo / Auto Indent",_services.format_current)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = 0.12
	_timer.timeout.connect(_compile_saved)
	add_child(_timer)
	var live_timer := Timer.new()
	live_timer.one_shot = true
	add_child(live_timer)
	_live_view = LiveView.new()
	_live_view.configure(_interface,live_timer)
	add_debugger_plugin(_live_view)
	add_tool_menu_item("Toggle Gogo Live View",_toggle_live_view)
	_gogo_panel = VBoxContainer.new()
	_live_status = Label.new()
	_live_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live_status.hide()
	_gogo_panel.add_child(_live_status)
	_live_view.status_changed.connect(_live_view_status)
	_diagnostics = RichTextLabel.new()
	_diagnostics.name = "EstragonDiagnostics"
	_diagnostics.custom_minimum_size = Vector2(0, 120)
	_diagnostics.selection_enabled = true
	_diagnostics.bbcode_enabled = true
	_diagnostics.meta_clicked.connect(_diagnostic_clicked)
	_diagnostics.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gogo_panel.add_child(_diagnostics)
	add_control_to_bottom_panel(_gogo_panel, "Gogo")
	_interface.get_resource_filesystem().filesystem_changed.connect(_filesystem_changed)
	_interface.get_resource_filesystem().sources_changed.connect(_sources_changed)
	scene_changed.connect(_scene_context_changed)
	resource_saved.connect(_resource_saved)
	_interface.get_script_editor().editor_script_changed.connect(_script_changed)
	# Native GGX with explicit imports can build before the editor restores
	# scenes. Waiting for a specific framework class races missing generated
	# scripts on cold 4.0 projects and couples plain-Node Gogo to the UI runtime.
	_compile()
	if last_report.is_empty() or not _apply_extension_setting() or _rescan_pending: _schedule()


func _filesystem_busy() -> bool:
	var filesystem := _interface.get_resource_filesystem()
	if filesystem.is_scanning(): return true
	# Older editors expose scanning but not a separate import-status query.
	return filesystem.has_method("is_importing") and filesystem.call("is_importing")


func _apply_extension_setting() -> bool:
	if not _extensions_pending: return true
	if _filesystem_busy(): return false
	var settings := _interface.get_editor_settings()
	if settings.has_method("mark_setting_changed"):
		settings.call("mark_setting_changed", TEXT_EXTENSIONS_SETTING)
	# set_setting alone does not update EditorNode's cached text extensions.
	# Use the public notification consumed by Godot's own settings UI.
	get_tree().root.propagate_notification(EditorSettings.NOTIFICATION_EDITOR_SETTINGS_CHANGED)
	_extensions_pending = false
	return true


func _schedule() -> void:
	if Profile.is_enabled(): Profile.add("plugin.schedule")
	if _active and not _building and not _play_save_failed:
		if _timer.is_stopped(): _scheduled_at = Time.get_ticks_usec()
		_timer.start()


func _script_changed(script: Script) -> void:
	var scripts := _interface.get_script_editor()
	if script == null or scripts.get_current_script() != script: return
	var editor := scripts.get_current_editor()
	if editor == null: return
	_generated_editors.prepare()


func _refresh_generated_editors() -> void:
	_generated_editors.refresh()

func _filesystem_changed() -> void:
	if Profile.is_enabled(): Profile.add("plugin.filesystem_changed")
	if _services != null: _services.diagnostics_disk_changed()
	_schedule()


func _scene_context_changed(_root: Node) -> void:
	if _services != null: _services.invalidate()


func _sources_changed(_changed: bool) -> void:
	if Profile.is_enabled(): Profile.add("plugin.sources_changed."+str(_changed))
	_schedule()


func _resource_saved(resource: Resource) -> void:
	if resource.resource_path.ends_with(".gogo"):
		_play_save_failed = false
		_schedule()


func _save_external_data() -> void:
	if Profile.is_enabled(): Profile.add("plugin.save_external_data")
	_schedule()


func _reconcile_buffer(editor: ScriptEditorBase, code: TextEdit, path: String) -> void:
	BufferGuard.reconcile(editor,code,path)

func _compile_saved() -> void:
	if _active and not _play_save_failed:
		if _live_view.waiting_for_game():
			_waiting_saved_build = true
			return
		if _filesystem_busy() or not _apply_extension_setting():
			_schedule()
			return
		_timer.stop()
		if _rescan_pending:
			_flush_rescan()
			_schedule()
			return
		var changes: Dictionary = _background.poll()
		if not changes.changed: return
		for editor in _interface.get_script_editor().get_open_script_editors():
			var code := editor.get_base_editor() as TextEdit
			if code!=null:
				var path: String = _highlighter_association._path(editor,code,false)
				if path in changes.inputs: BufferGuard.reconcile(editor,code,path)
		_services.invalidate_paths(changes.inputs,changes.inventory)
		_compile(changes.snapshot)


func _build() -> bool:
	_live_view.stop()
	_live_view.preparing = true
	var built := _build_sources()
	_live_view.preparing = false
	if not built: return false
	var problem: String = _scene_components.validate_scenes()
	if problem.is_empty():
		_live_view.launch(last_report)
		return true
	last_report.ok = false
	last_report.diagnostics.append(problem)
	_show_report()
	return false

func _build_sources() -> bool:
	if not _active or _building:
		return false
	_timer.stop()
	if not _generated_editors.prepare(): return _generated_failure()
	var saved := BufferGuard.save_and_verify(_interface.get_script_editor(), _highlighter_association._path.bind(false))
	_timer.stop()
	_play_save_failed = not saved.ok
	if not saved.ok:
		last_report = {"ok": false, "changed": [], "outputs": [], "diagnostics": saved.diagnostics}
		_scene_components.refresh(last_report)
		_show_report()
		return false
	return _compile()


func _generated_failure() -> bool:
	last_report = {"ok":false,"outputs":[],"changed":[],"diagnostics":[_generated_editors.problem]}
	_show_report()
	return false

func _compile(snapshot: Dictionary = {}) -> bool:
	if not Profile.is_enabled(): return _compile_profiled(snapshot)
	var start := Time.get_ticks_usec()
	var result: bool = _compile_profiled(snapshot)
	Profile.elapsed("plugin.build",start)
	return result
func _compile_profiled(snapshot: Dictionary) -> bool:
	if not _active or _building: return false
	if not _generated_editors.prepare(): return _generated_failure()
	_building = true
	build_count += 1
	var started := Time.get_ticks_usec()
	var before: Dictionary = _background.begin(snapshot)
	var snapshotted := Time.get_ticks_usec()
	last_report = BuildService.run_build("res://",_background.retired(before),_dependency_tokens,_live_view.wants_metadata(),before,_warm_compiler,not snapshot.is_empty())
	if last_report.has("timing"):
		last_report.timing.background_snapshot_us = snapshotted-started
		if not snapshot.is_empty(): last_report.timing.event_to_build_us = started-_scheduled_at
	_background.accept(before,last_report)
	var refresh_start := Time.get_ticks_usec() if Profile.is_enabled() else 0
	_scene_components.refresh(last_report)
	if Profile.is_enabled(): Profile.elapsed("plugin.scene_refresh",refresh_start)
	_show_report()
	if last_report.ok:
		refresh_start = Time.get_ticks_usec() if Profile.is_enabled() else 0
		_refresh_generated_editors()
		if Profile.is_enabled(): Profile.elapsed("plugin.generated_refresh",refresh_start)
	for entry in _services.entries.values():
		var code = entry.code.get_ref()
		if code != null and code.get_version() != code.get_saved_version(): _scene_components.suspend_source(entry.path)
	# Refresh paths without reimporting authored source. The child game's fresh
	# process reads these exact bytes; editor resources are synchronized as well.
	_rescan_pending = _rescan_pending or not last_report.get("changed", []).is_empty()
	_flush_rescan()
	_building = false
	return last_report.ok

func _flush_rescan() -> void:
	# The first scan after registering Gogo must run after the editor has
	# processed the extension setting, even if the cold build emitted no files.
	if not _rescan_pending or _extensions_pending or _filesystem_busy(): return
	_rescan_pending = false
	if Profile.is_enabled(): Profile.add("plugin.filesystem_scan")
	var filesystem := _interface.get_resource_filesystem()
	filesystem.scan()
	# 4.0 can report idle while the previous scan thread is still waiting
	# for the editor to join it. Its scan() silently rejects a new request then.
	if Engine.get_version_info().minor == 0 and not filesystem.is_scanning():
		_rescan_pending = true
		_schedule()


func _typing_report(records: Array, phase: String) -> void:
	if not _active or _building: return
	_diagnostics.clear()
	_diagnostics.add_text(phase+"\n")
	for record in records: _diagnostic_link(record)
func _diagnostic_link(record: Dictionary) -> void:
	_diagnostics.push_meta(record)
	_diagnostics.add_text("%s:%d:%d: %s\n" % [record.source,record.line,record.column,record.message])
	_diagnostics.pop()
func _diagnostic_clicked(record: Variant) -> void:
	if record is Dictionary: _services.navigate(record)
func _show_report() -> void:
	if _live_view!=null: _live_view.accept(last_report)
	_services.report_build(last_report)
	_diagnostics.text = "Gogo build succeeded." if last_report.ok else "\n\n".join(PackedStringArray(last_report.diagnostics))
	if not last_report.get("source_diagnostics",[]).is_empty():
		_diagnostics.clear()
		for record in last_report.source_diagnostics: _diagnostic_link(record)
	if not last_report.ok:
		make_bottom_panel_item_visible(_gogo_panel)
		push_warning("Estragon: Gogo compilation failed; Play blocked.\n" + _diagnostics.text)


func _live_view_status(message: String) -> void:
	_live_status.text = message
	_live_status.visible = not message.is_empty()
	if _waiting_saved_build and not _live_view.waiting_for_game():
		_waiting_saved_build = false
		_schedule()
	if "restart required" in message or "unavailable" in message or "could not guard" in message:
		make_bottom_panel_item_visible(_gogo_panel)

func _toggle_live_view() -> void:
	_live_view.set_enabled(not _live_view.enabled)
	make_bottom_panel_item_visible(_gogo_panel)

func _exit_tree() -> void:
	_active = false
	if _live_view!=null:
		_live_view.stop()
		remove_debugger_plugin(_live_view)
		_live_view = null
	remove_tool_menu_item("Toggle Gogo Live View")
	if scene_changed.is_connected(_scene_context_changed): scene_changed.disconnect(_scene_context_changed)
	remove_tool_menu_item("Attach/Change Gogo Component…")
	remove_tool_menu_item("Add Gogo Component…")
	if _scene_components != null: _scene_components.stop(); _scene_components = null
	remove_tool_menu_item("New Gogo Component (2D)…")
	remove_tool_menu_item("New Gogo Component (3D)…")
	if _creation_menu != null:
		call("remove_context_menu_plugin",_creation_menu)
		_creation_menu.create = Callable()
		_creation_menu = null
	remove_tool_menu_item("Add Missing Gogo Imports")
	remove_tool_menu_item("Format Gogo / Auto Indent")
	if _generated_editors != null:
		_highlighter_association.associated.disconnect(_generated_editors.attach)
		_generated_editors.stop()
		_generated_editors = null
	if _navigation != null: _navigation.stop()
	if _new_script != null: _new_script.stop(); _new_script = null
	if _services != null: _services.stop(); _services.free(); _services = null
	_navigation = null
	_building = false
	_rescan_pending = false
	_play_save_failed = false
	if is_instance_valid(_interface):
		var filesystem := _interface.get_resource_filesystem()
		if filesystem.filesystem_changed.is_connected(_filesystem_changed):
			filesystem.filesystem_changed.disconnect(_filesystem_changed)
		if filesystem.sources_changed.is_connected(_sources_changed):
			filesystem.sources_changed.disconnect(_sources_changed)
	if is_instance_valid(_interface):
		var scripts := _interface.get_script_editor()
		if scripts.editor_script_changed.is_connected(_script_changed):
			scripts.editor_script_changed.disconnect(_script_changed)
	if resource_saved.is_connected(_resource_saved):
		resource_saved.disconnect(_resource_saved)
	if _timer != null:
		_timer.stop()
		_timer.free()
		_timer = null
	if _highlighter_association != null:
		_highlighter_association.stop()
		_highlighter_association = null
	if _highlighter != null and is_instance_valid(_interface):
		_interface.get_script_editor().unregister_syntax_highlighter(_highlighter)
	_highlighter = null
	if _diagnostics != null:
		remove_control_from_bottom_panel(_gogo_panel)
		_gogo_panel.free()
		_diagnostics = null
		_gogo_panel = null
		_live_status = null
	_interface = null

func _format_report(report: Dictionary) -> void:
	_typing_report(report.diagnostics,report.message)
	if not report.ok and _diagnostics!=null: make_bottom_panel_item_visible(_gogo_panel)
