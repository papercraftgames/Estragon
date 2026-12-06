@tool
extends EditorDebuggerPlugin
## Pair the normal local Play launch with native compiler-owned render revisions.
const Workspace = preload("../development/live_workspace.gd")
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
var _session: EditorDebuggerSession
var _workspace := Workspace.new()
var _send_started := 0
var _sent_bytes := 0
var _sync_menu: PopupMenu
var _sync_id := -1
var _restore_sync := false
var _changing_sync := false

func configure(editor: EditorInterface, timer: Timer) -> void:
	_editor = editor
	_workspace.status_changed.connect(_set_status)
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
			_workspace.retire()
			_session.send_message(Live.CHANNEL+":stop",[_token])
		else: stop()
	_set_status("Live View enabled for the next local Play." if value else "Live View disabled.")

func wants_metadata() -> bool:
	return enabled and not _workspace.is_retired() and (preparing or not _token.is_empty())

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
	var token := Crypto.new().generate_random_bytes(32).hex_encode()
	if not _workspace._open_editor_report(report, token):
		stop()
		_set_status("Live View could not open the validated launch baseline. Ordinary Play continues.")
		return
	_token = token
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
		_set_status("Live View connected. Save Gogo presentation changes to update the running game.")
		_deliver()
		return true
	if message==Live.CHANNEL+":shown" and data.size()==3 and get_session(id)==_session and data[1] is int and data[2] is int:
		# The previous revision can finish drawing after its ACK triggered the
		# next send. Consume its frame notification without attributing it anew.
		if data[1]==_workspace.serial() and not _workspace.in_flight():
			last_result.commit_to_draw_us = data[2]
			last_result.draw_observed_at_ms = Time.get_ticks_msec()
			last_result.send_to_draw_observed_us = Time.get_ticks_usec()-_send_started
		return true
	if message!=Live.CHANNEL+":applied" or data.size()!=3 or get_session(id)!=_session or not data[1] is int or not data[2] is Dictionary: return false
	if not _workspace.acknowledge(_token, data[1], data[2]): return false
	last_result = _workspace.last_result
	last_result.debugger_bytes = _sent_bytes
	last_result.debugger_round_trip_us = Time.get_ticks_usec()-_send_started
	_deliver()
	return true

func accept(report: Dictionary) -> void:
	if _workspace.offer(report): _deliver()

func _deliver() -> void:
	if _session==null or not _session.is_active() or _session.is_breaked(): return
	var message := _workspace.next_revision()
	if message.is_empty(): return
	_sent_bytes = var_to_bytes(message).size()
	_send_started = Time.get_ticks_usec()
	_session.send_message(Live.CHANNEL+":apply",message)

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
	_workspace.close()
	_token = ""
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
