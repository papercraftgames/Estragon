@tool
extends EditorPlugin

const Profile = preload("res://addons/estragon/editor/profile.tres")
const Session = preload("session.gd")
const Host := "res://app/Host.gogo"
const Published := "res://app/generated/Host.gd"
var interface: EditorInterface
var addon: EditorPlugin
var bridge := Session.new()
var mode := OS.get_environment("HOT01_MODE")
var result := {}
var failed := false
var save_event_ms := 0
var profile_saves := false
var save_cpu := {}

func _enter_tree() -> void:
	interface = get_editor_interface()
	add_debugger_plugin(bridge)
	run.call_deferred()

func _exit_tree() -> void:
	remove_debugger_plugin(bridge)

func check(ok: bool, text: String) -> void:
	print("HOT01_CHECK ",text,": ",ok)
	failed = failed or not ok

func wait_for(test: Callable, text: String, milliseconds := 12000) -> bool:
	var deadline := Time.get_ticks_msec()+milliseconds
	while Time.get_ticks_msec()<deadline:
		if test.call(): return true
		await get_tree().create_timer(0.03).timeout
	check(false,text)
	return false

func addon_ready() -> bool:
	for candidate in get_tree().root.find_children("*","EditorPlugin",true,false):
		if candidate.get_script()!=null and candidate.get_script().resource_path.ends_with("/estragon/editor/plugin.gd"):
			addon = candidate
			return addon.last_report.get("ok",false) and not addon._extensions_pending
	return false

func action(root: Node, title: String, neighbor := "") -> Dictionary:
	for popup in root.find_children("*","PopupMenu",true,false):
		var item := -1
		var other := neighbor.is_empty()
		for index in range(popup.item_count):
			if popup.get_item_text(index)==title: item = index
			if popup.get_item_text(index)==neighbor: other = true
		if other and item>=0: return {"menu":popup,"index":item}
	return {}

func set_sync(enabled: bool) -> bool:
	var item := action(get_tree().root,"Synchronize Script Changes")
	if item.is_empty(): return false
	if item.menu.is_item_checked(item.index)!=enabled:
		item.menu.id_pressed.emit(item.menu.get_item_id(item.index))
	return item.menu.is_item_checked(item.index)==enabled

func settled() -> bool:
	return not addon._filesystem_busy() and not addon._rescan_pending and addon._timer.is_stopped()

func save_edit(path: String, replacement: Array) -> bool:
	if not await wait_for(settled,"prior build and filesystem scan settle"): return false
	await get_tree().create_timer(0.25).timeout
	await addon._navigation.open(path)
	var scripts := interface.get_script_editor()
	var script_editor := scripts.get_current_editor()
	if script_editor==null: return false
	var code := script_editor.get_base_editor() as CodeEdit
	if code==null or addon._highlighter_association._path(script_editor,code,false)!=path: return false
	if not code.text.contains(replacement[0]): return false
	var expected := code.text.replace(replacement[0],replacement[1])
	code.text = expected
	var item := action(scripts,"Save","Save All")
	if item.is_empty(): return false
	if profile_saves:
		Profile.reset()
		save_cpu = _cpu()
	save_event_ms = Time.get_ticks_msec()
	item.menu.id_pressed.emit(item.menu.get_item_id(item.index))
	return await wait_for(func(): return FileAccess.get_file_as_string(path)==expected,"stock Script File > Save writes Gogo")

func request(session: EditorDebuggerSession, label: String, may_fail := false) -> Dictionary:
	bridge.responses.erase(label)
	session.send_message("hot01:probe",[label])
	var deadline := Time.get_ticks_msec()+9000
	while Time.get_ticks_msec()<deadline:
		if bridge.responses.has(label): return bridge.responses[label]
		if not session.is_active(): break
		await get_tree().process_frame
	if not may_fail: check(false,"game responds to "+label)
	return {}

func finish() -> void:
	if interface.is_playing_scene(): interface.stop_playing_scene()
	result.mode = mode
	result.failed = failed
	var file := FileAccess.open("res://.godot/hot01-editor.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result))
	file.close()
	if not failed: print("HOT01_EDITOR_OK")
	get_tree().quit(1 if failed else 0)

func run() -> void:
	if not await wait_for(addon_ready,"direct-Yarn addon completes startup",45000):
		if addon!=null: print("HOT01_BUILD ",addon.last_report)
		finish(); return
	if mode=="product":
		if OS.get_environment("HOT01_DEMO")=="1": await demo()
		else: await production()
		finish(); return
	# Historical probes explicitly exercise native Script reload, independently
	# of the production path which keeps running Scripts intact.
	if addon.get("_live_view")!=null: addon._live_view.set_enabled(false)
	check(set_sync(mode=="stock"),"stock Sync Script Changes setting selected in isolated editor")
	interface.play_main_scene()
	if not await wait_for(func(): return not bridge.ready.is_empty(),"local game establishes native debugger session",20000): finish(); return
	var session := bridge.get_session(bridge.ready.session)
	result.before = bridge.ready.state
	check(session.is_active() and result.before.value=="Typxed" and result.before.focus and result.before.page==3 and result.before.listeners==1,"live input writes model and caret, navigation and binding exist before edit")
	var saved_at := Time.get_ticks_msec()
	var old := FileAccess.get_file_as_string(Published)
	var edit := [" / Host one"," / Host two"] if mode=="literal" else ["Host one","Host two"]
	var good := await save_edit(Host,edit)
	check(good,"native Gogo editor saves the render helper edit")
	if not good: finish(); return
	if not await wait_for(func(): return addon.last_report.ok and FileAccess.get_file_as_string(Published)!=old and FileAccess.get_file_as_string(Published).contains("Host two"),"saved literal is published by the normal addon path"): finish(); return
	result.publish_ms = Time.get_ticks_msec()-saved_at
	if mode=="stock":
		result.after = await request(session,"stock")
	else:
		var dependencies := [] if mode=="literal" else [["Base","Base one","Base two"],["Leaf"," one"," two"]]
		for change in dependencies:
			if not await save_edit("res://app/"+change[0]+".gogo",[change[1],change[2]]):
				check(false,"stock editor saves "+change[0]); finish(); return
			var output_path: String = "res://app/generated/"+change[0]+".gd"
			if not await wait_for(func(): return addon.last_report.ok and FileAccess.get_file_as_string(output_path).contains(change[2]),"dependency publishes "+change[0]): finish(); return
		result.reload = await request(session,"reload")
		var expected_errors := [OK] if mode=="literal" else [OK,OK,OK]
		check(result.reload.get("reload_errors",[])==expected_errors,"targeted keep-state reload returns OK for each changed Script")
		if mode in ["fresh","literal"]: result.after = await request(session,"replace")
		else: result.after = await request(session,"refresh")
		var expected_helper := "Base one / Import one / Host two" if mode=="literal" else "Base two / Import two / Host two"
		var expected_leaf := "Leaf one" if mode=="literal" else "Leaf two"
		check(result.after.get("helper","")==expected_helper and result.after.get("leaf_text","")==expected_leaf,"existing scheduler paints the changed view")
	result.observed_ms = Time.get_ticks_msec()-saved_at
	var after: Dictionary = result.after
	for key in ["pid","host","input","native_input","button","leaf","value","page","focus","caret","listeners"]:
		check(after.has(key) and after[key]==result.before[key],"before/after retains "+key)
	result.exercise = await request(session,"exercise",true)
	result.exercise_session_active = session.is_active()
	if not result.exercise.is_empty():
		result.input_worked = str(result.exercise.value).contains("z") and result.exercise.count==1 and result.exercise.listeners==1
	else:
		result.input_worked = false
	if mode in ["fresh","literal"] and result.input_worked:
		result.continuation = await request(session,"continuation",true)
		result.continuation_session_active = session.is_active()
		result.continuation_breaked = session.is_breaked()
	print("HOT01_OBSERVATION ",JSON.stringify(result))
	interface.stop_playing_scene()
	await wait_for(func(): return not session.is_active(),"stop clears the native debugger session")
	finish()

func save_revision(session: EditorDebuggerSession, path: String, old: String, new: String, revision: int, timeout := 12000) -> bool:
	if not await save_edit(path,[old,new]): return false
	var start := save_event_ms
	if not await wait_for(func(): return addon._live_view.status.begins_with("Live View revision %d applied"%revision),"automatic production revision %d acknowledged"%revision,timeout):
		print("HOT01_PRODUCTION_STATUS ",addon._live_view.status," debugger_paused=",session.is_breaked())
		return false
	var committed := Time.get_ticks_msec()-start
	var cpu := _cpu_delta(save_cpu,_cpu()) if profile_saves else {}
	var stages: Dictionary = Profile.snapshot() if profile_saves else {}
	var build: Dictionary = addon.last_report.get("work",{}).duplicate()
	var timing: Dictionary = addon.last_report.get("timing",{}).duplicate()
	var frame := await request(session,"observe")
	if frame.is_empty(): return false
	var work: Dictionary = addon._live_view.last_result.duplicate()
	var shown: int = work.get("draw_observed_at_ms",0)
	result.samples.append({"commit_ms":committed,"frame_ms":Time.get_ticks_msec()-start,"draw_ms":shown-start if shown>0 else null,"build":build,"timing":timing,"work":work,"cpu_to_ack":cpu,"profile":stages})
	return true

func demo() -> void:
	if not await wait_for(settled,"GogoDemo editor settles",45000): return
	await play_product("main")
	if not await wait_for(func(): return not bridge.ready.is_empty() and "connected" in addon._live_view.status,"GogoDemo runs and pairs",50000): return
	var session := bridge.get_session(bridge.ready.session)
	var before: Dictionary = bridge.ready.state
	result.before = before
	result.samples = []
	check(before.text=="x" and before.focus and before.caret==1,"stock input updates the original GogoDemo binding")
	Profile.set_enabled(true)
	profile_saves = true
	var home := "res://app/Screens/Home.gogo"
	var imported := "res://app/Screens/NamedComponents.gogo"
	if not await save_revision(session,home,"Estragon App:","Estragon App updated:",1,55000): return
	var heading := await request(session,"heading")
	check(heading.get("heading")=="Estragon App updated:","actual Home Save reaches the first rendered frame")
	var source := FileAccess.get_file_as_string(imported)
	check(source.contains("NAMED COMPONENTS / CORE-03"),"original imported view label is present")
	Profile.reset()
	var cpu_before := _cpu()
	var saved_at := Time.get_ticks_msec()
	check(external_write(imported,source.replace("NAMED COMPONENTS / CORE-03","NAMED COMPONENTS / updated")),"external imported edit writes saved bytes")
	interface.get_resource_filesystem().scan()
	if not await wait_for(func(): return addon._live_view.status.begins_with("Live View revision 2 applied"),"imported GogoDemo revision applies",55000):
		print("HOT01_DEMO_STATUS ",addon._live_view.status)
		return
	var cpu := _cpu_delta(cpu_before,_cpu())
	var stages := Profile.snapshot()
	var after := await request(session,"imported")
	var observed: int = addon._live_view.last_result.get("draw_observed_at_ms",0)
	result.external_sample = {"draw_ms":observed-saved_at if observed>0 else null,"cpu_to_ack":cpu,"profile":stages,"build":addon.last_report.work,"timing":addon.last_report.timing}
	profile_saves = false
	Profile.set_enabled(false)
	result.after = after
	check(after.get("imported")=="NAMED COMPONENTS / updated","actual imported edit reaches the original view")
	for key in ["pid","home","input","text","caret","focus","heading_id","imported_id","button"]:
		check(after.get(key)==before[key],"GogoDemo retains "+key)
	check((await request(session,"click")).get("clicks")==1,"native pointer reaches the retained app-positioned Button 2 once")

func production() -> void:
	if not await wait_for(settled,"native editor is settled before Play",30000): return
	interface.get_editor_settings().set_setting("text_editor/behavior/files/auto_reload_scripts_on_external_change",true)
	var native_sync := action(get_tree().root,"Synchronize Script Changes")
	check(set_sync(true),"start with stock Script synchronization enabled")
	await play_product("main")
	if not await wait_for(func(): return not bridge.ready.is_empty(),"local game establishes its observer session",40000): return
	if not await wait_for(func(): return "connected" in addon._live_view.status,"addon pairs local Play automatically"):
		print("HOT01_PRODUCTION_STATUS ",addon._live_view.status)
		return
	var session := bridge.get_session(bridge.ready.session)
	var before: Dictionary = bridge.ready.state
	result.before = before
	result.samples = []
	check(before.value=="Typxed" and before.page==3 and before.focus and before.caret==4,"native input and navigation before live changes")
	check(not native_sync.menu.is_item_checked(native_sync.index),"stock sync paused before accepted Gogo saves")
	if OS.get_environment("HOT01_BASELINE")=="1":
		check(await save_edit(Host,["Body one","Body two"]),"stock Save writes the body text edit")
		await wait_for(func(): return "restart required" in addon._live_view.status,"merged main refuses the body-only change")
		result.baseline_status = addon._live_view.status
		check((await request(session,"observe")).get("body")=="Body one","the actual game retains the old text body")
		return
	var leaf := "res://app/Leaf.gogo"
	if OS.get_environment("HOT01_REVIEW")=="1" or OS.get_environment("HOT01_REVIEW_BASELINE")=="1":
		check(await review_corrections(session,leaf,before),"review sequence completes")
		return
	if OS.get_environment("HOT01_SCALING")=="1":
		await measure_scaling(session,leaf)
		return
	if not await save_revision(session,Host,"Host caption one","Host caption two",1): check(false,"Host literal revision completes"); return
	check((await request(session,"observe")).get("caption")=="Host caption two","single literal on the Callable-owning Host visibly updates")
	if not await save_revision(session,leaf,"Leaf one","Leaf two",2): check(false,"imported literal revision completes"); return
	if not await save_revision(session,leaf,"160.0","210.0",3): check(false,"length revision completes"); return
	if not await save_revision(session,leaf,"#112233","#557799",4): check(false,"style revision completes"); return
	var rows_before: Array = before.rows
	var alpha := '<Text key="a" name="A" text="Alpha" />'
	var beta := '<Text key="b" name="B" text="Beta" />'
	var gamma := '<Text key="c" name="C" text="Gamma" />'
	var separator := "\n\t\t\t"
	var original_rows := alpha+separator+beta
	var reordered_rows := beta+separator+gamma+separator+alpha
	if not await save_revision(session,Host,original_rows,reordered_rows,5): check(false,"keyed insertion and reorder complete"); return
	var after := await request(session,"observe")
	result.after = after
	var rows_after: Array = after.get("rows",[])
	check(rows_after.size()==3 and rows_after[0]==rows_before[1] and rows_after[1][0]=="C" and rows_after[2]==rows_before[0],"added and reordered keyed Text rows retain identities")
	check(after.get("leaf_text")=="Leaf two" and after.get("leaf_width")==210.0 and after.get("leaf_background")=="#557799","saved imported view updates text, style and width")
	for key in ["pid","host","input","native_input","button","leaf","value","page","focus","caret","listeners","binding"]:
		check(after.has(key) and after[key]==before[key],"live revision retains "+key)
	var exercise := await request(session,"exercise")
	result.exercise = exercise
	check(exercise.get("value")=="Typxzed" and exercise.get("count")==1 and exercise.get("listeners")==1,"input and named handler work once after repeated live updates")
	var continuation := await request(session,"continuation")
	check(continuation.get("value")==43 and not session.is_breaked(),"unchanged application-owned captured Callable remains executable")
	var revision: int = addon._live_view._workspace.serial()
	check(await save_edit(leaf,["Leaf two","Leaf two"]),"stock Script save repeats the same bytes")
	await get_tree().create_timer(0.8).timeout
	check(addon._live_view._workspace.serial()==revision,"unchanged save sends no revision")
	var leaf_script := "res://app/generated/Leaf.gd"
	var native_before := load(leaf_script)
	var bytes := FileAccess.get_file_as_bytes(leaf_script)
	var map := FileAccess.get_file_as_bytes(leaf_script+".map.json")
	if not await save_edit(leaf,['<Text name="LeafText"','<MissingHotComponent name="LeafText"']): check(false,"invalid source save occurs"); return
	await wait_for(func(): return not addon.last_report.ok,"invalid Gogo build rejects")
	check((await request(session,"observe")).get("leaf_text")=="Leaf two" and addon._live_view._workspace.serial()==revision,"invalid source leaves the last accepted game view")
	check(FileAccess.get_file_as_bytes(leaf_script)==bytes and FileAccess.get_file_as_bytes(leaf_script+".map.json")==map and load(leaf_script)==native_before,"invalid save preserves published GDScript, map and native Script identity")
	if not await save_revision(session,leaf,'<MissingHotComponent name="LeafText" text="Leaf two"','<Text name="LeafText" text="Leaf fix"',6): check(false,"repair replaces the invalid save"); return
	if not await save_edit(leaf,["Import one","Import unsupported"]): check(false,"ordinary method change saved"); return
	await wait_for(func(): return "restart required" in addon._live_view.status,"ordinary method change requires restart")
	check((await request(session,"observe")).get("leaf_text")=="Leaf fix" and addon._live_view._workspace.serial()==6,"unsupported change never mutates the running game")
	# Restore the unsupported portion and remove a row through the existing
	# native external-source notification path. Close the clean tabs first to
	# keep the restart check independent of Godot's disk-conflict UI.
	var scripts := interface.get_script_editor()
	var close_all := action(scripts,"Close All","Close")
	if close_all.is_empty(): check(false,"stock Close All command is available"); return
	close_all.menu.id_pressed.emit(close_all.menu.get_item_id(close_all.index))
	if not await wait_for(func(): return scripts.get_open_script_editors().is_empty(),"stock Close All releases the saved Gogo buffers"): return
	for path in [leaf,Host]:
		var source := FileAccess.get_file_as_string(path)
		var updated := source.replace("Import unsupported","Import one") if path==leaf else source.replace(reordered_rows,beta+separator+gamma)
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(updated)
		file.close()
	interface.get_resource_filesystem().scan()
	await wait_for(func(): return addon._live_view.status.begins_with("Live View revision 7 applied"),"external saved removal is acknowledged")
	var removed := await request(session,"observe")
	result.removed = removed
	check(rows_after.size()==3 and removed.get("rows")==rows_after.slice(0,2),"removed keyed Text row frees without replacing the retained rows")
	if OS.get_environment("HOT01_REVISED")=="1":
		var passed: bool = await revised(session)
		check(passed,"all revised authored edit stages complete")
		if not passed: return
	interface.stop_playing_scene()
	await wait_for(func(): return not session.is_active() and addon._live_view._token.is_empty(),"stop clears the active pairing")
	check(native_sync.menu.is_item_checked(native_sync.index),"stock Script synchronization restored")
	addon._live_view.set_enabled(false)
	bridge.ready.clear()
	interface.open_scene_from_path("res://tests/hot_reload/game.tscn")
	if not await wait_for(func(): return interface.get_edited_scene_root()!=null,"native current scene opens"): return
	var play_at := Time.get_ticks_msec()
	await play_product("current")
	await wait_for(func(): return not bridge.ready.is_empty(),"ordinary debug Play works after opt-out and restart",40000)
	result.warm_play_ready_ms = Time.get_ticks_msec()-play_at
	check(addon._live_view._token.is_empty(),"opt-out launches without a live pairing")
	if not bridge.ready.is_empty():
		check(bridge.ready.state.pid!=before.pid and bridge.ready.state.leaf_text=="Leaf fix","restart sees latest successfully compiled project")
	interface.stop_playing_scene()

func review_corrections(session: EditorDebuggerSession, leaf: String, before: Dictionary) -> bool:
	var baseline := OS.get_environment("HOT01_REVIEW_BASELINE")=="1"
	check(not before.lazy_cached,"lazy screen is genuinely absent from the runtime cache")
	if not await save_revision(session,leaf,' background_color="#112233"',"",1): return false
	var omitted := await request(session,"observe")
	var clean_color = load("res://app/generated/Leaf.gd").new()
	var text_type: Script = clean_color.get_script().get_script_constant_map().Text
	clean_color.free()
	var clean: Node = text_type.new()
	check(omitted.leaf_background!=clean.background_color if baseline else omitted.leaf_background==clean.background_color,
		"explicit omission retains stale color in baseline or matches native default after correction")
	clean.free()
	check(omitted.leaf_text_id==before.leaf_text_id,"omission retains native Text identity")
	if not await save_edit("res://app/Lazy.gogo",["Lazy one","Lazy two"]): return false
	if not await wait_for(func(): return ("no retained Script" if baseline else "Lazy.gd") in addon._live_view.status,"unloaded boundary status"): return false
	var epoch: int = addon._live_view._workspace.serial()
	if not await save_edit(Host,["Host caption one","Host caption two"]): return false
	if baseline:
		if not await wait_for(func(): return addon._live_view._workspace.serial()>epoch and "no retained Script" in addon._live_view.status,"unloaded edit poisons next revision on baseline"): return false
	else:
		if not await wait_for(func(): return addon._live_view._workspace.serial()>epoch and addon._live_view.status.contains("applied"),"mounted update advances while lazy screen is deferred"): return false
	var observed := await request(session,"observe")
	check(observed.caption==("Host caption one" if baseline else "Host caption two") and not observed.lazy_cached,
		"mounted screen outcome and no speculative lazy Script load")
	var loaded := await request(session,"lazy_open")
	check(loaded.lazy_text=="Lazy two","first ordinary lazy load uses validated disk publication")
	if baseline: return true
	if not await save_edit("res://app/Lazy.gogo",["Lazy two","Lazy three"]): return false
	if not await wait_for(func(): return "differs from the launch contract" in addon._live_view.status,"later edit cannot patch against a newly loaded baseline"): return false
	check((await request(session,"observe")).lazy_text=="Lazy two","newly loaded screen retains its resident implementation")
	if not await save_edit("res://app/Lazy.gogo",["Lazy three","Lazy one"]): return false
	if not await wait_for(func(): return "Disk is back to the launch version" in addon._live_view.status,"lazy source reversion reports the resident boundary"): return false
	check((await request(session,"lazy_open")).lazy_text=="Lazy two","revisiting a resident lazy Script after disk reversion keeps its version")
	var next: int = addon._live_view._workspace.serial()+1
	if not await save_revision(session,leaf,'width={160.0}', 'width={160.0} background_color="#335566"',next): return false
	check((await request(session,"observe")).leaf_background=="#335566","ordinary Save adds explicit paint")
	await request(session,"paint_imperatively")
	if not await save_revision(session,leaf,' background_color="#335566"',"",next+1): return false
	var preserved := await request(session,"observe")
	check(preserved.leaf_background=="#114455" and preserved.leaf_text_id==before.leaf_text_id,
		"imperative paint and native identity survive declarative omission")
	if not await save_edit(leaf,["Import one","Import blocked"]): return false
	if not await wait_for(func(): return "restart required" in addon._live_view.status,"incompatible Leaf is withheld"): return false
	if not await save_edit(Host,["Host caption two","Dependent edit"]): return false
	if not await wait_for(settled,"dependent save settles"): return false
	check((await request(session,"observe")).caption=="Host caption two","Host waits for incompatible retained Leaf dependency")
	if not await save_revision(session,leaf,"Import blocked","Import one",next+2): return false
	check((await request(session,"observe")).caption=="Dependent edit","repair resumes dependent edit")
	if not await coalesced_review(session): return false
	if not await paused_review(session): return false
	if Engine.get_version_info().minor==7 and not await stock_buffer_review(): return false
	return await external_buffer_review(session)

func coalesced_review(session: EditorDebuggerSession) -> bool:
	var scripts := interface.get_script_editor()
	var close_all := action(scripts,"Close All","Close")
	close_all.menu.id_pressed.emit(close_all.menu.get_item_id(close_all.index))
	if not await wait_for(func(): return scripts.get_open_script_editors().is_empty(),"release tabs before rapid external edits"): return false
	var original := FileAccess.get_file_as_string(Host)
	var serial: int = addon._live_view._workspace.serial()
	for suffix in ["first","discarded","last"]:
		if not external_write(Host,original.replace("Dependent edit",suffix)) or not addon._compile(): return false
		check(addon._live_view._workspace.in_flight() and addon._live_view._workspace.serial()==serial+1,"one request remains in flight through saves")
	if not await wait_for(func(): return addon._live_view._workspace.serial()==serial+2 and addon._live_view.status.contains("applied"),"in-flight saves coalesce to latest revision"): return false
	check((await request(session,"observe")).caption=="last","final coalesced save reaches mounted screen")
	return true

func paused_review(session: EditorDebuggerSession) -> bool:
	var break_button: Button
	var continue_button: Button
	for button in get_tree().root.find_children("*","Button",true,false):
		if button.tooltip_text=="Break" and not button.disabled: break_button = button
		if button.tooltip_text=="Continue": continue_button = button
	if break_button==null or continue_button==null: return false
	break_button.pressed.emit()
	if not await wait_for(session.is_breaked,"stock debugger pauses the game"): return false
	var serial: int = addon._live_view._workspace.serial()
	var original := FileAccess.get_file_as_string(Host)
	if not external_write(Host,original.replace('"last"','"After pause"')) or not addon._compile(): return false
	check(addon._live_view._workspace.serial()==serial and addon._live_view._workspace.has_queued(),"validated revision remains queued while debugger is paused")
	continue_button.pressed.emit()
	if not await wait_for(func(): return addon._live_view._workspace.serial()==serial+1 and addon._live_view.status.contains("applied"),"queued revision applies on native debugger continuation"): return false
	check((await request(session,"observe")).caption=="After pause","resumed game draws the queued update")
	return true

func stock_buffer_review() -> bool:
	# The addon associates only .gogo tabs. This TextFile uses the same native
	# Script Editor and ordinary Save with no Gogo buffer reconciliation.
	var path := "res://tests/hot_reload/stock.txt"
	await addon._navigation.open(path)
	await get_tree().process_frame
	var scripts := interface.get_script_editor()
	var editor := scripts.get_current_editor()
	if editor==null: return false
	var code := editor.get_base_editor() as CodeEdit
	if code==null or not code.text.begins_with("Stock original"):
		check(false,"native stock TextFile opens in Script Editor")
		return false
	var original := code.text
	var timestamp := FileAccess.get_modified_time(path)
	if not same_timestamp_write(path,"Stock newer\n"): return false
	await addon._navigation.open(Host)
	await addon._navigation.open(path)
	check(FileAccess.get_modified_time(path)==timestamp and code.text==original,"stock TextFile reopens stale when the disk timestamp is unchanged")
	var save := action(scripts,"Save","Save All")
	if save.is_empty(): return false
	save.menu.id_pressed.emit(save.menu.get_item_id(save.index))
	check(FileAccess.get_file_as_string(path)==original,"stock Save can overwrite newer same-timestamp TextFile bytes")
	return true

func external_buffer_review(session: EditorDebuggerSession) -> bool:
	var scripts := interface.get_script_editor()
	await addon._navigation.open(Host)
	var original := FileAccess.get_file_as_string(Host)
	if not await wait_for(func():
		var editor := scripts.get_current_editor()
		return editor!=null and editor.get_base_editor() is CodeEdit and editor.get_base_editor().text==original,
		"native Host tab opens with current disk text"): return false
	var original_editor := scripts.get_current_editor()
	var original_code := original_editor.get_base_editor() as CodeEdit
	await addon._navigation.open("res://app/Lazy.gogo")
	var published := original.replace("After pause","External fresh")
	var timestamp := FileAccess.get_modified_time(Host)
	if not same_timestamp_write(Host,published): return false
	await addon._navigation.open(Host)
	if not await wait_for(func(): return FileAccess.get_modified_time(Host)==timestamp and original_code.text==published,
		"reopening an associated clean Gogo tab refreshes same-timestamp disk bytes"): return false
	if not await save_edit(Host,["External fresh","Saved fresh"]): return false
	interface.stop_playing_scene()
	if not await wait_for(func(): return not session.is_active() and addon._live_view._token.is_empty(),"stop clears the previous Play session"): return false
	bridge.ready.clear()
	interface.open_scene_from_path("res://tests/hot_reload/game.tscn")
	if not await wait_for(func(): return interface.get_edited_scene_root()!=null,"current scene opens after the external edit"): return false
	await play_product("current")
	if not await wait_for(func(): return not bridge.ready.is_empty(),"fresh Current Play starts after ordinary Save",40000): return false
	check(bridge.ready.state.caption=="Saved fresh","native Current Play renders the source saved after reopening")
	await addon._navigation.open(Host)
	var code := scripts.get_current_editor().get_base_editor() as CodeEdit
	if code==null: return false
	var saved := FileAccess.get_file_as_string(Host)
	code.text = saved.replace("Saved fresh","Unsaved buffer")
	var dirty := code.text
	var external := saved.replace("Saved fresh","External conflict")
	if not same_timestamp_write(Host,external): return false
	var allowed: bool = addon._build_sources()
	check(not allowed and "changed on disk" in str(addon.last_report.diagnostics),"Play save boundary reports dirty conflict")
	check(code.text==dirty and FileAccess.get_file_as_string(Host)==external,"dirty text and newer disk bytes both survive conflict")
	return true

func _cpu() -> Dictionary:
	var values := {}
	var tick_rate := int(OS.get_environment("HOT01_CLK_TCK"))
	if tick_rate<=0: return values
	var pids := {"editor":OS.get_process_id(),"game":bridge.ready.state.get("pid",0)}
	for process in pids:
		var file := FileAccess.open("/proc/%s/stat"%pids[process],FileAccess.READ)
		if file==null: continue
		var stat := file.get_line()
		var fields := stat.substr(stat.rfind(")")+2).split(" ",false)
		if fields.size()>12: values[process] = 1000.0*(int(fields[11])+int(fields[12]))/tick_rate
	return values

func _cpu_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var values := {}
	for process in before:
		if after.has(process): values[process] = after[process]-before[process]
	return values

func measure_scaling(session: EditorDebuggerSession, leaf: String) -> void:
	var previous := "Leaf one"
	Profile.set_enabled(true)
	profile_saves = true
	var idle := _cpu()
	await get_tree().create_timer(1.0).timeout
	result.idle_cpu_ms = _cpu_delta(idle,_cpu())
	for index in range(maxi(1,int(OS.get_environment("HOT01_SAMPLES")))):
		var updated := "Measured label "+str(index)
		if not await save_revision(session,leaf,previous,updated,index+1):
			check(false,"scaling sample applies")
			return
		previous = updated
	Profile.set_enabled(false)
	profile_saves = false
	var frame := await request(session,"observe")
	check(frame.get("leaf_text")==previous,"scaling edits reach the rendered game")
func revised(session: EditorDebuggerSession) -> bool:
	var revision: int = addon._live_view._workspace.serial()
	var unrelated := int(OS.get_environment("HOT01_UNAFFECTED"))
	if unrelated>0:
		if not await save_edit("res://app/Unrelated0.gogo",["Unrelated one","Unrelated incompatible"]): return false
		if not await wait_for(func(): return "Unrelated0.gogo" in addon._live_view.status,"unrelated code reports its retained boundary"): return false
	if not await save_revision(session,Host,"Body one","Body two",revision+1): return false
	check((await request(session,"observe")).get("body")=="Body two","literal body with a spread updates after an unrelated incompatible save")
	if unrelated>0:
		var build: Dictionary = result.samples[-1].build
		check(build.get("compiled")==1 and build.get("reused")==2+unrelated,"warm edit compiles only its own source")
	if not await save_revision(session,Host,'Recipe gap="4px"','Recipe gap="8px"',revision+2): return false
	check((await request(session,"observe")).get("preset_gap")=="8px","preset defaults update the mounted layout")
	if not await save_revision(session,Host,'width="100%">','width="75%">',revision+3): return false
	check((await request(session,"observe")).get("preset_width")=="75%","percent geometry updates")
	if not await save_revision(session,Host,'{...style}>Body two</Text>','{...style} background_color="#557799">{self.alternative + " / " + str(self.page)}</Text>',revision+4): return false
	check((await request(session,"observe")).get("body")=="Typxzed / 3","new computed text reads the retained model")
	if not await save_revision(session,Host,'value={self.value}','value={self.alternative}',revision+5): return false
	var rewired := await request(session,"rewired")
	check(rewired.get("value")=="Typxzed" and rewired.get("alternative","").contains("q") and rewired.get("body","").contains("q") and rewired.get("listeners")==1,"rewired Input updates only its new model endpoint and live computed text")
	check((await request(session,"continuation")).get("value")==43,"application continuation survives the compiled expression revisions")
	if not await save_revision(session,Host,' background_color="#557799">{self.alternative + " / " + str(self.page)}','>Body one',revision+6): return false
	var reverted := await request(session,"observe")
	check(reverted.get("body")=="Body one" and reverted.get("body_background")=="#112233","reversion and removed property restore the authored spread")
	var serial: int = addon._live_view._workspace.serial()
	var epoch: int = addon.build_count
	if not await save_edit(Host,["func build_view()","# A moved render location\nfunc build_view()"]): return false
	if not await wait_for(func(): return addon.build_count>epoch and settled(),"comment-only native build completes"): return false
	check(addon._live_view._workspace.serial()==serial,"moving authored lines sends no revision")
	result.revised = reverted
	if not cold_equivalence(): return false
	return await reject_multiple_roots(session)

func cold_equivalence() -> bool:
	var outputs: Array = addon.last_report.outputs.duplicate()
	var before := {}
	for output in outputs:
		var code: String = "res://"+output
		before[code] = [FileAccess.get_sha256(code),FileAccess.get_sha256(code+".map.json")]
	var serial: int = addon._live_view._workspace.serial()
	if not addon._compile(): return false
	var equal: bool = addon.last_report.outputs==outputs and addon.last_report.changed.is_empty()
	for code in before:
		equal = equal and before[code]==[FileAccess.get_sha256(code),FileAccess.get_sha256(code+".map.json")]
	check(equal and addon._live_view._workspace.serial()==serial,"full build agrees with warm GDScript and range maps without refreshing the game")
	return equal

func reject_multiple_roots(session: EditorDebuggerSession) -> bool:
	var scripts := interface.get_script_editor()
	var close_all := action(scripts,"Close All","Close")
	if close_all.is_empty(): return false
	close_all.menu.id_pressed.emit(close_all.menu.get_item_id(close_all.index))
	if not await wait_for(func(): return scripts.get_open_script_editors().is_empty(),"release saved buffers before simultaneous external edits"): return false
	var leaf := "res://app/Leaf.gogo"
	var source := FileAccess.get_file_as_string(leaf)
	var original := FileAccess.get_file_as_string(Host)
	if not source.contains("210.0"): return false
	var revision: int = addon._live_view._workspace.serial()
	if not external_write(leaf,source.replace("210.0",'str("invalid length")')): return false
	if not external_write(Host,original.replace("Body one","Candidate body")): return false
	interface.get_resource_filesystem().scan()
	if not await wait_for(func(): return addon._live_view.status.begins_with("Live View rejected revision"),"game rejects a late root before committing the valid root"): return false
	var rejected := await request(session,"observe")
	check(rejected.get("body")=="Body one" and rejected.get("leaf_width")==210.0,"multi-root rejection retains both old views")
	if not external_write(leaf,source): return false
	interface.get_resource_filesystem().scan()
	if not await wait_for(func(): return addon._live_view.status.begins_with("Live View revision %d applied"%(revision+2)),"repair applies the previously withheld root"): return false
	check((await request(session,"observe")).get("body")=="Candidate body","last acknowledged revision resumes after preflight failure")
	return true

func external_write(path: String, text: String) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file==null: return false
	file.store_string(text)
	file.close()
	return true

func same_timestamp_write(path: String, text: String) -> bool:
	var reference := ProjectSettings.globalize_path("user://hot01-reference")
	DirAccess.make_dir_recursive_absolute(reference.get_base_dir())
	var disk_path := ProjectSettings.globalize_path(path)
	var written := OS.execute("/usr/bin/touch",["-r",disk_path,reference])==0 and external_write(path,text) and OS.execute("/usr/bin/touch",["-r",reference,disk_path])==0
	if not written: check(false,"write external bytes with preserved disk timestamp")
	return written

func play_product(mode: String) -> void:
	if Engine.get_version_info().minor!=0:
		await get_tree().create_timer(0.2).timeout
		if mode=="main": interface.play_main_scene()
		else: interface.play_current_scene()
		return
	# The Linux driver delivers the stock shortcut outside the editor's GDScript
	# callback stack. This avoids older-engine progress-dialog re-entrancy.
	var request_file := FileAccess.open("res://.godot/hot01-play-"+mode,FileAccess.WRITE)
	request_file.close()
