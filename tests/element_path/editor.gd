@tool
extends "res://tests/editor_performance/editor.gd"
const Composition=preload("res://addons/estragon/compiler/composition.gd")
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
var element: Script
var canonical: String
var counter_source: String
func trace(label: String):
    var value={"element_id":element.get_instance_id(),"element_path":element.resource_path,"canonical":canonical,"cached":ResourceLoader.has_cached(canonical),"source_hash":element.source_code.sha256_text(),"builds":plugin.build_count if plugin!=null else -1}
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
    trace("initial")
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
    data.cached_element_id=cached.get_instance_id() if cached!=null else 0
    trace("after-cached-lookup")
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
    finish()
