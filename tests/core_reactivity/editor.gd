@tool
extends EditorPlugin
var interface: EditorInterface
var plugin: EditorPlugin
var checks := 0
var failed := false
func _enter_tree() -> void:
	interface = get_editor_interface()
	run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	print("CORE01_EDITOR_CHECK ",label,": ",ok)
	if not ok: failed = true
func wait(seconds: float = 0.15) -> void: await get_tree().create_timer(seconds).timeout
func until(condition: Callable, label: String, timeout_ms: int = 60000) -> bool:
	var deadline := Time.get_ticks_msec()+timeout_ms
	while Time.get_ticks_msec()<deadline:
		if condition.call(): return true
		await get_tree().process_frame
	check(false,label)
	return false
func ready() -> bool:
	for node in get_tree().root.find_children("*","EditorPlugin",true,false):
		if node!=self and node.get_script()!=null and node.get_script().resource_path.ends_with("/addons/estragon/editor/plugin.gd"): plugin = node
	return plugin!=null and plugin.last_report.get("ok",false) and not plugin._extensions_pending
func settle() -> void:
	for attempt in range(30):
		await until(func(): return not plugin._filesystem_busy() and not plugin._rescan_pending and plugin._timer.is_stopped(),"filesystem settles")
		var count: int = plugin.build_count
		await wait()
		if count==plugin.build_count and not plugin._filesystem_busy() and not plugin._rescan_pending and plugin._timer.is_stopped(): return
	check(false,"bounded native settle")
func code() -> CodeEdit:
	for item in plugin._services.entries.values():
		var value = item.code.get_ref()
		if item.path=="res://app/Core.gogo" and value!=null and value.is_visible_in_tree(): return value
	return null
func game_ready() -> bool:
	var file := "res://.godot/core01-game.json"
	if not FileAccess.file_exists(file): return false
	var parser := JSON.new()
	return parser.parse(FileAccess.get_file_as_string(file))==OK and parser.data is Dictionary and not parser.data.is_empty()
func play(mode: String) -> void:
	await settle()
	var file := "res://.godot/core01-game.json"
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	if mode=="main": interface.play_main_scene()
	else: interface.play_current_scene()
	if await until(game_ready,"actual native CORE01 game",60000):
		var result = JSON.parse_string(FileAccess.get_file_as_string(file))
		check(result.ok and result.edits==2 and result.value==2 and result.identity and result.observed and result["static"],mode+" actual rendered layout game and native input at two sizes")
	interface.stop_playing_scene()
	await until(func(): return not interface.is_playing_scene(),"game stops")
func run() -> void:
	if not await until(ready,"installed addon ready",120000): finish(); return
	var prefs := interface.get_editor_settings()
	prefs.set_setting("run/auto_save/save_before_running",false)
	prefs.set_setting("text_editor/behavior/files/autosave_interval_secs",0)
	if prefs.has_setting("run/window_placement/game_embed_mode"): prefs.set_setting("run/window_placement/game_embed_mode",-1)
	interface.open_scene_from_path("res://app/Core.tscn")
	await until(func(): return interface.get_edited_scene_root()!=null and interface.get_edited_scene_root().scene_file_path=="res://app/Core.tscn","authored scene opens")
	await settle()

	check(interface.get_edited_scene_root().get_script().resource_path=="res://app/generated/Core.gd","real native authored CORE01 scene imports")
	if not FileAccess.file_exists("res://.godot/core01-restart"):
		await plugin._navigation.open("res://app/Core.gogo")
		await until(func(): return code()!=null,"exact associated source CodeEdit opens")
		await settle()
		var buffer := code()
		var source := buffer.text
		await completion_proof(buffer,source)
		await component_id_completion(buffer,source)
		await component_authoring_regressions(buffer,source)
		check(buffer.syntax_highlighter!=null,"native Gogo highlighter attached to actual CORE01 source")
		var output := "res://app/generated/Core.gd"
		for mode in ["current","main"]:
			var bytes := FileAccess.get_file_as_bytes(output)
			var maps := FileAccess.get_file_as_bytes(output+".map.json")
			var timestamp := FileAccess.get_modified_time(output)
			var uid := FileAccess.get_file_as_bytes(output+".uid") if FileAccess.file_exists(output+".uid") else PackedByteArray()
			var cached = load(output)
			var property := source.replace('<Text name="Branch"','<Text bad_core_property="bad" name="Branch"')
			var arguments := source.replace('ordinary.label(current)','ordinary.label(42)')
			for broken in [property,arguments]:
				print("CORE01_EXPECTED_PLAY_REJECTION_BEGIN")
				buffer.text = broken
				if mode=="main": interface.play_main_scene()
				else: interface.play_current_scene()
				await wait(0.8)
				check(not interface.is_playing_scene() and not plugin.last_report.ok and str(plugin.last_report.diagnostics).contains("app/Core.gogo:"),mode+" invalid unsaved CORE01 blocks stale Play with authored diagnostic")
				check(FileAccess.get_file_as_bytes(output)==bytes and FileAccess.get_file_as_bytes(output+".map.json")==maps and FileAccess.get_modified_time(output)==timestamp and (not FileAccess.file_exists(output+".uid") or FileAccess.get_file_as_bytes(output+".uid")==uid) and load(output)==cached,mode+" invalid CORE01 retains code/map/UID/timestamp/cached Script")
				print("CORE01_EXPECTED_PLAY_REJECTION_END")
			buffer.text = source+"\n# CORE01 repaired latest source\n"
			await play(mode)
			check(FileAccess.get_file_as_string("res://app/Core.gogo").contains("# CORE01 repaired latest source"),mode+" repair saves latest authored Gogo before actual Play")
		var marker := FileAccess.open("res://.godot/core01-restart",FileAccess.WRITE)
		marker.store_string("restart")
		marker.close()
	else: await play("main")
	check(interface.get_edited_scene_root().get_child_count()==0,"native editor scene has no transient managed output persisted")
	# Stop/Inspector notifications and queued native rendering cleanup must finish
	# before the isolated editor exits; assertion success alone is not shutdown.
	await settle()
	await wait(0.3)
	finish()
func finish() -> void:
	print("CORE01_EDITOR_ASSERTIONS ",checks," failed=",failed)
	if not failed: print("CORE01_EDITOR_OK")
	get_tree().quit(1 if failed else 0)

func completion_proof(buffer: CodeEdit,source: String) -> void:
	buffer.text = source
	buffer.set_caret_line(buffer.get_line_count()-1)
	buffer.set_caret_column(buffer.get_line(buffer.get_line_count()-1).length())
	buffer.begin_complex_operation()
	buffer.insert_text_at_caret("\n# CORE01 source undo proof\n")
	buffer.end_complex_operation()
	check(buffer.text.contains("# CORE01 source undo proof"),"native authored buffer edit")
	buffer.undo()
	check(buffer.text==source,"native source edit undo preserves call-site source")
	buffer.redo()
	check(buffer.text.contains("# CORE01 source undo proof"),"native source edit redo")
	buffer.text = source
	await wait()

func component_id_completion(buffer: CodeEdit, source: String) -> void:
	var probe := source+'\nconst ActualID=preload("../native_id.gd")\nfunc named_probe()->Element:\n    return <ActualID id="live_native" />\nfunc named_use():\n    self.live_native.\n'
	buffer.text=probe
	buffer.set_caret_line(buffer.get_line_count()-2)
	buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
	await wait()
	buffer.request_code_completion(true)
	await until(func():return not buffer.get_code_completion_options().is_empty(),"CORE03 actual typed ID popup")
	var options:=buffer.get_code_completion_options()
	check(options.any(func(item):return item.insert_text=="id") and options.any(func(item):return item.insert_text=="queue_free()"),"CORE03 unsaved typed ID Script property and native method suggestions")
	buffer.cancel_code_completion()
	var entry_id: int=buffer.get_instance_id()
	buffer.symbol_lookup.emit("live_native",buffer.get_caret_line(),buffer.get_caret_column())
	check(buffer.get_line(buffer.get_caret_line()).contains('id="live_native"'),"CORE03 actual symbol lookup selects authored ID line")
	probe=source+'\nconst ActualID=preload("../native_id.gd")\nfunc named_probe()->Element:\n    return <ActualID id'
	buffer.text=probe
	buffer.set_caret_line(buffer.get_line_count()-1)
	buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
	await wait()
	buffer.request_code_completion(true)
	await until(func():return not buffer.get_code_completion_options().is_empty(),"CORE03 actual native collision popup")
	options=buffer.get_code_completion_options()
	var selected:=-1
	var declaration:=-1
	for i in range(options.size()):
		if str(options[i].display_text).contains("native property via spread"): selected=i
		if str(options[i].display_text).contains("Declare component variable"): declaration=i
	check(selected>=0 and declaration>=0 and buffer.text==probe and plugin._services.entries[entry_id].hint.contains('{...{"id": value}}'),"CORE03 immediate reserved/native collision distinction without popup source mutation")
	if selected>=0:
		buffer.set_code_completion_selected_index(selected)
		await RenderingServer.frame_post_draw
		check(get_tree().root.get_texture().get_image().save_png("res://core03-id-completion.png")==OK,"CORE03 actual native completion/hint capture")
		buffer.confirm_code_completion()
		await wait()
		var changed:=buffer.text
		check(changed.ends_with('<ActualID {...{"id": ""}}') and buffer.has_selection() and buffer.get_selected_text()=='""',"CORE03 selected native spread inserts editable value with native caret selection")
		buffer.undo()
		check(buffer.text==probe,"CORE03 native spread insertion is one undo")
		buffer.redo()
		check(buffer.text==changed,"CORE03 native spread insertion redo")
	buffer.text=source+'\nfunc named_signal():\n    render_co'
	buffer.set_caret_line(buffer.get_line_count()-1)
	buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
	await wait()
	buffer.request_code_completion(true)
	await until(func():return not buffer.get_code_completion_options().is_empty(),"CORE03 signal popup")
	check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="render_complete"),"CORE03 generated signal is a live source member before save")
	buffer.cancel_code_completion()
	buffer.text=source+'\nfunc duplicate_id()->Element:return <Node><Node id="duplicate_member" /><Node id="duplicate_member" /></Node>\n'
	await until(func():return not plugin._services.entries[entry_id].pending,"CORE03 live declaration analysis")
	var records: Array=plugin._services.entries[entry_id].records
	check(records.any(func(item):return item.message.contains("conflict") or item.message.contains("GGX")),"CORE03 malformed/conflicting live declarations give authored diagnostics")
	buffer.text=source
	await wait()

func native_key(key: int, unicode: int=0, ctrl: bool=false) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.unicode=unicode
	event.ctrl_pressed=ctrl
	event.pressed=true
	Input.parse_input_event(event)
	await wait(0.06)
	event=event.duplicate()
	event.pressed=false
	Input.parse_input_event(event)
	await wait(0.03)
func component_authoring_regressions(buffer: CodeEdit, source: String) -> void:
	var text: String='extends Node2D\nfunc view():return <Node id="outer_node"><Node /></Node>\n'
	buffer.text=text
	buffer.set_caret_line(1)
	buffer.set_caret_column(text.split("\n")[1].find('<Node ')+5)
	buffer.select(1,text.split("\n")[1].find('<Node ')+1,1,text.split("\n")[1].find('<Node ')+5)
	buffer.grab_focus()
	await wait()
	DisplayServer.clipboard_set("Node2D")
	await native_key(KEY_V,0,true)
	var changed:=text.replace('<Node id=','<Node2D id=').replace('</Node>','</Node2D>')
	check(buffer.text==changed,"CORE03 #238 paired native tag edit preserves ID declaration and self-closing child")
	await native_key(KEY_Z,0,true)
	check(buffer.text==text,"CORE03 paired rename remains one native undo")
	await native_key(KEY_Y,0,true)
	check(buffer.text==changed,"CORE03 paired rename remains one native redo")
	buffer.text='extends Node2D\nlayout const <Box><Region /></Box>\nfunc view():return <Bo />\n'
	buffer.set_caret_line(2)
	buffer.set_caret_column(buffer.get_line(2).find('<Bo')+3)
	await wait()
	buffer.request_code_completion(true)
	await until(func():return not buffer.get_code_completion_options().is_empty(),"CORE03 #237 preset/import popup")
	var options:=buffer.get_code_completion_options()
	var selected:=-1
	for i in range(options.size()):
		var data=options[i].get("default_value")
		if data is Dictionary and data.get("imports",[]).any(func(item):return item.path.ends_with('/runtime/node/box.gd')): selected=i
	check(selected>=0 and options.any(func(item):return str(item.display_text).contains("layout preset")),"CORE03 actual preset is distinct from importable native component")
	if selected>=0:
		var original:=buffer.text
		var alias: String=options[selected].default_value.imports[0].alias
		buffer.set_code_completion_selected_index(selected)
		buffer.confirm_code_completion()
		await wait()
		var imported:=buffer.text
		check(alias!="Box" and imported.contains('const '+alias+' = preload(') and imported.contains('<'+alias+' />') and imported.contains('layout const <Box>'),"CORE03 #237 import uses noncolliding alias without overwriting preset")
		buffer.undo()
		check(buffer.text==original,"CORE03 preset/import completion one undo")
		buffer.redo()
		check(buffer.text==imported,"CORE03 preset/import completion redo")
	buffer.text=source
	await wait()
