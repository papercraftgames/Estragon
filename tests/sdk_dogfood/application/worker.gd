extends SceneTree

const ENTRY = "res://src/Counter.gogo"
const PANE = "res://src/Pane.gogo"
const PANE_TEXT = """extends Node2D
const Element = preload("%s/runtime/composition/element.gd")
@bindable var tally: int = 0
func build_view() -> Element:
    return <Label name="Caption" text={"Tally %%d" %% self.tally} />
func bump() -> void:
    tally += 1
func echo(tally: int) -> int:
    return tally
"""
const DIRTY = """
# count, increment and tally are documentation.
func example(count: int) -> String:
    return "count 🐈 increment tally " + str(count)
func typed_read(pane: Pane) -> int:
    return pane.tally
var tally: int = 50
func other_tally() -> int:
    return self.tally
func deferred_increment() -> void:
    increment.call_deferred()
"""

var checked := 0
var failed := 0
var sdk_root: String
var sdk_sha256: String

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checked += 1
	if not condition:
		failed += 1
		printerr("FAIL ",label)

func at(text: String, needle: String, advance: int) -> Vector2i:
	var offset := text.find(needle)+advance
	var prefix := text.left(offset)
	return Vector2i(offset-prefix.rfind("\n")-1,prefix.count("\n"))

func inventory(documents: Dictionary) -> Dictionary:
	var fingerprints := {}
	for path in documents:
		fingerprints[path] = {"revision":documents[path].revision,"sha256":documents[path].text.sha256_text()}
	return {"managed":true,"documents":fingerprints,"serialized":[],"external":[],
		"project_config_sha256":FileAccess.get_sha256("res://project.godot"),"sdk_sha256":sdk_sha256,
		"launcher":{"entry":ENTRY,"path":"res://src/generated/launch.tscn","text":
			'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://src/generated/Counter.gd" id="1"]\n\n[node name="Application" type="Node2D"]\nscript = ExtResource("1")\n'}}

func rename(query, proof: Dictionary, text: String, needle: String, advance: int, replacement: String) -> Dictionary:
	var point := at(text,needle,advance)
	return query.prepare_application_rename(proof.snapshot,proof.get("witness",""),ENTRY,point.y,point.x,replacement)

func write(path: String, content: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(content)
	file.close()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	sdk_root = args[0]
	sdk_sha256 = args[2]
	if args[1]=="prepare":
		prepare()
	else:
		await play(args[1])
	print("SDK298_APPLICATION ",args[1]," checked=",checked," failed=",failed)
	quit(1 if failed else 0)

func prepare() -> void:
	var api: Script = load(sdk_root+"/compiler/source_queries.gd")
	check(api.capabilities().get("application_rename")==1 and api.capabilities().version==1,"separate application negotiation")
	var counter := FileAccess.get_file_as_string("res://application/Counter.gogo.txt").replace("../../addons/estragon",sdk_root)
	var documents := {ENTRY:{"text":counter,"revision":"shipped-template"}}
	var query = api.new()
	check(query.update("template",documents).status=="ok","ordinary shipped Counter inventory")
	var simple: Dictionary = query.qualify_application("template",inventory(documents))
	check(simple.status=="ok","qualify ordinary shipped Counter "+str(simple))
	var count := rename(query,simple,counter,"var count",4,"counter_value")
	var pressed := rename(query,simple,counter,"pressed={increment}",9,"increase")
	check(count.get("edits",[]).size()==5 and pressed.get("edits",[]).size()==2,"ordinary Counter member and handler edits")
	var animation := counter+"\n"+FileAccess.get_file_as_string("res://application/animation-caller.gogo.txt")
	documents[ENTRY] = {"text":animation,"revision":"animation"}
	query.update("animation",documents,"res://",true)
	check(query.prepare_rename("animation",ENTRY,9,14,"counter_value").get("edits",[]).size()==5,"reproduce forced v1 on exact animation case")
	var unsafe: Dictionary = query.qualify_application("animation",inventory(documents))
	check(unsafe.get("reason")=="unsupported_animation_or_node_path" and unsafe.has("range"),"v2 refuses constructed native Animation property path "+str(unsafe))
	check(rename(query,simple,counter,"var count",4,"counter_value").status=="stale_snapshot","stale snapshot")
	for payload in [
		["func unsafe(target, key: String):\n    return target.get(key)\n","unsupported_native_dispatch"],
		["func unsafe():\n    call_deferred(\"increment\")\n","unsupported_native_dispatch"],
		["func unsafe():\n    return Callable(self, \"increment\")\n","unsupported_native_dispatch"],
		["func unsafe():\n    return Signal(self, \"count_changed\")\n","unsupported_native_dispatch"],
		["func unsafe():\n    return (\"cou\" + \"nt\") in self\n","unsupported_membership_or_iteration"],
		["func unsafe():\n    return self[\"cou\" + \"nt\"]\n","unsupported_index_dispatch"],
		["func unsafe():\n    return ^\":count\"\n","unsupported_animation_or_node_path"],
		["func unsafe(path: String):\n    return load(path)\n","unsupported_resource_loading"],
		["const Unknown = preload(\"res://elsewhere.gd\")\n","external_caller_or_dependency"],
	]:
		documents[ENTRY] = {"text":counter+"\n"+payload[0],"revision":payload[0]}
		query.update(payload[0],documents)
		var refused: Dictionary = query.qualify_application(payload[0],inventory(documents))
		check(refused.get("reason")==payload[1],"refusal "+str(refused)+" expected "+payload[1])
	var dirty := counter.replace("const Element", "const Pane = preload(\"res://src/generated/Pane.gd\")\nconst Element")
	dirty = dirty.replace('<HBox width="100%"', '<Pane name="Gauge" tally={4}><Node2D name="Other" /></Pane>\n            <HBox width="100%"')
	dirty = dirty.replace('text="Counter"', 'text="Counter 🐈"') + DIRTY
	dirty = dirty.replace("\n","\r\n")
	documents[ENTRY] = {"text":dirty,"revision":"dirty-counter"}
	documents[PANE] = {"text":PANE_TEXT % sdk_root,"revision":"pane"}
	query.update("dirty",documents)
	var proof_input := inventory(documents)
	var partial := proof_input.duplicate(true)
	partial.documents.erase(PANE)
	check(query.qualify_application("dirty",partial).reason=="incomplete_inventory","missing inventory member")
	partial = proof_input.duplicate(true)
	partial.documents[ENTRY].revision = "old"
	check(query.qualify_application("dirty",partial).reason=="inventory_revision_mismatch","dirty buffer evidence from another revision refused")
	partial = proof_input.duplicate(true)
	partial.launcher.text += '[connection signal="pressed" from="." to="." method="increment"]\n'
	check(query.qualify_application("dirty",partial).reason=="serialized_scene_or_resource","explicit launcher connection refused")
	partial = proof_input.duplicate(true)
	partial.serialized.append("res://Tracks.tres")
	check(query.qualify_application("dirty",partial).reason=="serialized_scene_or_resource","serialized Animation resource refused")
	partial = proof_input.duplicate(true)
	partial.external.append("res://Enemy.gd")
	check(query.qualify_application("dirty",partial).reason=="external_caller_or_dependency","external native Script caller refused")
	var witness: Dictionary = query.qualify_application("dirty",proof_input)
	check(witness.status=="ok","qualify dirty cross-file inventory "+str(witness))
	if witness.status!="ok": return
	check(query.prepare_rename("dirty",ENTRY,10,14,"counter_value").status=="incomplete","v1 remains open-world")
	var local_position := at(dirty,"str(count)",4)
	check(query.prepare_rename("dirty",ENTRY,local_position.y,local_position.x,"local_count").status=="ok","v1 local rename")
	check(rename(query,witness,dirty,"var count",4,"reset").status=="collision","capture collision refused")
	var member := rename(query,witness,dirty,"pane.tally",5,"score")
	var alias := rename(query,witness,dirty,"</Pane>",2,"GaugePane")
	count = rename(query,witness,dirty,"var count",4,"counter_value")
	pressed = rename(query,witness,dirty,"pressed={increment}",9,"increase")
	check(member.status=="ok" and member.get("edits",[]).size()==5,"bindable declaration, read, write, GGX attribute, typed other-file reference "+str(member))
	check(alias.status=="ok" and alias.get("edits",[]).size()==4,"preload alias declaration, tags and type "+str(alias))
	check(pressed.status=="ok" and pressed.get("edits",[]).size()==3,"pressed handler and verified named deferred call")
	var edits: Array = member.get("edits",[])+alias.get("edits",[])+count.get("edits",[])+pressed.get("edits",[])
	edits.sort_custom(func(a,b): return a.path>b.path if a.path!=b.path else a.range.start.offset>b.range.start.offset)
	var edited := documents.duplicate(true)
	for edit in edits:
		var document: Dictionary = edited[edit.path]
		var start: int = edit.range.start.offset
		var end: int = edit.range.end.offset
		var prefix: String = document.text.left(start)
		check(document.revision==edit.revision and document.text.substr(start,end-start)==edit.expected,"exact edit slice and revision")
		check(edit.range.start.line==prefix.count("\n") and edit.range.start.column==start-prefix.rfind("\n")-1,"exact coordinate for CRLF and emoji")
		document.text = prefix+edit.replacement+document.text.substr(end)
	var preserved := DIRTY.replace("Pane","GaugePane").replace("pane.tally","pane.score").replace("increment.call_deferred","increase.call_deferred")
	check(preserved.replace("\n","\r\n") in edited[ENTRY].text,"comment, string, shadowed parameter and independent field remain")
	var altered := proof_input.duplicate(true)
	altered.project_config_sha256 = "different project config".sha256_text()
	check(query.qualify_application("dirty",altered).reason=="project_config_revision_mismatch","unrelated project config refused")
	check(rename(query,witness,dirty,"var count",4,"counter_value").status=="stale_application_inventory","failed qualification revokes the witness")
	witness = query.qualify_application("dirty",proof_input)
	var config := FileAccess.get_file_as_string("res://project.godot")
	write("res://project.godot",config+"\n; changed after preview\n")
	check(rename(query,witness,dirty,"var count",4,"counter_value").status=="stale_application_inventory","changed target config invalidates the preview witness")
	write("res://project.godot",config)
	check(query.update("dirty",edited).status=="revision_conflict","reused snapshot/revision with changed bytes refused")
	check(rename(query,witness,dirty,"var count",4,"counter_value").status=="ok","failed update preserves the previous qualified overlay")
	for path in documents:
		write(path,documents[path].text)
		write(path+".renamed.txt",edited[path].text)
	write("res://src/generated/launch.tscn",proof_input.launcher.text)

func play(phase: String) -> void:
	var compiler: Script = load(sdk_root+"/compiler/compiler.gd")
	var renamed := phase=="renamed"
	for path in [PANE,ENTRY]:
		if renamed: write(path,FileAccess.get_file_as_string(path+".renamed.txt"))
		var output: String = path.get_base_dir().path_join("generated").path_join(path.get_file().get_basename()+".gd")
		var result = compiler.compile(FileAccess.get_file_as_string(path),path,output)
		check(result.ok,"compile "+path)
		if not result.ok:
			for diagnostic in result.diagnostics: printerr(diagnostic.format())
			return
		write(output,result.code)
	var scene := load("res://src/generated/launch.tscn") as PackedScene
	check(scene!=null,"native managed launcher loads")
	if scene==null: return
	var counter := scene.instantiate()
	root.add_child(counter)
	await process_frame
	var gauge := counter.find_child("Gauge",true,false)
	var label := counter.find_child("Caption",true,false)
	check(gauge!=null and label!=null,"cross-file script and nested native view mounted")
	if gauge==null or label==null: return
	check(counter.typed_read(gauge)==4 and label.text=="Tally 4","native GGX assignment and typed receiver agree")
	gauge.bump()
	await process_frame
	check(counter.typed_read(gauge)==5 and label.text=="Tally 5","cross-file bindable updates native label")
	check(counter.other_tally()==50,"unrelated member of the same name remains independent")
	var buttons := counter.find_children("*","Node2D",true,false).filter(func(node): return node.has_signal("pressed"))
	check(buttons.size()==2,"native buttons mounted")
	if buttons.size()!=2: return
	var field := "counter_value" if renamed else "count"
	var labels := counter.find_children("*","Node2D",true,false).filter(func(node): return node.get("text")=="Count: 0")
	check(labels.size()==1,"unique mounted count label")
	if labels.size()!=1: return
	var counter_label: Node = labels[0]
	buttons[0].pressed.emit()
	await process_frame
	check(counter.get(field)==1 and counter_label.text=="Count: 1" and not buttons[1].disabled,"Counter handler, retained label and disabled binding")
	buttons[1].pressed.emit()
	await process_frame
	check(counter.get(field)==0 and counter_label.text=="Count: 0" and buttons[1].disabled,"Counter reset and retained native UI")
	counter.deferred_increment()
	await process_frame
	await process_frame
	check(counter.get(field)==1 and counter_label.text=="Count: 1","verified authored Callable still invokes the named handler")
	if renamed:
		check(counter.has_method("increase") and not counter.has_method("increment"),"renamed native pressed method")
