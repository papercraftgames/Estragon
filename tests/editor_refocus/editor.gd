@tool
extends "res://tests/editor_performance/editor.gd"
## Actual X11 focus transitions are driven by the TypeScript collector.
var focus_events: Array=[]
var cycle:=0
var filesystem_events: Array=[]
var frame_samples: Array=[]
var focused:=true
var last_frame:=0
func _enter_tree():
    super._enter_tree()
    get_tree().root.title="EstragonRefocus249"
    get_tree().root.focus_entered.connect(focus_event.bind("in"))
    get_tree().root.focus_exited.connect(focus_event.bind("out"))
    interface.get_resource_filesystem().filesystem_changed.connect(filesystem_event)
func filesystem_event():filesystem_events.append(Time.get_ticks_usec())
func _process(_delta: float):
    var now=Time.get_ticks_usec()
    if focused and last_frame>0 and frame_samples.size()<4096:frame_samples.append(now-last_frame)
    last_frame=now
func reset():
    super.reset()
    frame_samples.clear()
func store(key: String, samples: Array):
    super.store(key,samples)
    data[key].focused_frame_us=frame_samples.duplicate()
    checkpoint()
func focus_event(kind: String):
    focused=kind=="in"
    last_frame=Time.get_ticks_usec()
    focus_events.append({"kind":kind,"usec":Time.get_ticks_usec(),"wall_us":int(Time.get_unix_time_from_system()*1000000)})
func settle():
    await wait(0.8)
    if plugin!=null:
        await until(func():return plugin._timer.is_stopped() and not interface.get_resource_filesystem().is_scanning(),"background work settles",30000)
    await wait(0.5)
func run():
    var enabled=OS.get_environment("EDIT_PERF_DISABLED")!="1"
    if enabled and not await until(ready,"addon ready"): finish(); return
    if not enabled and OS.get_environment("EDIT_FOCUS_GD_ONLY")!="1":
        # Leave plugin entry/deferred flushing before settings can scan/import.
        await wait(1.0)
        var prefs=interface.get_editor_settings()
        prefs.set_setting("docks/filesystem/textfile_extensions",str(prefs.get_setting("docks/filesystem/textfile_extensions"))+",gogo")
        get_tree().root.propagate_notification(EditorSettings.NOTIFICATION_EDITOR_SETTINGS_CHANGED)
    await settle()
    data.environment={"engine":Engine.get_version_info(),"os":OS.get_name(),"cpu":OS.get_processor_name(),"renderer":RenderingServer.get_video_adapter_name(),"actual_focus":"X11 EWMH activation between Godot and separate xmessage process under Openbox","macos":"UNTESTED"}
    Profile.set_enabled(true)
    var documents=["res://app/ordinary.gd"] if OS.get_environment("EDIT_FOCUS_GD_ONLY")=="1" else ["res://app/Counter.gogo","res://app/Large.gogo","res://app/ordinary.gd"]
    for path in documents:
        var buffer=await open(path)
        if buffer==null:finish();return
        await settle()
        for index in range(3):
            reset()
            var before=focus_events.size()
            cycle+=1
            FileAccess.open("res://focus-request.json",FileAccess.WRITE).store_string(JSON.stringify({"cycle":cycle,"path":path,"pid":OS.get_process_id()}))
            if not await until(func():return FileAccess.file_exists("res://focus-ack-%d"%cycle),"external X11 focus controller",15000):finish();return
            await settle()
            check(focus_events.slice(before).any(func(item):return item.kind=="out") and focus_events.slice(before).any(func(item):return item.kind=="in"),"actual native window focus-out/in "+path)
            store(path+"/focus-"+str(index),[])
            if enabled and OS.get_environment("EDIT_PERF_ASSERT")=="1":
                check(snapshot().counts.get("plugin.build",0)==0 and snapshot().counts.get("services.invalidate",0)==0 and snapshot().counts.get("plugin.filesystem_scan",0)==0,"unchanged refocus has no builds/invalidation/rescans")
    if enabled:
        reset()
        for index in range(12):
            plugin._filesystem_changed()
            plugin._sources_changed(false)
            plugin._save_external_data()
        await settle()
        store("unchanged-notification-burst",[])
        if OS.get_environment("EDIT_PERF_ASSERT")=="1":check(snapshot().counts.get("plugin.build",0)==0 and snapshot().counts.get("services.invalidate",0)==0,"unchanged notification burst keeps caches and skips build")
    if enabled and OS.get_environment("EDIT_PERF_ASSERT")=="1":
        await immediate_format_focus()
        await external_proof()
    # Enabled native captures accompany the focus/change acceptance. The
    # disabled native idle renderer may draw no frame after settling.
    if enabled:
        code().queue_redraw()
        await RenderingServer.frame_post_draw
        check(get_tree().root.get_texture().get_image().save_png("res://edit-perf-editor.png")==OK,"rendered native editor focus proof")
    data.filesystem_events=filesystem_events
    data.focus_events=focus_events
    finish()

var disk_id:=0
func disk(path: String, text: Variant, same_mtime: bool=false):
    disk_id+=1
    FileAccess.open("res://disk-request.json",FileAccess.WRITE).store_string(JSON.stringify({"id":disk_id,"path":path,"text":text,"same_mtime":same_mtime}))
    await until(func():return FileAccess.file_exists("res://disk-ack-%d"%disk_id),"external disk writer",10000)
    if same_mtime:
        var proof=JSON.parse_string(FileAccess.get_file_as_string("res://disk-ack-%d"%disk_id))
        check(absf(proof.before_mtime-proof.after_mtime)<1.0,"external edit preserves timestamp")
func scan():
    interface.get_resource_filesystem().scan()
    await settle()
func changed(label: String, path: String, text: Variant, same_mtime: bool=false):
    reset()
    var builds=plugin.build_count
    await disk(path,text,same_mtime)
    # A false sources flag is intentionally not trusted; byte witness decides.
    plugin._sources_changed(false)
    await scan()
    store(label,[])
    check(plugin.build_count==builds+1,"one coalesced build: "+label)
    check(plugin.last_report.ok,"native validation succeeds: "+label)
func external_proof():
    var buffer=await open("res://app/Large.gogo")
    buffer.text="\n".join(Array(buffer.text.split("\n")).slice(0,9))+'\n        <Text text={preload("../inline.tres").resource_name} />\n    </Entry>\n'
    check(plugin._build_sources(),"explicit save validates latest unsaved GGX")
    await settle()
    buffer.text+='\nconst Observed=preload("Model.gd")\nvar observed: Observed = Observed.new()\n'
    check(plugin._build_sources(),"save imported model probe before external changes")
    await settle()
    var saved_buffer=buffer.text
    buffer.text=saved_buffer+"\nfunc metadata_probe():\n    self.observed.\n"
    buffer.set_caret_line(buffer.get_line_count()-2)
    buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
    buffer.request_code_completion(true)
    check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="value"),"cache imported model members before disk change")
    buffer.cancel_code_completion()
    var model=FileAccess.get_file_as_string("res://app/Model.gogo")
    await changed("external-gogo-same-timestamp","app/Model.gogo",model.replace("= 1","= 2")+"\nvar fresh_field: String = \"fresh\"\n",true)
    check(FileAccess.get_file_as_string("res://app/generated/Model.gd").contains("= 2"),"external authored bytes reach generated Script")
    buffer.request_code_completion(true)
    check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="fresh_field"),"external Gogo change refreshes cached completion in unchanged unsaved consumer")
    buffer.cancel_code_completion()
    buffer.text=saved_buffer+"\nfunc metadata_probe():\n    self.observed.external.\n"
    buffer.set_caret_line(buffer.get_line_count()-2)
    buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
    buffer.request_code_completion(true)
    check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="field"),"cache nested imported Script members before disk change")
    buffer.cancel_code_completion()
    await changed("external-script-metadata","app/External.gd","extends RefCounted\nvar field: int = 2\nvar added: String = \"fresh\"\n")
    buffer.request_code_completion(true)
    check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="added"),"external Script metadata refreshes cached nested completion")
    buffer.cancel_code_completion()
    buffer.text=saved_buffer
    await wait(0.8)
    var witness=load("res://addons/estragon/editor/background_changes.gd").new()
    var before=witness.begin()
    await disk("app/data.tres",'[gd_resource type="Resource" format=3]\n[resource]\nresource_name="second"\n')
    witness.accept(before,{"ok":false})
    check(witness.poll().changed,"failed attempt never blesses a concurrent external change")
    buffer.text=saved_buffer+"\nfunc unsaved_broken( ->\n"
    await wait(0.8)
    check(not plugin._services.entries[buffer.get_instance_id()].records.is_empty(),"unsaved current buffer has typing diagnostics before background build")
    await changed("external-resource","app/data.tres",'[gd_resource type="Resource" format=3]\n[resource]\nresource_name="second"\n')
    check(not plugin._services.entries[buffer.get_instance_id()].records.is_empty(),"saved background build does not swallow unsaved typing diagnostics")
    buffer.text=saved_buffer
    await wait(0.8)
    check(plugin._services.entries[buffer.get_instance_id()].records.is_empty(),"repair clears current unsaved diagnostic after background build")
    reset()
    var builds=plugin.build_count
    await disk("app/unrelated.txt","unrelated disk bytes")
    await scan()
    check(plugin.build_count==builds and snapshot().counts.get("services.invalidate",0)==0,"unrelated file notification preserves build/cache")
    await changed("inline-ggx-resource","app/inline.tres",'[gd_resource type="Resource" format=3]\n[resource]\nresource_name="inline-second"\n')
    await changed("source-create","app/Created.gogo","extends RefCounted\nvar created: int = 1\n")
    check(FileAccess.file_exists("res://app/generated/Created.gd"),"created source generates output")
    await disk("app/Created.gogo",null)
    await changed("source-rename","app/Renamed.gogo","extends RefCounted\nvar created: int = 1\n")
    check(not FileAccess.file_exists("res://app/generated/Created.gd") and not FileAccess.file_exists("res://app/generated/Created.gd.map.json"),"rename retires only previously owned old artifacts")
    await changed("source-delete","app/Renamed.gogo",null)
    check(not FileAccess.file_exists("res://app/generated/Renamed.gd"),"deletion retires owned generated Script")
    var uid=ResourceUID.create_id()
    ResourceUID.add_id(uid,"res://app/data.tres")
    var uid_text=ResourceUID.id_to_text(uid)
    await changed("uid-resource-import","app/Uid.gogo",'extends RefCounted\nconst Data=preload("'+uid_text+'")\n')
    reset()
    builds=plugin.build_count
    ResourceUID.set_id(uid,"res://app/inline.tres")
    plugin._sources_changed(false)
    await settle()
    check(plugin.build_count==builds+1 and plugin.last_report.ok,"UID remap triggers validation without changing source bytes")
    await changed("uid-source-retire","app/Uid.gogo",null)
    ResourceUID.remove_id(uid)
    var config=FileAccess.get_file_as_string("res://gogo.config.json")
    await changed("configuration","gogo.config.json",config+"\n")
    await changed("generated-corruption","app/generated/Model.gd","# corrupted output\n")
    check(FileAccess.get_file_as_string("res://app/generated/Model.gd").contains("= 2"),"corrupted output is regenerated")
    await changed("missing-map","app/generated/Model.gd.map.json",null)
    check(FileAccess.file_exists("res://app/generated/Model.gd.map.json"),"missing map is restored")
    reset()
    builds=plugin.build_count
    for index in range(3):await disk("app/Model.gogo",model.replace("= 1","= "+str(index+3)))
    for index in range(10):plugin._filesystem_changed();plugin._sources_changed(false)
    await scan()
    check(plugin.build_count==builds+1,"notification/edit burst compiles only final disk revision")
    check(FileAccess.get_file_as_string("res://app/generated/Model.gd").contains("= 5"),"burst publishes latest revision")
    var saved_code=FileAccess.get_file_as_string("res://app/generated/Model.gd")
    await disk("app/Model.gogo",model+"\nfunc broken( ->\n")
    await scan()
    check(plugin.last_report.diagnostics.any(func(item):return str(item).contains("Model.gogo")),"external invalid-source diagnostic identifies authored Model")
    check(not plugin.last_report.ok and FileAccess.get_file_as_string("res://app/generated/Model.gd")==saved_code,"invalid external source fails closed without replacing generated bytes")
    builds=plugin.build_count
    for index in range(3):plugin._sources_changed(false)
    await settle()
    check(plugin.build_count==builds,"unchanged failed background attempt is not repeated")
    await changed("invalid-repair","app/Model.gogo",model)
    # Gate witnesses never skip explicit authoritative validation.
    builds=plugin.build_count
    check(plugin._build_sources() and plugin.build_count==builds+1,"unchanged explicit Play build still validates actual native paths")
    buffer=await open("res://app/Large.gogo")
    var valid=buffer.text
    buffer.text=valid+"\nfunc broken( ->\n"
    check(not plugin._build_sources(),"invalid unsaved Play source is rejected")
    buffer.text=valid
    check(plugin._build_sources(),"repair after rejected Play saves and validates latest source")
    await settle()
    reset()
    for index in range(4):plugin._filesystem_changed();plugin._sources_changed(false)
    await settle()
    check(snapshot().counts.get("plugin.build",0)==0 and snapshot().counts.get("plugin.filesystem_scan",0)==0 and snapshot().counts.get("services.invalidate",0)==0,"self-output scan cascades settle without rebuild or blanket invalidation")

func immediate_format_focus():
    var buffer=await open("res://app/Large.gogo")
    buffer.indent_use_spaces=false
    await settle()
    var disk_bytes=FileAccess.get_file_as_bytes("res://app/Large.gogo")
    reset()
    var before=focus_events.size()
    for down in [true,false]:
        var event=InputEventKey.new()
        event.keycode=KEY_I;event.ctrl_pressed=true;event.pressed=down
        get_tree().root.push_input(event,true)
    check(plugin._services.last_format.ok and plugin._services.last_format.changed,"native format changes unsaved large buffer immediately before focus-out")
    cycle+=1
    FileAccess.open("res://focus-request.json",FileAccess.WRITE).store_string(JSON.stringify({"cycle":cycle,"path":"format-immediate-refocus","pid":OS.get_process_id()}))
    if not await until(func():return FileAccess.file_exists("res://focus-ack-%d"%cycle),"immediate native format focus controller",15000):return
    await settle()
    check(focus_events.slice(before).any(func(item):return item.kind=="out") and focus_events.slice(before).any(func(item):return item.kind=="in"),"immediate post-format return is an actual native focus transition")
    store("format-immediate-refocus",[])
    check(FileAccess.get_file_as_bytes("res://app/Large.gogo")==disk_bytes,"immediate post-format refocus never auto-saves unsaved text")
    check(snapshot().counts.get("plugin.build",0)==0 and snapshot().counts.get("services.invalidate",0)==0 and snapshot().counts.get("plugin.filesystem_scan",0)==0,"immediate formatting/refocus preserves unchanged saved-project gate")
    check(snapshot().counts.get("services.text_event",0)==1 and snapshot().counts.get("completion.syntax_revision",0)<=1,"immediate format/refocus coalesces pending revision feedback")
