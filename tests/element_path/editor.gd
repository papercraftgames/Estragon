@tool
extends "res://tests/editor_performance/editor.gd"
const Composition=preload("res://addons/estragon/compiler/composition.gd")
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
var element: Script
var canonical: String
var counter_source: String
var element_hash: String
var counter_script: Script
var counter_artifacts: Dictionary
func trace(label: String):
    var value={"element_id":str(element.get_instance_id()),"element_path":element.resource_path,"canonical":canonical,"cached":ResourceLoader.has_cached(canonical),"source_hash":element.source_code.sha256_text(),"builds":plugin.build_count if plugin!=null else -1}
    data[label]=value
    print("E247_TRACE ",label," ",JSON.stringify(value))
    checkpoint()
func run():
    if not await until(ready,"installed addon ready"):finish();return
    var prefs=interface.get_editor_settings()
    prefs.set_setting("text_editor/behavior/files/autosave_interval_secs",0)
    prefs.set_setting("run/auto_save/save_before_running",false)
    element=Composition.Element as Script
    canonical=element.resource_path
    counter_source=FileAccess.get_file_as_string("res://app/Counter.gogo")
    element_hash=element.source_code.sha256_text()
    counter_script=load("res://app/generated/Counter.gd")
    for suffix in ["",".map.json",".uid"]: counter_artifacts[suffix]=FileAccess.get_file_as_bytes("res://app/generated/Counter.gd"+suffix)
    trace("initial")
    generated_import()
    var derived=load("res://app/generated/Derived.gd").new()
    check(derived.base_view() is Composition.Element and derived.derived_view() is Composition.Element,"base and derived GGX retain distinct private imports")
    derived.free()
    if FileAccess.file_exists("res://.godot/e247-restart"):
        check(plugin._build_sources(),"restart validates saved plain sibling and unchanged Counter")
        invariant("after-restart")
        interface.open_scene_from_path("res://app/Counter.tscn")
        await until(func():return interface.get_edited_scene_root()!=null,"restarted Counter scene opens")
        await play("main")
        finish()
        return
    check(not canonical.is_empty(),"canonical Element begins at actual installed path")
    var buffer=await open("res://app/Large.gogo")
    if buffer==null:finish();return
    var ggx=buffer.text
    var plain="extends Node2D\nvar lifecycle_value: int = 247\n"
    buffer.text=plain
    check(plugin._build_sources(),"save removes every GGX import from sibling")
    await wait(0.9)
    trace("after-plain-save")
    check(element.resource_path==canonical,"Element path retained after complete GGX dependency removal")
    var with_dependency=plain+'\nconst Dep=preload("Dep.gd")\nvar dep: Dep = Dep.new()\n'
    buffer.text=with_dependency
    var dep=await open("res://app/Dep.gogo")
    var dep_source=dep.text
    dep.text=dep_source+'\nvar unsaved_field: String = "fresh"\n'
    await get_tree().process_frame
    buffer=await open("res://app/Large.gogo")
    buffer.text=with_dependency+"\nfunc dependency_probe():\n    self.dep.\n"
    buffer.set_caret_line(buffer.get_line_count()-2)
    buffer.set_caret_column(buffer.get_line(buffer.get_caret_line()).length())
    buffer.request_code_completion(true)
    check(buffer.get_code_completion_options().any(func(item):return item.insert_text=="unsaved_field"),"native completion reads unsaved dependency after GGX removal")
    buffer.cancel_code_completion()
    trace("after-dependency-completion")
    check(element.resource_path==canonical,"Element path retained through dependency completion")
    buffer.text=plain
    dep.text=dep_source
    await wait(0.9)
    trace("after-repair")
    var rebuilt=plugin._build_sources()
    data.sibling_report=plugin.last_report
    check(rebuilt,"unchanged Counter remains valid after sibling turns plain")
    check(FileAccess.get_file_as_string("res://app/Counter.gogo")==counter_source,"Counter authored bytes remain unchanged")
    trace("after-sibling-build")
    var cached=load(canonical)
    check(cached==element,"canonical native cached Script identity is unchanged")
    data.cached_element_id=str(cached.get_instance_id()) if cached!=null else "0"
    trace("after-cached-lookup")
    for cycle in range(2):
        buffer.text=ggx
        check(plugin._build_sources(),"restore GGX sibling cycle "+str(cycle))
        invariant("ggx-cycle-"+str(cycle))
        buffer.text=plain
        check(plugin._build_sources(),"remove every GGX dependency cycle "+str(cycle))
        invariant("plain-cycle-"+str(cycle))
    for broken in [ggx.replace("-> Element:","-> Node2D:"),ggx.replace('const Element = preload(', 'const Wrong = preload(')]:
        var invalid=Compiler.compile(broken,"res://app/Large.gogo","res://app/generated/Large.gd")
        check(not invalid.ok and not invalid.diagnostics.is_empty(),"wrong or missing explicit Element alias remains rejected")
    var aliased=ggx.replace("Element","Description")
    check(Compiler.compile(aliased,"res://app/Large.gogo","res://app/generated/Large.gd").ok,"valid renamed lexical Element alias remains accepted")
    await play_regression(buffer,plain)
    var addon=plugin.get_script().resource_path.get_base_dir()+"/plugin.cfg"
    interface.set_plugin_enabled(addon,false)
    plugin=null
    await wait(0.3)
    interface.set_plugin_enabled(addon,true)
    await until(func():return ready() or plugin!=null,"native addon starts again")
    await wait(0.5)
    data.reenable_report=plugin.last_report
    check(plugin.last_report.ok,"addon re-enable validates unchanged Counter")
    trace("after-reenable")
    checkpoint()
    await RenderingServer.frame_post_draw
    check(get_tree().root.get_texture().get_image().save_png("res://edit-perf-editor.png")==OK,"actual native editor dependency-removal capture")
    var marker=FileAccess.open("res://.godot/e247-restart",FileAccess.WRITE)
    marker.store_string("restart")
    marker.close()
    finish()

func invariant(label: String):
    trace(label)
    check(element.resource_path==canonical and load(canonical)==element,label+" retains canonical native Element identity")
    check(element.source_code.sha256_text()==element_hash,label+" leaves shared Element source unchanged")
    check(load("res://app/generated/Counter.gd")==counter_script,label+" retains generated Counter Script identity")
    for suffix in counter_artifacts: check(FileAccess.get_file_as_bytes("res://app/generated/Counter.gd"+suffix)==counter_artifacts[suffix],label+" retains Counter artifact bytes "+suffix)
    check(FileAccess.get_file_as_string("res://app/Counter.gogo")==counter_source,label+" leaves Counter authored bytes unchanged")

func generated_import():
    var private_import="_GogoElement_"+"app/Counter.gogo".sha256_text().substr(0,16)
    var constants=load("res://app/generated/Counter.gd").get_script_constant_map()
    check(constants.get(private_import)==element,"surviving root owns private shared Element import")
    var factories=constants.get("_GogoFactories_0")
    check(factories!=null and not factories.get_script_constant_map().has(private_import),"disposable inner factory has no Script-valued Element constant")

func play(mode: String):
    var proof="res://.godot/c3-play.json"
    if FileAccess.file_exists(proof): DirAccess.remove_absolute(proof)
    if mode=="main": interface.play_main_scene()
    else: interface.play_current_scene()
    if await until(func():return FileAccess.file_exists(proof),mode+" actual Counter game proof"):
        var result=JSON.parse_string(FileAccess.get_file_as_string(proof))
        check(result.count==1 and result.text=="Count: 1" and result.native and result.retained,mode+" native input updates retained Counter")
    interface.stop_playing_scene()
    await until(func():return not interface.is_playing_scene(),mode+" native game stops")
    await wait(0.5)

func play_regression(buffer: CodeEdit,plain: String):
    var prefs=interface.get_editor_settings()
    if prefs.has_setting("run/window_placement/game_embed_mode"): prefs.set_setting("run/window_placement/game_embed_mode",-1)
    var scene=PackedScene.new()
    var root=Node2D.new()
    root.name="Counter"
    root.set_script(load("res://app/generated/Counter.gd"))
    check(scene.pack(root)==OK and ResourceSaver.save(scene,"res://app/Counter.tscn")==OK,"pack native Counter scene")
    root.free()
    ProjectSettings.set_setting("application/run/main_scene","res://app/Counter.tscn")
    ProjectSettings.save()
    interface.open_scene_from_path("res://app/Counter.tscn")
    await until(func():return interface.get_edited_scene_root()!=null,"Counter scene opens")
    var output="res://app/generated/Counter.gd"
    var generated=FileAccess.get_file_as_bytes(output)
    var maps=FileAccess.get_file_as_bytes(output+".map.json")
    var uid=FileAccess.get_file_as_bytes(output+".uid")
    var timestamp=FileAccess.get_modified_time(output)
    var cached=load(output)
    buffer.text=plain+"\nfunc broken(:\n"
    for mode in ["current","main"]:
        print("E247_EXPECTED_PLAY_REJECTION_BEGIN")
        if mode=="main": interface.play_main_scene()
        else: interface.play_current_scene()
        await wait(0.8)
        check(not interface.is_playing_scene() and not plugin.last_report.ok,mode+" invalid sibling blocks stale Counter Play")
        check(FileAccess.get_file_as_bytes(output)==generated and FileAccess.get_file_as_bytes(output+".map.json")==maps and FileAccess.get_file_as_bytes(output+".uid")==uid and FileAccess.get_modified_time(output)==timestamp and load(output)==cached,mode+" rejection preserves code/maps/UID/timestamp/cache")
        print("E247_EXPECTED_PLAY_REJECTION_END")
    buffer.text=plain
    for mode in ["current","main"]: await play(mode)
    check(FileAccess.get_file_as_bytes(output+".uid")==uid and load(output)==cached,"repaired Play retains generated Script/UID")
    invariant("after-play")
