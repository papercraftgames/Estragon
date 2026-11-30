@tool
extends "res://tests/editor_performance/editor.gd"
## Actual X11 focus transitions are driven by the TypeScript collector.
var focus_events: Array=[]
var cycle:=0
func _enter_tree():
    super._enter_tree()
    get_tree().root.title="EstragonRefocus249"
    get_tree().root.focus_entered.connect(focus_event.bind("in"))
    get_tree().root.focus_exited.connect(focus_event.bind("out"))
func focus_event(kind: String):
    focus_events.append({"kind":kind,"usec":Time.get_ticks_usec()})
func settle():
    await wait(0.8)
    if plugin!=null:
        await until(func():return plugin._timer.is_stopped() and not interface.get_resource_filesystem().is_scanning(),"background work settles",30000)
    await wait(0.5)
func run():
    var enabled=OS.get_environment("EDIT_PERF_DISABLED")!="1"
    if enabled and not await until(ready,"addon ready"): finish(); return
    if not enabled:
        var prefs=interface.get_editor_settings()
        prefs.set_setting("docks/filesystem/textfile_extensions",str(prefs.get_setting("docks/filesystem/textfile_extensions"))+",gogo")
        get_tree().root.propagate_notification(EditorSettings.NOTIFICATION_EDITOR_SETTINGS_CHANGED)
    await settle()
    data.environment={"engine":Engine.get_version_info(),"os":OS.get_name(),"cpu":OS.get_processor_name(),"renderer":RenderingServer.get_video_adapter_name(),"actual_focus":"X11 XSetInputFocus between Godot and separate xmessage process","macos":"UNTESTED"}
    Profile.set_enabled(true)
    for path in ["res://app/Counter.gogo","res://app/Large.gogo","res://app/ordinary.gd"]:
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
    data.focus_events=focus_events
    finish()
