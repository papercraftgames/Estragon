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
var identity=preload("res://addons/estragon/editor/highlighter_association.gd").new()
func _enter_tree():
    interface=get_editor_interface()
    navigation=Navigation.new(interface)
    identity._scripts=interface.get_script_editor()
    var version=Engine.get_version_info()
    identity._tested_adapter=version.major==4 and version.minor<=7
    run.call_deferred()
func check(test: bool,label: String):
    checks+=1
    print("EDIT_PERF_CHECK ",label,": ",test)
    failed=failed or not test
    if not data.has("checks"): data.checks=[]
    data.checks.append({"label":label,"passed":test})
    checkpoint()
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
    for attempt in range(3):
        if path.ends_with(".gd"): interface.edit_script(load(path))
        else: await navigation.open(path)
        await wait(0.5)
        var buffer=code()
        var editor=interface.get_script_editor().get_current_editor()
        if buffer!=null and identity._path(editor,buffer,false)==path: return buffer
    check(false,"native source editor opens exact authenticated path "+path)
    return null
func snapshot() -> Dictionary:
    return Profile.snapshot() if plugin!=null else {"counts":{},"timings_us":{},"max_us":{}}
func reset(): Profile.reset()
func store(key: String,samples: Array):
    data[key]={"interaction_us":samples.duplicate(),"profile":snapshot(),"build_count":plugin.build_count if plugin!=null else 0}
    print("EDIT_PERF_PHASE ",key," ",JSON.stringify(data[key]))
    checkpoint()
func checkpoint():
    var file=FileAccess.open("res://edit-perf.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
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
    var rows: Array=[]
    for row in range(buffer.get_line_count()):
        if buffer.get_line(row).contains("<Text"): rows.append(row)
    if rows.is_empty(): rows=[mini(3,buffer.get_line_count()-1)]
    buffer.scroll_vertical=rows[0]
    await wait()
    for kind in ["click","caret","selection","scroll"]:
        if plugin==null and kind=="click":
            data[key+"/click"]={"status":"BLOCKED","reason":"native addon-disabled synthetic click crashes pinned4.7; separate raw failures retained"}
            continue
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
    var empty_context=preload("res://addons/estragon/editor/lexical_context.gd").new()
    empty_context.update("")
    check(empty_context.context(0,0).mode=="gd","empty native buffer has one valid lexical line")
    Profile.set_enabled(true)
    Profile.add("fixture.self_check")
    check(Profile.is_enabled() and Profile.snapshot().counts.get("fixture.self_check",0)==1,"opt-in profiler collects")
    data.environment={"os":OS.get_name(),"engine":Engine.get_version_info(),"processors":OS.get_processor_count(),"processor":OS.get_processor_name(),"renderer":RenderingServer.get_video_adapter_name(),"addon_enabled":enabled,"macos":"UNTESTED"}
    if OS.get_environment("EDIT_PERF_KEYS_ONLY")=="1":
        var buffer=await open("res://app/Large.gogo")
        await wait(0.9)
        await native_typing(buffer)
        finish()
        return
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
        if OS.get_environment("EDIT_PERF_ASSERT")=="1":
            check(snapshot().counts.get("completion.syntax_revision",0)==0,"completion reuses typing analysis for unchanged revision")
            check(snapshot().counts.get("completion.layout_parse",0)==0,"ordinary GGX without layout declarations never runs layout parser")
        reset()
        var original=buffer.text
        buffer.set_caret_line(buffer.get_line_count()-1)
        buffer.set_caret_column(buffer.get_line(buffer.get_line_count()-1).length())
        for index in range(5): buffer.insert_text_at_caret("# edit "+str(index)+"\n")
        await wait(0.8)
        store("typing",[])
        if OS.get_environment("EDIT_PERF_ASSERT")=="1": check(snapshot().counts.get("completion.syntax_revision",0)==1,"burst edits coalesce to one exact syntax revision")
        check(buffer.text.begins_with(original),"rapid edits preserve unsaved source")
        buffer.text=original
        await wait(0.8)
        await native_typing(buffer)
        reset()
        var builds=plugin.build_count
        for path in ["res://app/Counter.gogo","res://app/Large.gogo","res://app/ordinary.gd","res://app/Large.gogo"]: await open(path)
        await wait(0.7)
        store("tabs",[])
        if OS.get_environment("EDIT_PERF_ASSERT")=="1": check(plugin.build_count==builds,"warm tab changes do not recompile project")
    if enabled and OS.get_environment("EDIT_PERF_ASSERT")=="1": await revision_proof()
    Profile.set_enabled(false)
    finish()
func finish():
    Profile.set_enabled(false)
    data.ok=not failed
    data.check_count=checks
    var file=FileAccess.open("res://edit-perf.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
    if not failed: print("EDIT_PERF_EDITOR_OK")
    get_tree().quit(1 if failed else 0)

func revision_proof():
    var buffer=await open("res://app/Large.gogo")
    var original=buffer.text
    var id=buffer.get_instance_id()
    var opening=original.find("<Entry ")
    var point=preload("res://addons/estragon/editor/tag_edit.gd").point(original,opening+6)
    buffer.set_caret_line(point.x)
    buffer.set_caret_column(point.y)
    buffer.grab_focus()
    var rename=InputEventKey.new()
    rename.keycode=KEY_X; rename.unicode=120; rename.pressed=true
    Input.parse_input_event(rename)
    await get_tree().process_frame
    check(buffer.text.contains("<Entryx ") and buffer.text.contains("</Entryx>"),"actual native tag-name key still mirrors its partner")
    plugin._services._flush_tag(id)
    buffer.undo()
    check(buffer.text==original,"paired native key edit is one undo")
    buffer.redo()
    check(buffer.text.contains("</Entryx>"),"paired native key redo retains partner")
    buffer.undo()
    buffer.text=original+"\nfunc broken( ->\n"
    await wait(0.9)
    check(not plugin._services.entries[id].records.is_empty(),"actual invalid edit publishes authored syntax diagnostics")
    buffer.text=original
    await wait(0.9)
    check(plugin._services.entries[id].records.is_empty(),"repair clears prior revision diagnostics")
    reset()
    buffer.text=original+"\nfunc broken( ->\n"
    buffer.text=original+"\n# final valid revision\n"
    await wait(0.9)
    check(plugin._services.entries[id].records.is_empty() and snapshot().counts.get("completion.syntax_revision",0)==1,"superseded analysis never publishes old diagnostics")
    buffer.text=original
    await wait(0.9)
    # Keep dependency/lifetime validation independent of cold compilation of
    # the large interaction fixture. Real tag keys and diagnostic revisions
    # above still use its exact measured source.
    original="extends Node2D\nvar lifecycle_value: int = 245\n"
    buffer.text=original
    check(plugin._build_sources(),"save small revision before dependency and lifecycle validation")
    original+='\nconst Dep = preload("Dep.gd")\nvar dep: Dep = Dep.new()\n'
    buffer.text=original
    var dependency=FileAccess.open("res://app/Dep.gogo",FileAccess.WRITE)
    dependency.store_string('extends RefCounted\nvar saved_field: String = "saved"\n')
    dependency.close()
    interface.get_resource_filesystem().scan()
    await get_tree().process_frame
    await until(func():return not interface.get_resource_filesystem().is_scanning(),"new dependency inventory")
    var dep=await open("res://app/Dep.gogo")
    var dep_source=dep.text
    dep.text=dep_source+"\nvar unsaved_field: String = \"fresh\"\n"
    await get_tree().process_frame
    buffer=await open("res://app/Large.gogo")
    buffer.text=original+"\nfunc dependency_probe():\n    self.dep.\n"
    buffer.set_caret_line(buffer.get_line_count()-2)
    buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
    buffer.request_code_completion(true)
    check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="unsaved_field"),"completion observes unsaved dependency field without saving or loading authored Script")
    buffer.cancel_code_completion()
    check(not plugin._services.entries[id].model._members("RefCounted",{}).has("unsaved_field"),"Script member caches never pollute native base metadata")
    buffer.text=original
    dep.text=dep_source
    await wait(0.9)
    buffer.text=original+"\nfunc hidden_broken( ->\n"
    await get_tree().process_frame
    await open("res://app/Counter.gogo")
    reset()
    await wait(0.8)
    check(plugin._services.entries[id].pending and snapshot().counts.get("completion.syntax_revision",0)==0,"hidden changed document keeps work pending without whole-document analysis")
    buffer.text=original
    await open("res://app/Large.gogo")
    await wait(0.9)
    check(not plugin._services.entries[id].pending and plugin._services.entries[id].records.is_empty(),"activation analyzes only latest hidden revision")
    var addon: String=plugin.get_script().resource_path.get_base_dir()+"/plugin.cfg"
    var handlers=buffer.caret_changed.get_connections().size()
    var timer=weakref(plugin._services._timer)
    interface.set_plugin_enabled(addon,false)
    await wait()
    check(buffer.caret_changed.get_connections().size()<handlers and (timer.get_ref()==null or timer.get_ref().is_stopped()),"disable removes owned callbacks and stops pending timers")
    plugin=null
    interface.set_plugin_enabled(addon,true)
    await until(ready,"re-enabled addon")
    buffer=await open("res://app/Large.gogo")
    await wait(0.9)
    check(buffer.caret_changed.get_connections().size()==handlers and plugin._services.entries.has(buffer.get_instance_id()),"reenable restores one service callback set and fresh caches")
    # The large document is the interaction fixture; save/Play transaction
    # regression has separate two-version suites. Keep this redundant save
    # boundary proof small instead of benchmarking cold 240-node compilation.
    buffer.text="extends Node2D\nvar latest_save: int = 245\n"
    await get_tree().process_frame
    check(plugin._build_sources(),"explicit save/build still validates native actual paths synchronously")
    check(FileAccess.get_file_as_string("res://app/Large.gogo")==buffer.text,"explicit build saves latest unsaved authored source")
    id=buffer.get_instance_id()
    buffer.grab_focus()
    var close_menu: PopupMenu
    var close_id := -1
    for menu in interface.get_script_editor().find_children("*","PopupMenu",true,false):
        for item in range(menu.item_count):
            if menu.get_item_text(item) in ["Close","Close Script"]:
                close_menu=menu
                close_id=menu.get_item_id(item)
                break
        if close_menu!=null: break
    check(close_menu!=null,"native ScriptEditor exposes its Close menu command")
    if close_menu!=null: close_menu.id_pressed.emit(close_id)
    await wait(0.3)
    check(not plugin._services.entries.has(id),"native close removes document subscriptions/cache entry")
    buffer=await open("res://app/Large.gogo")
    await wait(0.9)
    check(plugin._services.entries.has(buffer.get_instance_id()),"native reopen authenticates one fresh document entry")
    await RenderingServer.frame_post_draw
    check(get_tree().root.get_texture().get_image().save_png("res://edit-perf-editor.png")==OK,"real native source editor capture")

func native_typing(buffer: CodeEdit):
    var original=buffer.text
    buffer.text=original+"\n# native typing: "
    buffer.set_caret_line(buffer.get_line_count()-1)
    buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
    buffer.grab_focus()
    await wait(0.9)
    reset()
    var samples: Array=[]
    var dispatch: Array=[]
    for letter in "abcde":
        var start=Time.get_ticks_usec()
        for down in [true,false]:
            var typed=InputEventKey.new()
            typed.keycode=KEY_A+letter.unicode_at(0)-97
            typed.unicode=letter.unicode_at(0)
            typed.pressed=down
            Input.parse_input_event(typed)
        dispatch.append(Time.get_ticks_usec()-start)
        await get_tree().process_frame
        samples.append(Time.get_ticks_usec()-start)
    store("native-typing",samples)
    data["native-typing"].dispatch_us=dispatch
    check(buffer.text.ends_with("abcde"),"actual native key events edit the large source buffer")
    if OS.get_environment("EDIT_PERF_ASSERT")=="1":
        check(snapshot().counts.get("completion.declarations",0)==0 and snapshot().counts.get("completion.syntax_revision",0)==0 and snapshot().counts.get("tag.pair_scan",0)==0,"ordinary key presses never synchronously analyze the document")
    reset()
    await wait(0.9)
    store("native-typing-feedback",[])
    buffer.text=original
    await wait(0.9)
