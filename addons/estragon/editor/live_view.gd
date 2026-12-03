@tool
extends EditorDebuggerPlugin
## Pair the normal Play launch with its local game. Only accepted build metadata
## can become a revision. The game receives scalar values, never source or paths to load.
const Live = preload("../runtime/composition/live_view.gd")
const PREFERENCE := "gogo_live_view"
signal status_changed(message: String)

var enabled := true
var preparing := false
var status := ""
var last_result: Dictionary = {}
var _editor: EditorInterface
var _token := ""
var _environment_before := ""
var _launch_timer: Timer
var _baseline: Dictionary = {}
var _session: EditorDebuggerSession
var _serial := 0
var _in_flight := false
var _queued: Variant
var _applied: Dictionary = {}
var _sent: Dictionary = {}
var _sync_menu: PopupMenu
var _sync_id := -1
var _restore_sync := false
var _changing_sync := false
var _retired := false
var _blocked := false

func configure(editor: EditorInterface, timer: Timer) -> void:
	_editor = editor
	_launch_timer = timer
	_launch_timer.timeout.connect(_launch_expired)
	enabled = bool(editor.get_editor_settings().get_project_metadata("estragon",PREFERENCE,true))

func set_enabled(value: bool) -> void:
	enabled = value
	_editor.get_editor_settings().set_project_metadata("estragon",PREFERENCE,value)
	if not enabled:
		if _session!=null and _session.is_active():
			# Keep native synchronization paused until this game stops. Its
			# original Scripts still own Callables, even after opting out.
			_retired = true
			_queued = null
			_session.send_message(Live.CHANNEL+":stop",[_token])
		else: stop()
	_set_status("Live View enabled for the next local Play." if value else "Live View disabled.")

func wants_metadata() -> bool:
	return enabled and not _retired and (preparing or not _token.is_empty())

func waiting_for_game() -> bool:
	return not _token.is_empty() and _session==null

func _launch_expired() -> void:
	stop()
	_set_status("Live View unavailable because local Play did not connect.")

func launch(report: Dictionary) -> void:
	if not enabled or report.get("live",{}).is_empty(): return
	var host := str(_editor.get_editor_settings().get_setting("network/debug/remote_host"))
	if host not in ["127.0.0.1","::1","localhost"]:
		_set_status("Live View unavailable with a nonlocal debugger.")
		return
	if not _pause_native_sync():
		_set_status("Live View could not guard Godot’s Synchronize Script Changes. Ordinary Play continues.")
		return
	_baseline = report.live
	_token = Crypto.new().generate_random_bytes(32).hex_encode()
	_environment_before = OS.get_environment(Live.ENV)
	OS.set_environment(Live.ENV,_launch_value())
	_launch_timer.start(15.0)
	_set_status("Live View waiting for local Play. Godot script synchronization is paused for this run.")

func _launch_value() -> String:
	return _token+":"+ProjectSettings.globalize_path("res://")

func _clear_environment() -> void:
	if not _token.is_empty() and OS.get_environment(Live.ENV)==_launch_value():
		if _environment_before.is_empty(): OS.unset_environment(Live.ENV)
		else: OS.set_environment(Live.ENV,_environment_before)

func _setup_session(id: int) -> void:
	var session := get_session(id)
	session.stopped.connect(_stopped.bind(id))
	session.continued.connect(_continued.bind(id))

func _stopped(id: int) -> void:
	if _session==get_session(id): stop()

func _continued(id: int) -> void:
	if _session==get_session(id): _deliver()

func _has_capture(prefix: String) -> bool:
	return prefix==Live.CHANNEL

func _capture(message: String, data: Array, id: int) -> bool:
	if _token.is_empty() or data.is_empty() or data[0]!=_token: return false
	if message==Live.CHANNEL+":hello" and data.size()==1 and _session==null:
		var session := get_session(id)
		if not session.is_active(): return false
		_session = session
		_launch_timer.stop()
		_clear_environment()
		_set_status("Live View connected. Save Gogo presentation literals to update the running game.")
		_deliver()
		return true
	if message!=Live.CHANNEL+":applied" or data.size()!=3 or get_session(id)!=_session or data[1]!=_serial or not _in_flight or not data[2] is Dictionary: return false
	_in_flight = false
	last_result = data[2]
	if _retired: return true
	if last_result.get("rejected",0)>0:
		_set_status("Live View revision %d was rejected by the running layout. The previous literals were restored."%_serial)
	else:
		_applied = _sent
		if not _blocked: _set_status("Live View revision %d applied (%d views, %d property writes)."%[_serial,last_result.get("renders",0),last_result.get("writes",0)])
	_deliver()
	return true

func accept(report: Dictionary) -> void:
	if _token.is_empty() or _retired: return
	if not report.ok:
		_queued = null
		_blocked = true
		_set_status("Live View kept the last valid revision. Fix the Gogo build errors.")
		return
	if not report.get("changed",[]).any(func(path): return str(path).ends_with(".gd")): return
	var revision = _changes(report.get("live",{}))
	if revision==null:
		_queued = null
		_blocked = true
		_set_status("Live View: restart required for this edit. The running game kept its last accepted revision.")
		return
	_blocked = false
	_queued = revision
	_deliver()

func _changes(compiled: Dictionary):
	if compiled.size()!=_baseline.size(): return null
	var changes := {}
	for output in _baseline:
		if not compiled.has(output): return null
		var before: Dictionary = _baseline[output]
		var next: Dictionary = compiled[output]
		if next.code==before.code: continue
		if next.shape!=before.shape or next.sites.size()!=before.sites.size(): return null
		var different := false
		for index in range(before.sites.size()):
			var old: Dictionary = before.sites[index]
			var incoming: Dictionary = next.sites[index]
			if old.value==incoming.value: continue
			different = true
			if not changes.has(old.site): changes[old.site] = {"script":old.script,"values":{}}
			changes[old.site].values[old.name] = [old.value,incoming.value]
		if not different: return null
	return changes

func _deliver() -> void:
	if _queued==null or _retired or _session==null or not _session.is_active() or _in_flight or _session.is_breaked(): return
	var revision: Dictionary = _queued
	_queued = null
	if revision==_applied:
		_set_status("Live View is already current.")
		return
	_serial += 1
	_sent = revision
	_in_flight = true
	_set_status("Live View applying revision %d."%_serial)
	_session.send_message(Live.CHANNEL+":apply",[_token,_serial,revision])

func _pause_native_sync() -> bool:
	# Both supported editors expose the stock action as a checkable menu
	# shortcut. Use its own command, so the menu reflects the temporary pause.
	for popup in _editor.get_base_control().find_children("*","PopupMenu",true,false):
		for index in range(popup.item_count):
			var shortcut: Shortcut = popup.get_item_shortcut(index)
			if shortcut==null or shortcut.resource_name!="Synchronize Script Changes": continue
			if not popup.is_item_checkable(index): continue
			_sync_menu = popup
			_sync_id = popup.get_item_id(index)
			_restore_sync = popup.is_item_checked(index)
			if _restore_sync: _toggle_sync()
			if popup.is_item_checked(index): return false
			popup.id_pressed.connect(_sync_selected)
			return true
	return false

func _toggle_sync() -> void:
	_changing_sync = true
	_sync_menu.id_pressed.emit(_sync_id)
	_changing_sync = false

func _sync_selected(id: int) -> void:
	if id!=_sync_id or _changing_sync: return
	_restore_sync = false
	_end_for_native_sync.call_deferred()

func _end_for_native_sync() -> void:
	stop()
	_set_status("Live View stopped because Godot Script synchronization was changed. Restart Play to reconnect.")

func stop() -> void:
	_clear_environment()
	if _session!=null and _session.is_active(): _session.send_message(Live.CHANNEL+":stop",[_token])
	_session = null
	_token = ""
	_serial = 0
	_in_flight = false
	_queued = null
	_applied = {}
	_sent = {}
	_baseline = {}
	_retired = false
	_blocked = false
	if _launch_timer!=null: _launch_timer.stop()
	if is_instance_valid(_sync_menu):
		if _sync_menu.id_pressed.is_connected(_sync_selected): _sync_menu.id_pressed.disconnect(_sync_selected)
		var index := _sync_menu.get_item_index(_sync_id)
		if _restore_sync and index>=0 and not _sync_menu.is_item_checked(index): _toggle_sync()
	_sync_menu = null
	_sync_id = -1
	_restore_sync = false
	_set_status("")

func _set_status(message: String) -> void:
	status = message
	status_changed.emit(message)
