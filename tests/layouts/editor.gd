@tool
extends EditorPlugin
const ImportParser=preload("res://addons/estragon/compiler/parser.gd")
const ImportSource=preload("res://addons/estragon/compiler/source.gd")
const ImportModel=preload("res://addons/estragon/compiler/model.gd")
var interface: EditorInterface
var plugin: EditorPlugin
var checks := 0
var failed := false
func _enter_tree() -> void:
	interface = get_editor_interface()
	run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	print("EL02_EDITOR_CHECK ",label,": ",ok)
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
		if item.path=="res://app/Layouts.gogo" and value!=null and value.is_visible_in_tree(): return value
	return null
func game_ready() -> bool:
	var file := "res://.godot/el02-game.json"
	if not FileAccess.file_exists(file): return false
	var parser := JSON.new()
	return parser.parse(FileAccess.get_file_as_string(file))==OK and parser.data is Dictionary and not parser.data.is_empty()
func play(mode: String) -> void:
	await settle()
	var file := "res://.godot/el02-game.json"
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	if mode=="main": interface.play_main_scene()
	else: interface.play_current_scene()
	if await until(game_ready,"actual native EL02 game"):
		var result = JSON.parse_string(FileAccess.get_file_as_string(file))
		check(result.ok and result.clicks==2 and result.selected==false and result.identity,mode+" actual rendered layout game and native input at two sizes")
	interface.stop_playing_scene()
	await until(func(): return not interface.is_playing_scene(),"game stops")
func run() -> void:
	if not await until(ready,"installed addon ready",120000): finish(); return
	var prefs := interface.get_editor_settings()
	prefs.set_setting("run/auto_save/save_before_running",false)
	prefs.set_setting("text_editor/behavior/files/autosave_interval_secs",0)
	if prefs.has_setting("run/window_placement/game_embed_mode"): prefs.set_setting("run/window_placement/game_embed_mode",-1)
	interface.open_scene_from_path("res://app/Layouts.tscn")
	await until(func(): return interface.get_edited_scene_root()!=null and interface.get_edited_scene_root().scene_file_path=="res://app/Layouts.tscn","authored scene opens")
	await settle()
	await inspector_proof()
	check(interface.get_edited_scene_root().get_script().resource_path=="res://app/generated/Layouts.gd","real native authored EL02 scene imports")
	if not FileAccess.file_exists("res://.godot/el02-restart"):
		await plugin._navigation.open("res://app/Layouts.gogo")
		await until(func(): return code()!=null,"exact associated source CodeEdit opens")
		await settle()
		var buffer := code()
		var source := buffer.text
		await completion_proof(buffer,source)
		source=await preset_import_proof(buffer,source)
		source=await paired_name_proof(buffer,source)
		buffer=await paired_lifecycle_proof(buffer,source)
		check(buffer.syntax_highlighter!=null,"native Gogo highlighter attached to actual EL02 source")
		var output := "res://app/generated/Layouts.gd"
		for mode in ["current","main"]:
			var bytes := FileAccess.get_file_as_bytes(output)
			var maps := FileAccess.get_file_as_bytes(output+".map.json")
			var timestamp := FileAccess.get_modified_time(output)
			var uid := FileAccess.get_file_as_bytes(output+".uid") if FileAccess.file_exists(output+".uid") else PackedByteArray()
			var cached = load(output)
			var topology := source.replace('<Side /> <Footer','<Body /> <Footer')
			var conflict := source.replace('<Side /> <Footer','<Side width="10px" /> <Footer')
			var illegal := source+'\nfunc bad(): App = null\n'
			var typed := source+'\nfunc el02_bad() -> Node2D: return 12\n'
			for broken in [topology,conflict,illegal,typed]:
				print("EL02_EXPECTED_PLAY_REJECTION_BEGIN")
				buffer.text = broken
				if mode=="main": interface.play_main_scene()
				else: interface.play_current_scene()
				await wait(0.8)
				check(not interface.is_playing_scene() and not plugin.last_report.ok and str(plugin.last_report.diagnostics).contains("app/Layouts.gogo:"),mode+" invalid unsaved EL02 blocks stale Play with authored diagnostic")
				check(FileAccess.get_file_as_bytes(output)==bytes and FileAccess.get_file_as_bytes(output+".map.json")==maps and FileAccess.get_modified_time(output)==timestamp and (not FileAccess.file_exists(output+".uid") or FileAccess.get_file_as_bytes(output+".uid")==uid) and load(output)==cached,mode+" invalid EL02 retains code/map/UID/timestamp/cached Script")
				print("EL02_EXPECTED_PLAY_REJECTION_END")
			buffer.text = source+"\n# EL02 repaired latest source\n"
			await play(mode)
			check(FileAccess.get_file_as_string("res://app/Layouts.gogo").contains("# EL02 repaired latest source"),mode+" repair saves latest authored Gogo before actual Play")
		var marker := FileAccess.open("res://.godot/el02-restart",FileAccess.WRITE)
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
	print("EL02_EDITOR_ASSERTIONS ",checks," failed=",failed)
	if not failed: print("EL02_EDITOR_OK")
	get_tree().quit(1 if failed else 0)

func inspector_field(property: String) -> EditorProperty:
	for node in interface.get_inspector().find_children("*","EditorProperty",true,false):
		if node.get_edited_property()==property: return node
	return null
func inspector_proof() -> void:
	var scene := interface.get_edited_scene_root()
	var node = preload("res://addons/estragon/runtime/node/grid.gd").new()
	node.columns = ["100px","1fr"]
	node.areas = ["Part Part"]
	scene.add_child(node)
	node.owner = scene
	interface.inspect_object(node)
	await until(func(): return inspector_field("direction")!=null,"native Grid inherited direction Inspector")
	var manager := get_undo_redo()
	var history := manager.get_history_undo_redo(manager.get_object_history_id(node))
	check(node.direction=="grid" and inspector_field("direction")!=null,"Inspector sees real Grid mode")
	inspector_field("direction").property_changed.emit("direction","column","",false)
	await wait()
	check(node.direction=="column" and node.areas==["Part Part"] and history.undo() and node.direction=="grid" and history.redo() and node.direction=="column","native Grid Inspector mode edit/undo/redo retains topology")
	history.undo()
	var packed := PackedScene.new()
	check(packed.pack(node)==OK and ResourceSaver.save(packed,"res://inspected-grid.tscn")==OK,"native inspected Grid saves")
	var reloaded = load("res://inspected-grid.tscn").instantiate()
	check(reloaded.direction=="grid" and reloaded.columns==["100px","1fr"] and reloaded.areas==["Part Part"],"Grid mode and topology survive scene reload")
	reloaded.free()
	interface.inspect_object(scene)
	scene.remove_child(node)
	node.free()
	await wait()
func completion_proof(buffer: CodeEdit,source: String) -> void:
	buffer.text = 'extends Node2D\nlayout const <Example><Region /></Example>\nfunc view(): return <Reg />\n'
	buffer.set_caret_line(2)
	buffer.set_caret_column(24)
	await wait()
	buffer.request_code_completion(true)
	await until(func(): return not buffer.get_code_completion_options().is_empty(),"actual layout preset completion popup")
	var before := buffer.text
	var selected := -1
	var options := buffer.get_code_completion_options()
	for i in range(options.size()):
		if str(options[i].insert_text)=="Region": selected = i
	check(selected>=0,"popup offers lexical layout Region")
	if selected>=0:
		buffer.set_code_completion_selected_index(selected)
		buffer.confirm_code_completion()
		await wait()
		check(buffer.text.contains("<Region />"),"native completion inserts layout binding")
		buffer.undo()
		check(buffer.text==before,"layout completion is one undo")
		buffer.redo()
		check(buffer.text.contains("<Region />"),"layout completion redo")
	buffer.text = source
	await wait()

func preset_import_popup(buffer: CodeEdit, text: String, label: String, alias: String, declaration: String) -> String:
	buffer.text=text
	buffer.set_caret_line(buffer.get_line_count()-1)
	var column:=buffer.get_line(buffer.get_line_count()-1).find("§")
	buffer.remove_text(buffer.get_line_count()-1,column,buffer.get_line_count()-1,column+1)
	buffer.set_caret_column(column)
	await wait()
	var before:=buffer.text
	buffer.request_code_completion(true)
	await until(func(): return not buffer.get_code_completion_options().is_empty(),"#237 actual component popup")
	var selected:=-1
	var options:=buffer.get_code_completion_options()
	for i in range(options.size()):
		if str(options[i].display_text).contains(label) and str(options[i].insert_text)==alias: selected=i
	check(selected>=0,"#237 popup offers actual "+label+" as "+alias)
	check(buffer.text==before,"#237 requesting candidates never edits presets/imports")
	buffer.cancel_code_completion()
	check(buffer.text==before,"#237 cancel writes nothing")
	if selected<0:return before
	buffer.request_code_completion(true)
	await until(func(): return not buffer.get_code_completion_options().is_empty(),"#237 popup reopens")
	options=buffer.get_code_completion_options()
	selected=-1
	for i in range(options.size()):
		if str(options[i].display_text).contains(label) and str(options[i].insert_text)==alias:selected=i
	if selected<0:check(false,"#237 candidate survives repeat request");return before
	buffer.set_code_completion_selected_index(selected)
	if alias=="Box" and not FileAccess.file_exists("res://issue237-box-popup.png"):
		await RenderingServer.frame_post_draw
		check(interface.get_base_control().get_viewport().get_texture().get_image().save_png("res://issue237-box-popup.png")==OK,"#237 actual Box popup capture saved")
	buffer.confirm_code_completion()
	await wait()
	var accepted:=buffer.text
	check(accepted.contains('<'+alias+' />') and (declaration.is_empty() or accepted.count(declaration)==1),"#237 accept inserts exact tag and actual relative preload")
	var parsed=ImportParser.new(ImportSource.new(before)).parse()
	var preserved:=true
	for part in parsed.parts:
		if part is ImportModel.Layout: preserved=preserved and accepted.contains(before.substr(part.span.start.index,part.span.end.index-part.span.start.index))
	check(preserved,"#237 acceptance preserves every authored preset declaration")
	buffer.undo()
	check(buffer.text==before,"#237 tag plus import is one undo")
	buffer.redo()
	check(buffer.text==accepted,"#237 tag plus import redo restores exact edit")
	var compiled=preload("res://addons/estragon/compiler/compiler.gd").compile(accepted,"res://app/Layouts.gogo","res://app/generated/Layouts.gd")
	check(compiled.ok,"#237 accepted source compiles with original presets intact")
	return accepted
func preset_import_proof(buffer: CodeEdit, source: String) -> String:
	var prefix:='extends Node2D\nconst Element=preload("../../addons/estragon/runtime/composition/element.gd")\n'
	# Paths here are replaced with the direct installed addon by the existing collector.
	var regions:='layout const <Side>\n    <Top height="200px"/>\n    <Content direction="column"/>\n</Side>\n'
	var body:='func view():\n    return <Bo§ />'
	var declaration:='const Box = preload("../../addons/estragon/runtime/node/box.gd")\n'
	await preset_import_popup(buffer,prefix+regions+body,"EstragonBox","Box",declaration)
	var explicit:='const PanelBox=preload("../../addons/estragon/runtime/node/box.gd")\n'
	var accepted:=await preset_import_popup(buffer,prefix+explicit+regions+body,"EstragonBox","PanelBox","")
	check(accepted.count('runtime/node/box.gd')==1,"#237 genuine explicit alias acceptance adds no duplicate import")
	await preset_import_popup(buffer,prefix+'layout const <Side><Box /></Side>\n'+body,"EstragonBox","EstragonBox",declaration.replace('const Box','const EstragonBox'))
	await preset_import_popup(buffer,prefix+explicit+regions+'func view():\n    var PanelBox: int=0\n    return <Bo§ />',"EstragonBox","Box",declaration)
	await preset_import_popup(buffer,prefix+'layout const <App><Top /></App>\nfunc view():\n    return <Gr§ />',"EstragonGrid","Grid",declaration.replace('const Box','const Grid').replace('box.gd','grid.gd'))
	await preset_import_popup(buffer,prefix+'const ImportCard=preload("ImportCard.gd")\nlayout const <Side><ImportCard /></Side>\nfunc view():\n    return <Imp§ />',"Gogo Component","ImportCardComponent",'const ImportCardComponent = preload("ImportCard.gd")\n')
	# Exercise the real Tools action before and after completion on the same buffer.
	var missing:=prefix+regions+'func view():\n    return <Box />'
	for cached in [false,true]:
		buffer.text=missing
		buffer.set_caret_line(buffer.get_line_count()-1)
		buffer.set_caret_column(buffer.get_line(buffer.get_line_count()-1).find("Box")+3)
		await wait()
		if cached:
			buffer.request_code_completion(true)
			await until(func():return not buffer.get_code_completion_options().is_empty(),"#237 cache before Tools action")
			buffer.cancel_code_completion()
		plugin._services.add_missing_imports()
		check(buffer.text.count(declaration)==1 and buffer.text.contains(regions),"#237 Tools repairs unbound Box with cached="+str(cached))
		buffer.undo()
		check(buffer.text==missing,"#237 Tools import is one undo")
		buffer.redo()
		check(buffer.text.count(declaration)==1,"#237 Tools import redo")
	var bound:=prefix+'layout const <Box><Top /></Box>\nfunc view():\n    return <Box><Top /></Box>'
	buffer.text=bound
	buffer.set_caret_line(buffer.get_line_count()-1)
	buffer.set_caret_column(buffer.get_line(buffer.get_line_count()-1).length())
	await wait()
	plugin._services.add_missing_imports()
	check(buffer.text==bound,"#237 Tools never imports declared/visible preset Box")
	buffer.request_code_completion(true)
	await wait()
	buffer.cancel_code_completion()
	plugin._services.add_missing_imports()
	check(buffer.text==bound,"#237 cached Tools never imports visible preset Box")
	# Actual repaired gallery Play below uses Box selected through the same popup.
	var lines:=source.split("\n")
	for i in range(lines.size()-1,-1,-1):
		if lines[i].begins_with("const Box = preload("):lines.remove_at(i)
	var subject:="\n".join(lines)+'\nfunc issue237_component():\n    return <Bo§ />'
	var chosen:=await preset_import_popup(buffer,subject,"EstragonBox","Box",declaration)
	check(chosen.contains('const Box = preload(') and chosen.contains('<Box />'),"#237 actual gallery completion prepared for current/main Play")
	buffer.text=chosen
	await wait()
	return chosen

func rename_key(key: int, unicode: int = 0, ctrl: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.unicode = unicode
	event.ctrl_pressed = ctrl
	event.pressed = true
	Input.parse_input_event(event)
	await wait(0.06)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await wait(0.03)
func name_selection(buffer: CodeEdit, text: String, start: int, length: int) -> void:
	buffer.text = text
	var first := preload("res://addons/estragon/editor/tag_edit.gd").point(text,start)
	var last := preload("res://addons/estragon/editor/tag_edit.gd").point(text,start+length)
	buffer.set_caret_line(last.x)
	buffer.set_caret_column(last.y)
	buffer.select(first.x,first.y,last.x,last.y)
	buffer.grab_focus()
func paired_name_proof(buffer: CodeEdit, source: String) -> String:
	var text := 'extends Node2D
func view():
    return <Node name="outer"><Node>same</Node><Node /></Node> # untouched
'
	for closing in [false,true]:
		var start := text.rfind('</Node>')+2 if closing else text.find('<Node ')+1
		name_selection(buffer,text,start,4)
		await wait()
		for character in 'Node2D': await rename_key(0,character.unicode_at(0))
		var expected := text.replace('<Node name=','<Node2D name=')
		expected = expected.left(expected.rfind('</Node>'))+'</Node2D>'+expected.substr(expected.rfind('</Node>')+7)
		check(buffer.text==expected,"#238 native continuous typing mirrors only structural partner, closing="+str(closing))
		check(buffer.get_caret_column()==preload("res://addons/estragon/editor/tag_edit.gd").point(expected,start+6+(2 if closing else 0)).y,"#238 earlier partner preserves active caret")
		await rename_key(KEY_Z,0,true)
		check(buffer.text==text,"#238 one native undo restores both names for continuous typing")
		await rename_key(KEY_Y,0,true)
		check(buffer.text==expected,"#238 native redo restores only paired rename")
	# Paste and empty intermediate edits use the original pair, never a name search.
	var simple := 'extends Node2D
func view(): return <Node><Node /></Node>
'
	name_selection(buffer,simple,simple.find('<Node>')+1,4)
	await wait()
	DisplayServer.clipboard_set('Node2D')
	await rename_key(KEY_V,0,true)
	check(buffer.text==simple.replace('<Node>','<Node2D>').replace('</Node>','</Node2D>'),"#238 single-name paste is paired")
	await rename_key(KEY_Z,0,true)
	check(buffer.text==simple,"#238 paste plus partner is one undo")
	name_selection(buffer,simple,simple.rfind('</Node>')+2,4)
	await wait()
	await rename_key(KEY_BACKSPACE)
	check(buffer.text==simple.replace('</Node>','</>'),"#238 empty active name never empties partner")
	for character in 'Node2D': await rename_key(0,character.unicode_at(0))
	check(buffer.text==simple.replace('<Node>','<Node2D>').replace('</Node>','</Node2D>'),"#238 original pair survives deleted whole closing name")
	await rename_key(KEY_Z,0,true)
	check(buffer.text==simple,"#238 delete whole name then type replacement is one rename undo")
	# Native context menu retains its own paste operation inside one transaction.
	name_selection(buffer,simple,simple.find('<Node>')+1,4)
	await wait()
	DisplayServer.clipboard_set('Node2D')
	buffer.get_menu().id_pressed.emit(TextEdit.MENU_PASTE)
	await wait()
	check(buffer.text==simple.replace('<Node>','<Node2D>').replace('</Node>','</Node2D>'),"#238 native context-menu paste synchronizes only the matched name")
	buffer.undo()
	check(buffer.text==simple,"#238 native context-menu paste and partner undo together")
	# A preexisting mismatch, self-closing tag and GDScript string have no partner.
	for specimen in ['extends Node2D
func view(): return <Node></Node2D>','extends Node2D
func view(): return <Node />','extends Node2D
var literal="<Node></Node>"']:
		var start: int = specimen.find('<Node')+1
		name_selection(buffer,specimen,start,4)
		await wait()
		DisplayServer.clipboard_set('Node2D')
		await rename_key(KEY_V,0,true)
		check(buffer.text==specimen.left(start)+'Node2D'+specimen.substr(start+4),"#238 invalid/self-closing/literal source receives native edit only")
	# Mere reload/programmatic replacement must never repair a mismatch.
	buffer.text = simple.replace('</Node>','</Node2D>')
	await wait()
	check(buffer.text==simple.replace('</Node>','</Node2D>'),"#238 programmatic text replacement does not synchronize")
	# Real native edits at structurally distinct nested/layout/expression pairs.
	for specimen in [
		'extends Node2D\nfunc view(): return <Node><Node><Node /></Node></Node>',
		'extends Node2D\nlayout const <Root><Node></Node><Other /></Root>',
		'extends Node2D\nfunc view(): return <Node data={<Node></Node>}><Other /></Node>',
		'extends Node2D\nfunc view(): return <Node\n name="unchanged"\n><Other /></Node>']:
		var start: int = specimen.find('<Node>')+1
		if specimen.contains('<Node><Node>'): start = specimen.find('<Node>',start+4)+1
		if start==0: start = specimen.find('<Node\n')+1
		name_selection(buffer,specimen,start,4)
		await wait()
		DisplayServer.clipboard_set('Node2D')
		await rename_key(KEY_V,0,true)
		var expected: String = specimen.left(start)+'Node2D'+specimen.substr(start+4)
		# The next closer is the selected inner pair in the first three cases;
		# the multiline fourth has a self-closing child and its own final closer.
		var close: int = expected.find('</Node>',start)
		expected = expected.left(close)+'</Node2D>'+expected.substr(close+7)
		check(buffer.text==expected,"#238 native exact paired edits in nested/layout/attribute/multiline markup")
		await rename_key(KEY_Z,0,true)
		check(buffer.text==specimen,"#238 structural edit undo preserves all untouched bytes")
	# Individual deletes mirror in both directions; delimiters terminate tracking.
	var deleting := 'extends Node2D\nfunc view(): return <Node2D></Node2D>'
	name_selection(buffer,deleting,deleting.rfind('</Node2D>')+8,0)
	buffer.deselect()
	await wait()
	await rename_key(KEY_BACKSPACE)
	check(buffer.text==deleting.replace('<Node2D>','<Node2>').replace('</Node2D>','</Node2>'),"#238 native backspace mirrors a single closing-name character")
	await rename_key(KEY_Z,0,true)
	check(buffer.text==deleting,"#238 single deletion undo restores exact original pair")
	name_selection(buffer,deleting,deleting.find('<Node2D>')+1,0)
	buffer.deselect()
	await wait()
	await rename_key(KEY_DELETE)
	check(buffer.text==deleting.replace('<Node2D>','<ode2D>').replace('</Node2D>','</ode2D>'),"#238 native forward delete mirrors opening-name character")
	# Decline ambiguous multi-caret edits; normal native editing still works.
	var multiple := 'extends Node2D\nfunc view(): return <Node></Node>\n# marker'
	name_selection(buffer,multiple,multiple.find('<Node>')+5,0)
	buffer.deselect()
	buffer.add_caret(2,8)
	await wait()
	await rename_key(0,88)
	check(buffer.text==multiple.replace('<Node>','<NodeX>')+'X',"#238 multiple native carets do not mirror an ambiguous edit")
	buffer.remove_secondary_carets()
	for variant in range(4):
		var collision: bool = variant%2==1
		var closing: bool = variant>=2
		var prefix := 'extends Node2D\nconst Element=preload("../../addons/estragon/runtime/composition/element.gd")\n'
		var regions := 'layout const <Side><Box /></Side>\n' if collision else 'layout const <Side><Top /><Content /></Side>\n'
		var before := prefix+regions+'func view(): return <Bo><Node /></Bo>'
		name_selection(buffer,before,before.rfind('</Bo>')+4 if closing else before.find('<Bo>')+3,0)
		buffer.deselect()
		await wait()
		buffer.request_code_completion(true)
		await until(func():return not buffer.get_code_completion_options().is_empty(),"#238 paired native component popup")
		var alias := 'EstragonBox' if collision else 'Box'
		var options := buffer.get_code_completion_options()
		var selected := -1
		for option in range(options.size()):
			if str(options[option].display_text).contains('EstragonBox') and options[option].insert_text==('/'+alias if closing else alias):selected=option
		check(selected>=0 and buffer.text==before,"#238 paired popup uses actual #237 import alias without edits")
		buffer.cancel_code_completion()
		check(buffer.text==before,"#238 canceled paired completion never changes either name")
		buffer.request_code_completion(true)
		await wait()
		if selected>=0:
			buffer.set_code_completion_selected_index(selected)
			buffer.confirm_code_completion()
			await wait()
			var accepted := buffer.text
			var declaration := 'const '+alias+' = preload("../../addons/estragon/runtime/node/box.gd")\n'
			check(accepted==before.replace('extends Node2D\n','extends Node2D\n'+declaration).replace('<Bo>','<'+alias+'>').replace('</Bo>','</'+alias+'>'),"#238 completion imports final alias and synchronizes paired name atomically")
			buffer.undo()
			check(buffer.text==before,"#238 one native completion undo restores both names and import")
			buffer.redo()
			check(buffer.text==accepted,"#238 completion redo restores exact paired alias and import")
			check(preload("res://addons/estragon/compiler/compiler.gd").compile(accepted,"res://app/Layouts.gogo","res://app/generated/Layouts.gd").ok,"#238 paired accepted source compiles")
	# Retain a real native rename in the actual gallery source used by Play below.
	var subject := source+'\nfunc issue238_component():\n    return <Node><Node /></Node>\n'
	name_selection(buffer,subject,subject.rfind('<Node>')+1,4)
	await wait()
	DisplayServer.clipboard_set('Node2D')
	await rename_key(KEY_V,0,true)
	var accepted := buffer.text
	check(accepted==subject.replace('<Node><Node /></Node>','<Node2D><Node /></Node2D>'),"#238 native paired rename retained in actual current/main Play source")
	await RenderingServer.frame_post_draw
	check(interface.get_base_control().get_viewport().get_texture().get_image().save_png("res://issue238-paired-name.png")==OK,"#238 actual paired-name editor capture saved")
	return accepted

func paired_lifecycle_proof(buffer: CodeEdit, source: String) -> CodeEdit:
	# A stale accepted completion must not edit an inactive authored tab.
	var inactive := 'extends Node2D\nfunc view(): return <Bo></Bo>'
	name_selection(buffer,inactive,inactive.find('<Bo>')+3,0)
	buffer.deselect()
	await wait()
	# Ordinary .gd editor receives its normal native edit, never the Gogo service.
	interface.edit_script(load("res://godot_button.gd"))
	await wait()
	buffer.request_code_completion(true)
	await wait()
	var selected := -1
	var offered := buffer.get_code_completion_options()
	for index in range(offered.size()):
		if str(offered[index].display_text).contains("EstragonBox") and offered[index].insert_text=="Box": selected=index
	check(selected>=0,"#238 stale completion fixture has a genuine cached component candidate")
	if selected>=0: buffer.set_code_completion_selected_index(selected)
	buffer.get("estragon_accept").call(false)
	check(buffer.text==inactive,"#238 inactive authenticated buffer declines stale acceptance without edits")
	buffer.text = source
	var native = interface.get_script_editor().get_current_editor().get_base_editor()
	check(native is CodeEdit and not plugin._services.entries.has(native.get_instance_id()),"#238 ordinary .gd editor remains unauthenticated")
	if native is CodeEdit:
		var original: String = native.text
		var text := 'extends Node2D\nvar literal="<Node></Node>"'
		name_selection(native,text,text.find('<Node>')+1,4)
		await wait()
		DisplayServer.clipboard_set('Node2D')
		await rename_key(KEY_V,0,true)
		check(native.text==text.replace('<Node>','<Node2D>'),"#238 native .gd edits never mirror markup-like strings")
		native.text = original
		native.tag_saved_version()
	await plugin._navigation.open("res://app/Layouts.gogo")
	await until(func(): return code()!=null,"#238 return to authenticated Gogo buffer")
	buffer = code()
	buffer.text = source
	await wait()
	var services = plugin._services
	var native_menu := buffer.get_menu()
	var addon: String = plugin.get_script().resource_path.get_base_dir()+"/plugin.cfg"
	interface.set_plugin_enabled(addon,false)
	check(not is_instance_valid(services) and buffer.get_script()==null and native_menu.id_pressed.get_connections().any(func(connection):return connection.callable.get_object()==buffer),"#238 disable clears pairing state and owned input/menu/completion callbacks")
	var disabled := 'extends Node2D\nfunc view(): return <Node></Node>'
	name_selection(buffer,disabled,disabled.find('<Node>')+1,4)
	await wait()
	DisplayServer.clipboard_set('Node2D')
	await rename_key(KEY_V,0,true)
	check(buffer.text==disabled.replace('<Node>','<Node2D>'),"#238 disabled addon never synchronizes edits")
	buffer.text = source
	interface.set_plugin_enabled(addon,true)
	plugin = null
	await until(ready,"#238 addon reenabled")
	await plugin._navigation.open("res://app/Layouts.gogo")
	await until(func():return code()!=null,"#238 reenabled buffer reauthenticated")
	buffer = code()
	check(buffer.get_script()==preload("res://addons/estragon/editor/completion_edit.gd") and plugin._services.entries.has(buffer.get_instance_id()),"#238 reenable installs one authenticated editor bridge")
	name_selection(buffer,disabled,disabled.rfind('</Node>')+2,4)
	await wait()
	DisplayServer.clipboard_set('Node2D')
	await rename_key(KEY_V,0,true)
	check(buffer.text==disabled.replace('Node>','Node2D>'),"#238 synchronization works after addon reenable")
	buffer.text = source
	await wait()
	return buffer
