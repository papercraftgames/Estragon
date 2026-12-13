@tool
extends Node
const Profile = preload("profile.tres")
## Owns only authenticated Gogo CodeEdit connections and a dedicated gutter.
signal diagnostics_changed(records, phase)
signal source_edited(path)
signal format_finished(report)
const Formatter = preload("formatter.gd")
const FormatEdit = preload("format_edit.gd")
var last_format: Dictionary = {}
const Context = preload("lexical_context.gd")
const Acceptance = preload("completion_edit.gd")
const TagEdit = preload("tag_edit.gd")
const Catalog = preload("components.gd")
const Completion = preload("completion.gd")
const Source = preload("../compiler/source.gd")
const Parser = preload("../compiler/parser.gd")
const Bindable = preload("../compiler/bindable.gd")
const DiagnosticJob = preload("diagnostic_job.gd")
const GUTTER := "Estragon diagnostics"
var interface: EditorInterface
var navigation: RefCounted
var entries: Dictionary = {}
var _timer: Timer
var _active := true
var _generation := 0
var _diagnostic_job := DiagnosticJob.new()
var _diagnostic_thread: Thread
var _diagnostic_request: Dictionary = {}
var _diagnostic_id := 0
var _diagnostic_revision := 0
var _disk_revision := 0
var _dependencies: Dictionary = {}
var last_diagnostics: Dictionary = {}
func _init(editor_interface: EditorInterface, navigator: RefCounted) -> void:
	interface = editor_interface
	navigation = navigator
func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = 0.45
	_timer.timeout.connect(_analyze)
	add_child(_timer)
	set_process(true)
func attach(editor: ScriptEditorBase, code: CodeEdit, path: String) -> void:
	if not _active: return
	var id := code.get_instance_id()
	if entries.has(id):
		if entries[id].path == path:
			if entries[id].pending and code.is_visible_in_tree(): _timer.start()
			return
		_detach(id)
	if not path.ends_with(".gogo"):
		_attach_dependency(code,path)
		return
	_diagnostic_revision = _diagnostic_job.supersede()
	entries[id] = {"code":weakref(code),"editor":weakref(editor),"path":path,"model":Completion.new(),"lexical":Context.new(),"records":[],"pending":true,"marked":[],"line_count":code.get_line_count(),"mutating":false,"snapshot":-1,"revision":code.get_version(),"source_text":code.text,"hint_pending":false,"completion_pending":false,"tags":TagEdit.new(),"tag_group":false,"tag_action":"","tag_caret":Vector2i(-1,-1),"script":code.get_script(),"lookup_enabled":code.symbol_lookup_on_click,"lookup":_lookup.bind(id),"caret":_hint.bind(id),"enabled":code.code_completion_enabled,"prefixes":code.code_completion_prefixes,"request":_complete.bind(id),"edit":_changed.bind(id),"gutter":_gutter_clicked.bind(id),"theme":_theme_changed.bind(id),"closing":_closed.bind(id),"menu":_tag_menu_option.bind(id),"native_menu":{}}
	if code.get_script() == null:
		code.set_script(Acceptance)
		code.set("estragon_accept",_accept.bind(id))
	code.symbol_lookup_on_click = true
	code.symbol_lookup.connect(entries[id].lookup)
	code.caret_changed.connect(entries[id].caret)
	code.code_completion_enabled = true
	code.code_completion_prefixes = PackedStringArray([".","<","/","@","{"])
	code.code_completion_requested.connect(entries[id].request)
	code.text_changed.connect(entries[id].edit)
	code.text_set.connect(entries[id].edit)
	code.gutter_clicked.connect(entries[id].gutter)
	code.theme_changed.connect(entries[id].theme)
	code.tree_exiting.connect(entries[id].closing)
	if code.get_script()==Acceptance:
		# Keep the native menu operation intact, inside our synchronous transaction.
		# Only the CodeEdit's own slot is wrapped; restore that exact connection.
		var menu := code.get_menu()
		for connection in menu.id_pressed.get_connections():
			if connection.callable.get_object()==code:
				entries[id].native_menu = connection
				menu.id_pressed.disconnect(connection.callable)
				menu.id_pressed.connect(entries[id].menu)
				break
	# Native Text storage compares a removed gutter index to line count.
	# Index zero is valid even for empty/single-line tabs (4.0/4.7 bridge).
	code.add_gutter(0)
	var gutter := 0
	code.set_gutter_name(gutter,GUTTER)
	code.set_gutter_type(gutter,TextEdit.GUTTER_TYPE_STRING)
	code.set_gutter_width(gutter,20)
	code.set_gutter_draw(gutter,true)
	_timer.start()
func _gutter_index(code: CodeEdit) -> int:
	for index in range(code.get_gutter_count()):
		if code.get_gutter_name(index) == GUTTER: return index
	return -1
func _detach(id: int) -> void:
	_flush_tag(id)
	var entry: Dictionary = entries[id]
	entry.tags.clear()
	var code = entry.code.get_ref()
	if code != null:
		for pair in [["code_completion_requested","request"],["text_changed","edit"],["text_set","edit"],["gutter_clicked","gutter"],["theme_changed","theme"],["tree_exiting","closing"],["symbol_lookup","lookup"],["caret_changed","caret"]]:
			if code.is_connected(pair[0],entry[pair[1]]): code.disconnect(pair[0],entry[pair[1]])
		var menu: PopupMenu = code.get_menu()
		if menu.id_pressed.is_connected(entry.menu): menu.id_pressed.disconnect(entry.menu)
		if not entry.native_menu.is_empty() and not menu.id_pressed.is_connected(entry.native_menu.callable): menu.id_pressed.connect(entry.native_menu.callable,entry.native_menu.flags)
		code.set_code_hint("")
		code.symbol_lookup_on_click = entry.lookup_enabled
		code.cancel_code_completion()
		code.code_completion_enabled = entry.enabled
		code.code_completion_prefixes = entry.prefixes
		var index := _gutter_index(code)
		if index >= 0: code.remove_gutter(index)
		if code.get_script() == Acceptance: code.set_script(entry.script)
	entries.erase(id)
func _closed(id: int) -> void:
	if entries.has(id):
		_detach(id)
		_diagnostics_invalidated()
func _attach_dependency(code: CodeEdit, path: String) -> void:
	var id := code.get_instance_id()
	if _dependencies.has(id):
		if _dependencies[id].path==path: return
		_detach_dependency(id)
	if not path.begins_with("res://") or not path.ends_with(".gd") or "/generated/" in path or path.begins_with(DiagnosticJob._sdk_directory()): return
	var edit := _diagnostics_invalidated.bind(false)
	var close := _detach_dependency.bind(id)
	_dependencies[id] = {"path":path,"code":weakref(code),"edit":edit,"close":close}
	code.text_changed.connect(edit)
	code.text_set.connect(edit)
	code.tree_exiting.connect(close)
	_diagnostics_invalidated()

func _detach_dependency(id: int) -> void:
	var dependency: Dictionary = _dependencies[id]
	var code = dependency.code.get_ref()
	if code!=null:
		code.text_changed.disconnect(dependency.edit)
		code.text_set.disconnect(dependency.edit)
		code.tree_exiting.disconnect(dependency.close)
	_dependencies.erase(id)
	_diagnostics_invalidated()

func _diagnostics_invalidated(disk := false) -> void:
	if not _active: return
	if disk: _disk_revision += 1
	_diagnostic_revision = _diagnostic_job.supersede()
	if not last_diagnostics.is_empty(): diagnostics_changed.emit([],"Typing feedback — checking current source")
	last_diagnostics = {}
	for entry in entries.values():
		entry.pending = true
		if not entry.records.is_empty():
			entry.records = []
			_mark(entry)
	if _timer != null: _timer.start()

func diagnostics_disk_changed() -> void:
	_diagnostics_invalidated(true)
func stop() -> void:
	_active = false
	_generation += 1
	if _timer != null: _timer.stop()
	_diagnostic_job.supersede()
	if _diagnostic_thread!=null:
		_diagnostic_thread.wait_to_finish()
		_diagnostic_thread = null
	for id in _dependencies.keys(): _detach_dependency(id)
	for id in entries.keys(): _detach(id)
func invalidate() -> void:
	if Profile.is_enabled(): Profile.add("services.invalidate")
	for entry in entries.values(): entry.model.invalidate()
func invalidate_paths(paths: Array, inventory: bool = false) -> void:
	diagnostics_disk_changed()
	for entry in entries.values():
		var affected: bool = inventory or entry.path in paths
		for path in paths:
			if entry.model._script_cache.has(path) or entry.model._disk_texts.has(path) or entry.model.metadata.has(path): affected = true
			var project = entry.model.project_index
			if project!=null and (project.observed.has(path) or project.reads.has(path)): affected = true
		if not affected: continue
		if Profile.is_enabled(): Profile.add("services.invalidate_document")
		entry.model.invalidate()
		entry.pending = true
		_timer.start()
func _theme_changed(id: int) -> void:
	if not entries.has(id): return
	var code = entries[id].code.get_ref()
	if code != null and code.syntax_highlighter != null: code.syntax_highlighter.update_cache()
	_mark(entries[id])
func _sync_lexical(entry: Dictionary, code: CodeEdit) -> void:
	var highlighter = code.syntax_highlighter
	if highlighter!=null and highlighter.get_script()==preload("highlighter.gd"):
		entry.lexical = highlighter.lexical
func _sync_sources(entry: Dictionary) -> void:
	entry.model.sources = {}
	for other in entries.values(): entry.model.sources[other.path] = other.source_text
func _changed(id: int, request_completion: bool = true) -> void:
	if not _active or not entries.has(id) or entries[id].mutating: return
	var entry: Dictionary = entries[id]
	var buffer = entry.code.get_ref()
	if buffer==null: return
	var text: String = buffer.text
	if entry.revision==buffer.get_version() and entry.source_text==text: return
	entry.revision = buffer.get_version()
	entry.source_text = text
	if text!=entry.tags.snapshot:
		_flush_tag(id)
		entry.tags.clear()
	if Profile.is_enabled(): Profile.add("services.text_event")
	entry.pending = true
	if Profile.is_enabled(): Profile.add("services.source_edited")
	source_edited.emit(entry.path)
	_diagnostics_invalidated()
	var code = entry.code.get_ref()
	if code != null and code.syntax_highlighter != null: code.syntax_highlighter.clear_highlighting_cache()
	_timer.start()
	if request_completion: entry.completion_pending = true
func _auto_complete(id: int) -> void:
	if not _active or not entries.has(id): return
	if entries[id].pending: return
	entries[id].completion_pending = false
	var code = entries[id].code.get_ref()
	if code == null or not code.has_focus() or not code.is_visible_in_tree(): return
	var left: String = code.get_line(code.get_caret_line()).left(code.get_caret_column())
	if not left.is_empty() and (left[-1] in [".","<","/","@","{","("] or left.length() >= 2 and left[-1].is_valid_identifier()): code.request_code_completion(false)
func _complete(id: int) -> void:
	if not Profile.is_enabled(): _complete_profiled(id)
	else:
		var start := Time.get_ticks_usec()
		_complete_profiled(id)
		Profile.elapsed("services.completion",start)
func _complete_profiled(id: int) -> void:
	if not _active or not entries.has(id): return
	var entry: Dictionary = entries[id]
	var code = entry.code.get_ref()
	if code == null: return
	code.cancel_code_completion()
	entry.model.metadata = {}
	for script in interface.get_script_editor().get_open_scripts(): entry.model.metadata[script.resource_path] = script
	for item in Catalog.ITEMS: entry.model.metadata[Catalog.path(item)] = item.script
	_sync_sources(entry)
	_sync_lexical(entry,code)
	var options: Array = entry.model.candidates(code.text,entry.path,entry.lexical,code.get_caret_line(),code.get_caret_column())
	entry.snapshot = code.get_version()
	for option in options:
		if code.get_script() != Acceptance and not option.get("imports",[]).is_empty(): continue
		code.add_code_completion_option(option.kind,option.text,option.get("insert",option.text),code.get_theme_color("font_color"),null,option)
	code.update_code_completion_options(true)
	entry.hint = entry.model.call_hint(code.text,entry.path,entry.lexical,code.get_caret_line(),code.get_caret_column())
	code.set_code_hint(entry.hint)
func _apply_imports(code: CodeEdit, plan: Dictionary) -> void:
	if plan.text.is_empty(): return
	var row := code.get_caret_line()
	var column := code.get_caret_column()
	code.set_caret_line(plan.row)
	code.set_caret_column(0)
	code.insert_text_at_caret(plan.text)
	code.set_caret_line(row+plan.text.count("\n") if row >= plan.row else row)
	code.set_caret_column(column)
func _accept(replace: bool, id: int) -> void:
	if not _active or not entries.has(id): return
	var entry: Dictionary = entries[id]
	var code = entry.code.get_ref()
	if code == null: return
	var current := _format_entry()
	if current.is_empty() or current.id!=id:
		code.cancel_code_completion()
		return
	var selected: int = code.get_code_completion_selected_index()
	if selected < 0 or code.get_caret_count() != 1 or entry.snapshot != code.get_version():
		code.cancel_code_completion()
		return
	var selected_option: Dictionary = code.get_code_completion_option(selected)
	var option = selected_option.get("default_value")
	if not option is Dictionary or not option.has("start"):
		code.cancel_code_completion()
		return
	var row: int = option.row
	var start: int = option.start
	var end: int = code.get_caret_column()
	if row != code.get_caret_line() or start < 0 or start > end: code.cancel_code_completion(); return
	var line: String = code.get_line(row)
	var insert: String = option.get("insert",option.text)
	var remaining := insert.substr(end-start)
	if replace and not option.get("path",false):
		while end < line.length() and (line[end].is_valid_identifier() or line[end].is_valid_int()): end += 1
	else:
		var matched := 0
		while end < line.length() and matched < remaining.length() and line[end] == remaining[matched]: end += 1; matched += 1
	if option.get("path",false) and insert[-1] in ['"',"'"] and end < line.length() and line[end] == insert[-1]: end += 1
	var requests: Array = option.get("imports",[])
	var plan: Dictionary = entry.model.import_plan(code.text,entry.path,requests,row) if not requests.is_empty() else {"row":0,"text":""}
	_flush_tag(id)
	var name_from := TagEdit.offset(code,row,start)
	var name_to := TagEdit.offset(code,row,end)
	if code.has_selection():
		name_from = TagEdit.offset(code,code.get_selection_from_line(),code.get_selection_from_column())
		name_to = TagEdit.offset(code,code.get_selection_to_line(),code.get_selection_to_column())
	var paired_insert := insert
	if insert.begins_with("/") and name_from<name_to and code.text[name_from]=="/":
		name_from += 1
		paired_insert = insert.substr(1)
	var paired: Dictionary = entry.tags.plan(code.text,name_from,name_to,paired_insert)
	code.cancel_code_completion()
	entry.mutating = true
	code.begin_complex_operation()
	if code.has_selection():
		code.insert_text_at_caret(insert)
	else:
		code.remove_text(row,start,row,end)
		code.set_caret_line(row)
		code.set_caret_column(start)
		code.insert_text_at_caret(insert)
	if option.get("select_start",-1)>=0:
		code.select(row,start+option.select_start,row,start+option.select_start+option.select_length)
	if not paired.is_empty(): entry.tags.mirror(code,paired)
	_apply_imports(code,plan)
	code.end_complex_operation()
	entry.tags.clear()
	entry.mutating = false
	_changed(id,false)
	if insert.ends_with("/"): code.request_code_completion(false)
func add_missing_imports() -> void:
	for id in entries:
		var entry: Dictionary = entries[id]
		var code = entry.code.get_ref()
		if code == null or not code.is_visible_in_tree(): continue
		var plan: Dictionary = entry.model.import_plan(code.text,entry.path)
		entry.mutating = true
		code.begin_complex_operation()
		_apply_imports(code,plan)
		code.end_complex_operation()
		entry.mutating = false
		_changed(id,false)
		return
func _hint(id: int) -> void:
	if not Profile.is_enabled(): _hint_profiled(id)
	else:
		var start := Time.get_ticks_usec()
		_hint_profiled(id)
		Profile.elapsed("services.hint",start)
func _hint_profiled(id: int) -> void:
	if not _active or not entries.has(id) or entries[id].mutating: return
	var entry: Dictionary = entries[id]
	var code = entry.code.get_ref()
	if code == null or not code.is_visible_in_tree(): return
	if entry.tag_group and entry.tag_caret!=Vector2i(code.get_caret_line(),code.get_caret_column()): _flush_tag(id)
	if entry.pending:
		entry.hint_pending = true
		entry.hint = ""
		code.set_code_hint("")
		return
	_sync_sources(entry)
	_sync_lexical(entry,code)
	entry.hint = entry.model.call_hint(code.text,entry.path,entry.lexical,code.get_caret_line(),code.get_caret_column())
	code.set_code_hint(entry.hint)
func _lookup(symbol: String, _row: int, _column: int, id: int) -> void:
	if not entries.has(id): return
	var entry: Dictionary = entries[id]
	var code = entry.code.get_ref()
	if code == null: return
	_sync_sources(entry)
	var location: Dictionary = entry.model.definition_location(code.text,entry.path,symbol,_row)
	if not location.is_empty():
		if location.source!=entry.path: await navigation.open(location.source)
		for other in entries.values():
			var target = other.code.get_ref()
			if target!=null and other.path==location.source:
				target.set_caret_line(location.row)
				target.set_caret_column(location.column)
				target.grab_focus()
		return
	var path: String = entry.model.definition(code.text,entry.path,symbol)
	if not path.is_empty(): navigation.open(path)
func _analyze() -> void:
	if not Profile.is_enabled(): _analyze_profiled()
	else:
		var start := Time.get_ticks_usec()
		_analyze_profiled()
		Profile.elapsed("services.analysis",start)
func _current_diagnostic_id() -> int:
	if entries.is_empty(): return 0
	var editor := interface.get_script_editor().get_current_editor()
	if editor==null: return 0
	var code := editor.get_base_editor() as CodeEdit
	if code==null or not code.is_visible_in_tree(): return 0
	return code.get_instance_id() if entries.has(code.get_instance_id()) else 0

func _process(_delta: float) -> void:
	if not _active: return
	var current := _current_diagnostic_id()
	if current!=_diagnostic_id:
		_diagnostic_id = current
		_diagnostics_invalidated()
	if _diagnostic_thread==null or _diagnostic_thread.is_alive(): return
	var result: Dictionary = _diagnostic_thread.wait_to_finish()
	_diagnostic_thread = null
	if not result.is_empty() and current==_diagnostic_request.id and _diagnostic_revision==_diagnostic_request.generation:
		if _capture_buffers()==_diagnostic_request.buffers:
			_show_diagnostics(result)
		else:
			_diagnostics_invalidated()
	elif current!=0 and _timer.is_stopped() and entries[current].pending:
		_timer.start()

func _capture_buffers() -> Dictionary:
	var buffers := {}
	for inventory in [entries,_dependencies]:
		for entry in inventory.values():
			var code = entry.code.get_ref()
			if code!=null:
				buffers[entry.path] = {"text":code.text,"revision":str(_diagnostic_revision)}
	return buffers

func _analyze_profiled() -> void:
	var id := _current_diagnostic_id()
	if not _active or id==0 or _diagnostic_thread!=null or not entries[id].pending: return
	var entry: Dictionary = entries[id]
	_flush_tag(id)
	entry.pending = false
	if entry.hint_pending:
		entry.hint_pending = false
		_hint(id)
	if entry.completion_pending: _auto_complete.call_deferred(id)
	var profile := true
	var warnings := {}
	for setting in ProjectSettings.get_property_list():
		var name: String = setting.name
		if name.begins_with("autoload/"): profile = false
		if name.begins_with("debug/gdscript/warnings/"):
			var value: Variant = ProjectSettings.get_setting(name)
			var key := name.trim_prefix("debug/gdscript/warnings/")
			if key.is_valid_identifier() and (value is bool or value is int): warnings[key] = value
	if ClassDB.class_exists("GDExtensionManager") and Engine.has_singleton("GDExtensionManager"):
		profile = profile and Engine.get_singleton("GDExtensionManager").get_loaded_extensions().is_empty()
	_diagnostic_request = {"id":id,"generation":_diagnostic_revision,"disk_revision":_disk_revision,
		"path":entry.path,"buffers":_capture_buffers(),"globals":ProjectSettings.get_global_class_list(),"native_profile":profile,"warnings":warnings}
	_diagnostic_thread = Thread.new()
	if _diagnostic_thread.start(_diagnostic_job.run.bind(_diagnostic_request))!=OK:
		_diagnostic_thread = null
		_show_diagnostics({"records":[],"reason":"diagnostic_worker_unavailable"})

func _show_diagnostics(result: Dictionary) -> void:
	last_diagnostics = result
	for entry in entries.values(): entry.records = []
	var records: Array = []
	for diagnostic in result.get("records",[]):
		var record := {"source":diagnostic.path,"line":diagnostic.range.start.line+1,
			"column":diagnostic.range.start.column+1,"end_line":diagnostic.range.end.line+1,
			"end_column":diagnostic.range.end.column+1,"message":diagnostic.message,
			"severity":diagnostic.severity,"coordinates":"utf32"}
		records.append(record)
		for entry in entries.values():
			if entry.path==record.source: entry.records.append(record)
	for entry in entries.values(): _mark(entry)
	var phase := "Typing feedback — Gogo frontend and native static analysis"
	if result.get("coverage",{}).get("native")!="checked":
		phase = "Typing feedback — native analysis incomplete (%s)" % str(result.get("reason","")).replace("_"," ")
	diagnostics_changed.emit(records,phase)
func report_build(report: Dictionary) -> void:
	var dirty: Dictionary = {}
	for id in entries:
		var entry: Dictionary = entries[id]
		var code = entry.code.get_ref()
		if code!=null and code.get_version()!=code.get_saved_version():
			# A background build validates saved disk bytes, not this unsaved
			# revision. Retain its diagnostics and recheck current dependencies.
			dirty[entry.path] = true
			entry.pending = true
			_timer.start()
			continue
		entry.records = []
		entry.pending = report.ok
	for item in report.get("source_diagnostics",[]):
		var record: Dictionary = item.duplicate()
		if not record.source.begins_with("res://"): record.source = "res://"+record.source
		for entry in entries.values():
			if entry.path == record.source and not dirty.has(entry.path): entry.records.append(record)
	for entry in entries.values(): _mark(entry)
	if report.ok and not entries.is_empty(): _timer.start()
func _mark(entry: Dictionary) -> void:
	var code = entry.code.get_ref()
	if code == null: return
	var gutter := _gutter_index(code)
	if gutter < 0: return
	var stale: Array = entry.marked if entry.line_count == code.get_line_count() else range(code.get_line_count())
	for line in stale:
		code.set_line_gutter_text(line,gutter,"")
		code.set_line_gutter_metadata(line,gutter,null)
		code.set_line_gutter_clickable(line,gutter,false)
	entry.marked = []
	entry.line_count = code.get_line_count()
	for record in entry.records:
		var row := clampi(record.line-1,0,code.get_line_count()-1)
		var warning: bool = record.get("severity","error")=="warning"
		var previous: Variant = code.get_line_gutter_metadata(row,gutter)
		if warning and previous is Dictionary and previous.get("severity","error")!="warning": continue
		if row not in entry.marked: entry.marked.append(row)
		code.set_line_gutter_text(row,gutter,"!")
		code.set_line_gutter_item_color(row,gutter,code.get_theme_color("warning_color" if warning else "error_color","Editor"))
		code.set_line_gutter_metadata(row,gutter,record)
		code.set_line_gutter_clickable(row,gutter,true)
func _gutter_clicked(line: int, gutter: int, id: int) -> void:
	if not entries.has(id): return
	var code = entries[id].code.get_ref()
	if code != null and _gutter_index(code) == gutter:
		var record = code.get_line_gutter_metadata(line,gutter)
		if record is Dictionary: navigate(record)
static func scalar_column(text: String, column: int) -> int:
	var units := 0
	var index := 0
	while index < text.length() and units < maxi(0,column-1):
		units += 2 if text.unicode_at(index) > 0xffff else 1
		index += 1
	return index
func navigate(record: Dictionary) -> void:
	var target := str(record.source)
	if not target.begins_with("res://"): target = "res://"+target
	var generation := _generation
	await navigation.open(target)
	var deadline := Time.get_ticks_msec()+5000
	while _active and generation == _generation and Time.get_ticks_msec() < deadline:
		for entry in entries.values():
			if entry.path != target: continue
			var code = entry.code.get_ref()
			if code == null or not code.is_visible_in_tree(): continue
			var row := clampi(int(record.line)-1,0,code.get_line_count()-1)
			var column := int(record.column)-1 if record.get("coordinates","")=="utf32" else scalar_column(code.get_line(row),int(record.column))
			code.set_caret_line(row)
			code.set_caret_column(column)
			code.set_line_as_center_visible(row)
			code.grab_focus()
			return
		await get_tree().process_frame

func _format_entry() -> Dictionary:
	if not _active or not interface.get_script_editor().is_visible_in_tree(): return {}
	var current = interface.get_script_editor().get_current_editor()
	if current==null: return {}
	for id in entries:
		var entry: Dictionary = entries[id]
		var code = entry.code.get_ref()
		if current==entry.editor.get_ref() and code!=null and current.get_base_editor()==code and code.is_visible_in_tree() and code.editable: return {"id":id,"entry":entry,"code":code}
	return {}
func _input(event: InputEvent) -> void:
	if _tag_input(event): return
	if not event is InputEventKey or not event.pressed or event.echo or event.keycode!=KEY_I: return
	if event.alt_pressed or event.shift_pressed or not (event.ctrl_pressed or event.meta_pressed): return
	var current := _format_entry()
	if current.is_empty() or not current.code.has_focus(): return
	get_viewport().set_input_as_handled()
	format_current()
func format_current() -> void:
	if not Profile.is_enabled(): _format_current()
	else:
		var start := Time.get_ticks_usec()
		_format_current()
		Profile.elapsed("format.action",start)
func _format_current() -> void:
	var current := _format_entry()
	if current.is_empty():
		last_format = {"ok":false,"changed":false,"diagnostics":[],"message":"Open an authored Gogo tab to format its indentation."}
		format_finished.emit(last_format)
		return
	_flush_tag(current.id)
	current.entry.tags.clear()
	var code: CodeEdit = current.code
	var source: String = code.text
	var cached: Dictionary = current.entry.get("format_cache",{})
	var report: Dictionary
	if not cached.is_empty() and cached.text==source and cached.path==current.entry.path and cached.spaces==code.indent_use_spaces and cached.size==code.indent_size:
		report = cached.report.duplicate(true)
		if Profile.is_enabled(): Profile.add("format.cache_hit")
	else:
		report = Formatter.new().format_source(source,current.entry.path,code.indent_use_spaces,code.indent_size)
		current.entry.format_cache = {"text":source,"path":current.entry.path,"spaces":code.indent_use_spaces,"size":code.indent_size,"report":report.duplicate(true)}
	var changed: bool = report.ok and not report.edits.is_empty()
	if changed:
		current.entry.mutating = true
		var applied := FormatEdit.apply(code,report)
		current.entry.mutating = false
		if not applied:
			report.ok = false
			report.diagnostics = [{"source":current.entry.path,"line":1,"column":1,"message":"Formatting would merge carets; use a single caret or move carets out of indentation. Source unchanged."}]
			changed = false
		else:
			_changed(current.id,false)
			# Successful leading-whitespace normalization is idempotent. Seed
			# only the exact applied result; never cache a caret-merge refusal.
			if code.text==report.text:
				current.entry.format_cache = {"text":report.text,"path":current.entry.path,"spaces":code.indent_use_spaces,"size":code.indent_size,"report":{"ok":true,"text":report.text,"edits":[],"diagnostics":[]}}
	report.changed = changed
	report.message = "Formatted Gogo indentation." if changed else "Gogo indentation is already formatted." if report.ok else "Cannot format Gogo safely; source unchanged."
	last_format = report
	format_finished.emit(report)

func _flush_tag(id: int) -> void:
	if not entries.has(id) or not entries[id].tag_group: return
	var entry: Dictionary = entries[id]
	entry.tag_group = false
	var code = entry.code.get_ref()
	if code!=null: code.end_complex_operation()
func _tag_input(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed: return false
	var current := _format_entry()
	if current.is_empty():
		for id in entries: _flush_tag(id)
		return false
	var code: CodeEdit = current.code
	var entry: Dictionary = current.entry
	if code.get_script()!=Acceptance or entry.mutating: return false
	if not code.has_focus() or code.get_caret_count()!=1 or code.get_script()!=Acceptance:
		_flush_tag(current.id)
		entry.tags.clear()
		return false
	_sync_lexical(entry,code)
	if not entry.tags.candidate(code,entry.lexical):
		_flush_tag(current.id)
		return false
	var inserted := ""
	var action := "typing"
	var from := TagEdit.offset(code,code.get_caret_line(),code.get_caret_column())
	var to := from
	if code.has_selection():
		from = TagEdit.offset(code,code.get_selection_from_line(),code.get_selection_from_column())
		to = TagEdit.offset(code,code.get_selection_to_line(),code.get_selection_to_column())
	var modified: bool = event.ctrl_pressed or event.meta_pressed or event.alt_pressed
	if event.is_action_pressed("ui_paste"):
		inserted = DisplayServer.clipboard_get()
		action = "paste"
	elif event.is_action_pressed("ui_cut") and code.has_selection():
		action = "cut"
	elif not modified and event.keycode==KEY_BACKSPACE:
		action = "backspace"
		if from==to: from -= 1
	elif not modified and event.keycode==KEY_DELETE:
		action = "delete"
		if from==to: to += 1
	elif not modified and event.unicode>=32:
		inserted = String.chr(event.unicode)
		if from==to and code.is_overtype_mode_enabled() and code.get_caret_column()<code.get_line(code.get_caret_line()).length(): to += 1
	else:
		_flush_tag(current.id)
		return false
	if from<0 or to>code.text.length(): return false
	var edit: Dictionary = entry.tags.plan(code.text,from,to,inserted)
	if edit.is_empty():
		_flush_tag(current.id)
		return false
	if action=="cut": DisplayServer.clipboard_set(code.get_selected_text())
	# A native action may own a pending group from ordinary typing outside GGX.
	var empty_intermediate: bool = not entry.tags.pair.is_empty() and entry.tags.pair.active.x==entry.tags.pair.active.y
	if not entry.tag_group or entry.tag_action!=action and not empty_intermediate:
		_flush_tag(current.id)
		code.start_action(TextEdit.ACTION_NONE)
		code.begin_complex_operation()
		entry.tag_group = true
	entry.tag_action = action
	get_viewport().set_input_as_handled()
	code.cancel_code_completion()
	entry.mutating = true
	TagEdit.replace(code,from,to,inserted)
	entry.tags.mirror(code,edit)
	entry.tag_caret = Vector2i(code.get_caret_line(),code.get_caret_column())
	entry.mutating = false
	_changed(current.id,false)
	if action in ["paste","cut"]: _flush_tag(current.id)
	return true

func _tag_menu_option(option: int, id: int) -> void:
	if not entries.has(id): return
	var entry: Dictionary = entries[id]
	var code = entry.code.get_ref()
	if code==null or entry.native_menu.is_empty(): return
	_flush_tag(id)
	var current := _format_entry()
	var allowed: bool = not current.is_empty() and current.id==id and code.get_script()==Acceptance and code.get_caret_count()==1
	allowed = allowed and (option==TextEdit.MENU_CUT and code.has_selection() or option==TextEdit.MENU_PASTE and not DisplayServer.clipboard_get().is_empty())
	_sync_lexical(entry,code)
	if not allowed or not entry.tags.candidate(code,entry.lexical):
		entry.native_menu.callable.call(option)
		return
	var from := TagEdit.offset(code,code.get_caret_line(),code.get_caret_column())
	var to := from
	if code.has_selection():
		from = TagEdit.offset(code,code.get_selection_from_line(),code.get_selection_from_column())
		to = TagEdit.offset(code,code.get_selection_to_line(),code.get_selection_to_column())
	var before: String = code.text
	if not allowed or entry.tags.target(before,from,to).is_empty():
		entry.native_menu.callable.call(option)
		return
	code.start_action(TextEdit.ACTION_NONE)
	code.begin_complex_operation()
	entry.mutating = true
	entry.native_menu.callable.call(option)
	var after: String = code.text
	from = 0
	while from<mini(before.length(),after.length()) and before[from]==after[from]: from += 1
	var suffix := 0
	while suffix<mini(before.length(),after.length())-from and before[-1-suffix]==after[-1-suffix]: suffix += 1
	var edit: Dictionary = entry.tags.plan(before,from,before.length()-suffix,after.substr(from,after.length()-suffix-from))
	if not edit.is_empty(): entry.tags.mirror(code,edit)
	code.end_complex_operation()
	entry.mutating = false
	_changed(id,false)
