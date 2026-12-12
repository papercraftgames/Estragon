extends SceneTree

const API = preload("res://addons/estragon/runtime/composition/source_provenance.gd")
const Compiler = preload("res://addons/estragon/compiler/compiler.gd")
const COUNTER = "res://examples/counter/Counter.gogo"
const HOST = "res://provenance/Host.gogo"
const INNER = "res://provenance/Inner.gogo"
var checked := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checked += 1
	if not condition:
		failed += 1
		printerr("FAIL ",label)

func compile(path: String) -> GDScript:
	var output := path.get_base_dir().path_join("generated").path_join(path.get_file().get_basename()+".gd")
	var result = Compiler.compile(FileAccess.get_file_as_string(path),path,output)
	check(result.ok,"compile "+path)
	if not result.ok:
		for diagnostic in result.diagnostics: printerr(diagnostic.format())
		return null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output,FileAccess.WRITE)
	file.store_string(result.code)
	file.close()
	return load(output) as GDScript

func site(node: Node, owner: Node, path: String, exact: String) -> Dictionary:
	var reply := API.lookup(node)
	check(reply.status=="ok","available "+exact+" "+str(reply))
	if reply.status!="ok": return {}
	var source := FileAccess.get_file_as_string(path)
	var range_data: Dictionary = reply.site.range
	var offset: int = range_data.start.offset
	var head := source.left(offset)
	check(reply.site.path==path and reply.site.declaring_component==path and reply.site.revision==source.sha256_text(),"exact declaring source and revision")
	check(source.substr(offset,range_data.end.offset-offset)==exact,"full authored span "+exact)
	check(range_data.start.line==head.count("\n") and range_data.start.column==offset-head.rfind("\n")-1,"UTF-32 coordinates")
	check(reply.occurrence.instance_id==node.get_instance_id() and reply.occurrence.host_instance_id==owner.get_instance_id(),"native occurrence and owning computation")
	return reply

func run() -> void:
	check(API.capabilities().version==1 and API.capabilities().debug_runtime,"negotiate in debug game")
	check(API.lookup(null).status=="disabled","off by default")
	check(API.enable() and API.enable(),"enable before mount")
	var counter_script := compile(COUNTER)
	var inner_script := compile(INNER)
	var host_script := compile(HOST)
	if counter_script==null or inner_script==null or host_script==null: quit(2); return
	var counter: Node = counter_script.new()
	root.add_child(counter)
	await process_frame
	var title := counter.get_node("UI/Panel/Title")
	var accent := counter.get_node("UI/Panel/Accent")
	var increment := counter.get_node("UI/Panel/Actions/Increment")
	var reset := counter.get_node("UI/Panel/Actions/Reset")
	site(title,counter,COUNTER,'<Text name="Title" text="Estragon native Gogo Counter" font_size={28} color={Color(0.74,0.64,0.94)} />')
	site(accent,counter,COUNTER,'<Rect name="Accent" height={8.0} width="100%" fill={Color(0.2,0.8,0.6)} />')
	var before := site(increment,counter,COUNTER,'<Button name="Increment" text="+" grow={1} pressed={increment} />')
	site(reset,counter,COUNTER,'<Button name="Reset" text="Reset" grow={1} disabled={self.count == 0} pressed={reset_count} />')
	increment.pressed.emit()
	await process_frame
	check(counter.count==1 and not reset.disabled,"native handler and reactivity")
	check(API.lookup(increment).get("occurrence")==before.get("occurrence"),"retained Counter occurrence")
	check(API.lookup(increment,before.get("generation",-1)).status=="stale_generation","stale result after recompose")
	check(API.lookup(increment,-1,"old revision").status=="stale_revision","stale source revision")
	check(API.lookup(counter).status=="unavailable","scene root has no authored tag")

	var host: Node = host_script.new()
	var borrowed := Node2D.new()
	borrowed.name = "Borrowed"
	host.add_child(borrowed)
	borrowed.owner = host
	host.borrowed = borrowed
	root.add_child(host)
	await process_frame
	await process_frame
	var ui := host.get_node("UI")
	var nested := ui.get_node("Nested")
	var inner := nested.get_node("Inside")
	site(nested,host,HOST,'<Inner name="Nested" />')
	site(inner,nested,INNER,'<Label name="Inside" text="Authored in Inner" />')
	site(ui.get_node("Sibling"),host,HOST,'<Label name="Sibling" text="Same native type" />')
	var one := ui.get_node("One").get_child(0)
	var two := ui.get_node("Two").get_child(0)
	var one_site := site(one,host,HOST,'<Label text="🐈 Shared" />')
	var two_site := site(two,host,HOST,'<Label text="🐈 Shared" />')
	check(one_site.get("site")==two_site.get("site") and one_site.get("occurrence")!=two_site.get("occurrence"),"shared description has two occurrences")
	var row1 := ui.get_node("Row1")
	var row2 := ui.get_node("Row2")
	var row_site := site(row1,host,HOST,'<Label key={id} name={"Row%d" % id} text={"Row %d" % id} />')
	check(API.lookup(row2).get("site")==row_site.get("site"),"keyed repetitions share one site")
	var bound: Node = host.bound
	site(bound,host,HOST,'<Toggle id="bound" name="Bound" value={self.enabled} />')
	bound.pressed.emit()
	await process_frame
	check(host.enabled and bound.value and host.bound==bound,"native toggle still edits the bindable endpoint")
	var private := Label.new()
	nested.add_child(private,true,Node.INTERNAL_MODE_BACK)
	check(API.lookup(private).status=="unavailable" and API.lookup(borrowed).status=="unavailable","imperative private and borrowed nodes unavailable")
	one_site["site"] = {}
	check(API.lookup(one).get("site")==two_site.get("site"),"query results are detached")

	host.ids = [2, 1]
	await process_frame
	check(row2.get_index()<row1.get_index() and API.lookup(row1).get("occurrence")==row_site.get("occurrence"),"keyed reorder retains native and site identities")
	var branch := ui.get_node("Branch")
	var old_branch_id := branch.get_instance_id()
	site(branch,host,HOST,'<Node2D name="Branch" />')
	host.branch_mode = 1
	await process_frame
	site(branch,host,HOST,'<Node2D\n            name="Branch" />')
	check(ui.get_node("Branch")==branch,"same-type branch updates the authored site on its retained instance")
	host.branch_mode = 2
	await process_frame
	var spatial := ui.get_node("Branch")
	site(spatial,host,HOST,'<Node3D name="Branch" />')
	check(spatial is Node3D and spatial.get_instance_id()!=old_branch_id and API.lookup(branch).status=="unavailable","branch replacement invalidates old occurrence")
	var spatial_before := API.lookup(spatial)
	host.broken = true
	await process_frame
	check(API.lookup(spatial)==spatial_before and host.bound==bound,"failed desired tree leaves committed sources and IDs")
	host.broken = false
	await process_frame
	root.remove_child(host)
	check(API.lookup(row1).status=="unavailable","suspended computation unavailable")
	root.add_child(host)
	check(API.lookup(row1).status=="unavailable","reentry waits for commit")
	await process_frame
	check(API.lookup(row1).get("occurrence")==row_site.get("occurrence"),"reentry republishes retained instance")
	host.ids = [2]
	await process_frame
	check(API.lookup(row1).status=="unavailable","removed keyed occurrence unavailable")
	row2.free()
	check(API.lookup(row2).status=="unavailable","native destruction unavailable")
	print("SDK298_PROVENANCE checked=",checked," failed=",failed)
	quit(1 if failed else 0)
