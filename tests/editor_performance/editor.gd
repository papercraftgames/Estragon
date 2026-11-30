@tool
extends EditorPlugin
const Profile=preload("res://addons/estragon/editor/profile.tres")
const Navigation=preload("res://addons/estragon/editor/navigation.gd")
var interface: EditorInterface
var plugin: EditorPlugin
var checks:=0
var failed:=false
var data: Dictionary={}
var navigation
func _enter_tree():
    interface=get_editor_interface()
    navigation=Navigation.new(interface)
    run.call_deferred()
func check(test: bool,label: String):
    checks+=1
    print("EDIT_PERF_CHECK ",label,": ",test)
    failed=failed or not test
func wait(seconds: float=0.15): await get_tree().create_timer(seconds).timeout
func until(condition: Callable,label: String,timeout_ms: int=120000) -> bool:
    var deadline=Time.get_ticks_msec()+timeout_ms
    while Time.get_ticks_msec()<deadline:
        if condition.call(): return true
        await get_tree().process_frame
    check(false,label)
    return false
func ready() -> bool:
    for item in get_tree().root.find_children("*","EditorPlugin",true,false):
        if item!=self and item.get_script()!=null and item.get_script().resource_path.ends_with("/addons/estragon/editor/plugin.gd"): plugin=item
    return plugin!=null and plugin.last_report.get("ok",false) and not plugin._extensions_pending
func code() -> CodeEdit:
    var editor=interface.get_script_editor().get_current_editor()
    return editor.get_base_editor() as CodeEdit if editor!=null else null
func open(path: String) -> CodeEdit:
    if path.ends_with(".gd"): interface.edit_script(load(path))
    else: await navigation.open(path)
    await until(func(): return code()!=null,"native source editor opens")
    await wait(0.5)
    return code()
func snapshot() -> Dictionary:
    return Profile.snapshot() if plugin!=null else {"counts":{},"timings_us":{},"max_us":{}}
func reset(): Profile.reset()
func store(key: String,samples: Array):
    data[key]={"interaction_us":samples.duplicate(),"profile":snapshot(),"build_count":plugin.build_count if plugin!=null else 0}
    print("EDIT_PERF_PHASE ",key," ",JSON.stringify(data[key]))
    var checkpoint=FileAccess.open("res://edit-perf.json",FileAccess.WRITE)
    checkpoint.store_string(JSON.stringify(data))
    checkpoint.close()
func event(code: CodeEdit,kind: String,index: int,row: int):
    if kind=="click":
        var rect=code.get_rect_at_line_column(row,mini(14,code.get_line(row).length()))
        if rect.position.x<0: return
        var point=code.get_global_transform_with_canvas()*(Vector2(rect.position)+Vector2(3,rect.size.y*0.5))
        for down in [true,false]:
            var mouse=InputEventMouseButton.new()
            mouse.position=point; mouse.button_index=MOUSE_BUTTON_LEFT; mouse.pressed=down
            Input.parse_input_event(mouse)
    elif kind=="caret":
        code.set_caret_line(row)
        code.set_caret_column(mini(8+index%12,code.get_line(row).length()))
    elif kind=="selection":
        code.select(row,0,row,mini(20,code.get_line(row).length()))
        code.deselect()
        code.set_caret_column(mini(5+index%12,code.get_line(row).length()))
    elif kind=="scroll": code.scroll_vertical=float(row+index%4)
func benchmark(buffer: CodeEdit,key: String):
    buffer.grab_focus()
    if plugin==null: buffer.symbol_lookup_on_click=false
    var rows: Array=[]
    for row in range(buffer.get_line_count()):
        if buffer.get_line(row).contains("<Text"): rows.append(row)
    if rows.is_empty(): rows=[mini(3,buffer.get_line_count()-1)]
    buffer.scroll_vertical=rows[0]
    await wait()
    for kind in ["click","caret","selection","scroll"]:
        reset()
        var samples: Array=[]
        var builds=plugin.build_count if plugin!=null else 0
        for index in range(24):
            var start=Time.get_ticks_usec()
            event(buffer,kind,index,rows[index%mini(3,rows.size())])
            samples.append(Time.get_ticks_usec()-start)
            await get_tree().process_frame
        store(key+"/"+kind,samples)
        if OS.get_environment("EDIT_PERF_ASSERT")=="1":
            check(snapshot().counts.get("completion.index_miss",0)==0,"unchanged interaction reuses semantic revision "+key+kind)
            check(snapshot().counts.get("completion.declarations",0)==0,"unchanged interaction has no whole declaration analysis "+key+kind)
            check((plugin.build_count if plugin!=null else 0)==builds,"unchanged interaction does not build "+key+kind)
    reset()
    var builds=plugin.build_count if plugin!=null else 0
    await wait(0.8)
    store(key+"/idle",[])
    if plugin!=null and key.ends_with(".gogo"): check(plugin._services.entries.has(buffer.get_instance_id()),"real authenticated Gogo service callbacks "+key)
    check((plugin.build_count if plugin!=null else 0)==builds,"idle has no repeated compilation "+key)
func run():
    var enabled=OS.get_environment("EDIT_PERF_DISABLED")!="1"
    if enabled and not await until(ready,"installed addon ready"): finish(); return
    if not enabled: await wait(1)
    var prefs=interface.get_editor_settings()
    prefs.set_setting("text_editor/behavior/files/autosave_interval_secs",0)
    if not enabled:
        var extensions=str(prefs.get_setting("docks/filesystem/textfile_extensions"))
        prefs.set_setting("docks/filesystem/textfile_extensions",extensions+",gogo")
        get_tree().root.propagate_notification(EditorSettings.NOTIFICATION_EDITOR_SETTINGS_CHANGED)
        interface.get_resource_filesystem().scan()
        await until(func(): return not interface.get_resource_filesystem().is_scanning(),"disabled text file inventory")
    prefs.set_setting("run/auto_save/save_before_running",false)
    Profile.set_enabled(true)
    Profile.add("fixture.self_check")
    check(Profile.is_enabled() and Profile.snapshot().counts.get("fixture.self_check",0)==1,"opt-in profiler collects")
    data.environment={"os":OS.get_name(),"engine":Engine.get_version_info(),"processors":OS.get_processor_count(),"processor":OS.get_processor_name(),"renderer":RenderingServer.get_video_adapter_name(),"addon_enabled":enabled,"macos":"UNTESTED"}
    for path in ["res://app/Counter.gogo","res://app/Large.gogo","res://app/ordinary.gd"]:
        reset()
        var start=Time.get_ticks_usec()
        var buffer=await open(path)
        check(buffer!=null and buffer.text==FileAccess.get_file_as_string(path),"exact opened source "+path)
        store(path+"/cold",[Time.get_ticks_usec()-start])
        if buffer==null: check(false,"opened buffer"); finish(); return
        # Permit initial deferred syntax feedback, filesystem settling and warm-up.
        await wait(0.8)
        if plugin!=null and plugin._services.entries.has(buffer.get_instance_id()): plugin._services._hint(buffer.get_instance_id())
        await benchmark(buffer,path)
    if enabled:
        var buffer=await open("res://app/Large.gogo")
        # Repeated explicit completion remains measurable separately from caret.
        reset()
        var samples: Array=[]
        for index in range(3):
            buffer.set_caret_line(8); buffer.set_caret_column(buffer.get_line(8).length())
            var start=Time.get_ticks_usec()
            buffer.request_code_completion(true)
            samples.append(Time.get_ticks_usec()-start)
            buffer.cancel_code_completion()
            await get_tree().process_frame
        store("completion",samples)
        reset()
        var original=buffer.text
        buffer.set_caret_line(buffer.get_line_count()-1)
        buffer.set_caret_column(buffer.get_line(buffer.get_line_count()-1).length())
        for index in range(5): buffer.insert_text_at_caret("# edit "+str(index)+"\n")
        await wait(0.8)
        store("typing",[])
        check(buffer.text.begins_with(original),"rapid edits preserve unsaved source")
        buffer.text=original
        await wait(0.8)
        reset()
        var builds=plugin.build_count
        for path in ["res://app/Counter.gogo","res://app/Large.gogo","res://app/ordinary.gd","res://app/Large.gogo"]: await open(path)
        await wait(0.7)
        store("tabs",[])
        if OS.get_environment("EDIT_PERF_ASSERT")=="1": check(plugin.build_count==builds,"warm tab changes do not recompile project")
    Profile.set_enabled(false)
    finish()
func finish():
    Profile.set_enabled(false)
    data.ok=not failed
    data.checks=checks
    var file=FileAccess.open("res://edit-perf.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
    if not failed: print("EDIT_PERF_EDITOR_OK")
    get_tree().quit(1 if failed else 0)
