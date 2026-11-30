@tool
extends "res://tests/editor_refocus/editor.gd"
const Formatter=preload("res://addons/estragon/editor/formatter.gd")
func menu():
    for popup in get_tree().root.find_children("*","PopupMenu",true,false):
        for index in range(popup.item_count):
            if popup.get_item_text(index)=="Format Gogo / Auto Indent":return {"popup":popup,"index":index}
    return {}
func invoke(kind: String):
    code().grab_focus()
    if kind=="menu":
        var item=menu()
        check(not item.is_empty(),"native format menu exists")
        if not item.is_empty():item.popup.index_pressed.emit(item.index)
    else:
        for down in [true,false]:
            var key=InputEventKey.new()
            key.keycode=KEY_I;key.pressed=down
            key.ctrl_pressed=kind=="ctrl";key.meta_pressed=kind=="meta"
            get_tree().root.push_input(key,true)
func messy(text: String, many: bool) -> String:
    var rows=text.split("\n")
    for i in range(rows.size()):
        if rows[i].strip_edges().begins_with("<"):
            rows[i]=" "+rows[i].strip_edges()
            if not many:break
    return "\n".join(rows)
func operation(buffer: CodeEdit, text: String, label: String, kind: String, changed: bool, valid: bool=true):
    buffer.text=text
    await settle()
    buffer.grab_focus()
    var disk=FileAccess.get_file_as_string(plugin._services.entries[buffer.get_instance_id()].path)
    var version=buffer.get_version()
    var syntax=buffer.syntax_highlighter
    buffer.set_caret_line(mini(10,buffer.get_line_count()-1))
    buffer.set_caret_column(mini(12,buffer.get_line(buffer.get_caret_line()).length()))
    reset()
    var start=Time.get_ticks_usec()
    invoke(kind)
    var dispatch=Time.get_ticks_usec()-start
    await get_tree().process_frame
    var frame=Time.get_ticks_usec()-start
    var action_counts=snapshot().counts.duplicate()
    var result=plugin._services.last_format
    check(result.ok==valid and result.changed==changed,"format result "+label)
    var formatted=buffer.text
    if not changed:check(buffer.get_version()==version and buffer.text==text,"no-op/refusal keeps native text/history "+label)
    else:check(formatted!=text,"changed format edits current buffer "+label)
    var mutations=snapshot().counts.get("services.text_event",0)
    await wait(0.9)
    store(label,[frame])
    data[label].dispatch_us=dispatch
    data[label].modified_lines=result.edits.size() if result.ok else 0
    data[label].logical_events_during_action=mutations
    check(FileAccess.get_file_as_string(plugin._services.entries[buffer.get_instance_id()].path)==disk,"format never saves disk "+label)
    if OS.get_environment("EDIT_PERF_ASSERT")=="1":
        check(snapshot().counts.get("plugin.build",0)==0,"format unsaved text never builds saved project "+label)
        check(action_counts.get("services.text_event",0)==(1 if changed else 0),"at most one logical revision per format action "+label)
        check(snapshot().counts.get("completion.syntax_revision",0)<=1,"format feedback does not process semantic revisions per changed line "+label)
        if not changed:check(action_counts.get("format.native_mutation",0)==0,"no-op/refusal has no native patch operation "+label)
        if changed:check(action_counts.get("format.native_mutation",0)==result.edits.size(),"one native line mutation per changed row "+label)
        if label.ends_with("noop-1") or label.ends_with("noop-2"):check(action_counts.get("format.cache_hit",0)==1 and action_counts.get("format.parse",0)==0,"warm exact-source no-op skips structural parsing "+label)
        check(buffer.syntax_highlighter==syntax,"format preserves native highlighter identity "+label)
    data[label].indent_use_spaces=buffer.indent_use_spaces
    data[label].indent_size=buffer.indent_size
    checkpoint()
    if changed and OS.get_environment("EDIT_PERF_ASSERT")=="1":
        var v=buffer.get_version()
        reset()
        invoke("ctrl")
        check(buffer.text==formatted and buffer.get_version()==v and not plugin._services.last_format.changed,"repeat after changed format is an undo-free no-op "+label)
        check(snapshot().counts.get("format.parse",0)==0 and snapshot().counts.get("services.text_event",0)==0,"successful normalized snapshot seeds exact no-op cache "+label)
    if changed:
        buffer.undo()
        check(buffer.text==text,"one undo restores original "+label)
        buffer.redo()
        check(buffer.text==formatted,"one redo restores formatted "+label)
        await settle()
func focus_case(label: String):
    reset()
    var before=focus_events.size()
    cycle+=1
    FileAccess.open("res://focus-request.json",FileAccess.WRITE).store_string(JSON.stringify({"cycle":cycle,"path":label,"pid":OS.get_process_id()}))
    if not await until(func():return FileAccess.file_exists("res://focus-ack-%d"%cycle),"actual format focus controller",15000):return
    await settle()
    check(focus_events.slice(before).any(func(item):return item.kind=="out") and focus_events.slice(before).any(func(item):return item.kind=="in"),"actual format focus transition "+label)
    store(label,[])
    if OS.get_environment("EDIT_PERF_ASSERT")=="1":check(snapshot().counts.get("plugin.build",0)==0 and snapshot().counts.get("services.invalidate",0)==0 and snapshot().counts.get("plugin.filesystem_scan",0)==0,"settled format/refocus skips builds/invalidation/scans "+label)
func run():
    if not await until(ready,"addon ready"):finish();return
    var prefs=interface.get_editor_settings()
    prefs.set_setting("text_editor/behavior/indent/type",1)
    prefs.set_setting("text_editor/behavior/indent/size",4)
    prefs.set_setting("text_editor/behavior/files/autosave_interval_secs",0)
    prefs.set_setting("run/auto_save/save_before_running",false)
    data.environment={"engine":Engine.get_version_info(),"os":OS.get_name(),"cpu":OS.get_processor_name(),"renderer":RenderingServer.get_video_adapter_name(),"focus":"actual managed X11 application activation","macos":"UNTESTED"}
    Profile.set_enabled(true)
    var documents=[] if OS.get_environment("EDIT_FORMAT_SAVED_ONLY")=="1" else ["res://app/Counter.gogo","res://app/Large.gogo"]
    for path in documents:
        var buffer=await open(path)
        if buffer==null:finish();return
        buffer.indent_use_spaces=true;buffer.indent_size=4
        var canonical=Formatter.new().format_source(buffer.text,path,true,4).text
        for index in range(3):await operation(buffer,canonical,path+"/noop-"+str(index),["menu","ctrl","meta"][index],false)
        await operation(buffer,messy(canonical,false),path+"/small","ctrl",true)
        await operation(buffer,messy(canonical,true),path+"/many","menu",true)
        await focus_case(path+"/unsaved-format-refocus")
        await focus_case(path+"/unchanged-refocus")
        await operation(buffer,canonical+"\nfunc invalid( ->\n",path+"/invalid","meta",false,false)
        buffer.text=canonical
        await settle()
    # Keep the 240-node document for actual format measurements. Bound the
    # saved-change scenario to a retained one-child GGX; do not benchmark cold
    # large-script native validation repeatedly on the minimum engine.
    var buffer=await open("res://app/Large.gogo")
    var small="\n".join(Array(buffer.text.split("\n")).slice(0,9))+'\n        <Text text="saved formatting" />\n    </Entry>\n'
    buffer.text=messy(small,true)
    check(plugin._build_sources(),"prepare saved unformatted GGX with exact maps")
    await settle()
    var before=FileAccess.get_file_as_string("res://app/Large.gogo")
    await operation(buffer,before,"saved-sequence/format","menu",true)
    await focus_case("saved-sequence/unsaved-refocus")
    reset()
    var guard=preload("res://addons/estragon/editor/buffer_guard.gd")
    check(guard.save_and_verify(interface.get_script_editor(),plugin._highlighter_association._path.bind(false)).ok,"explicit user save persists formatted buffer")
    plugin._save_external_data()
    await settle()
    store("saved-sequence/necessary-build",[])
    check(snapshot().counts.get("plugin.build",0)==1 and snapshot().counts.get("build.validation",0)==1,"genuine saved format validates once despite reusable dependency syntax")
    check(plugin.last_report.ok,"saved formatted bytes pass native validation")
    var output="res://app/generated/Large.gd"
    var map=JSON.parse_string(FileAccess.get_file_as_string(output+".map.json"))
    check(map.sourceContent==buffer.text and map.generatedHash==FileAccess.get_file_as_string(output).sha256_text(),"saved format maps and generated bytes describe exact current source")
    await focus_case("saved-sequence/settled-refocus-0")
    await focus_case("saved-sequence/settled-refocus-1")
    data.focus_events=focus_events
    data.filesystem_events=filesystem_events
    code().queue_redraw()
    await RenderingServer.frame_post_draw
    check(get_tree().root.get_texture().get_image().save_png("res://edit-perf-editor.png")==OK,"native formatter capture")
    finish()
