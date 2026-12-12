extends SceneTree

const PANEL := """extends Node2D
@bindable var count: int = 0
signal changed
func bump() -> void:
    count += 1
func echo(count: int) -> int:
    return count
"""
const MAIN := """extends Node2D
const Element = preload("%s/runtime/composition/element.gd")
const Pane = preload("res://nested/generated/Pane.gd")
class Other:
    var count: int
    func read() -> int:
        return self.count

func build_view() -> Element:
    return <Node2D><Pane count={1} changed={increment}><Button text={"🐈 Count"} pressed={increment} /></Pane></Node2D>
func increment() -> void:
    pass
func read(pane: Pane) -> int:
    return pane.count
func native_read(button: Button) -> String:
    return button.text
"""
const CHILD := """extends "res://nested/generated/Pane.gd"
func read() -> int:
    return self.count
"""

var failed := 0
var checked := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checked += 1
	if condition: return
	failed += 1
	printerr("FAIL ",label)

func _at(source: String, needle: String, skip := 0) -> Vector2i:
	var offset := source.find(needle)+skip
	var prefix := source.substr(0,offset)
	return Vector2i(offset-prefix.rfind("\n")-1,prefix.count("\n"))

func _find(query, snapshot: String, path: String, source: String, needle: String, skip := 0) -> Dictionary:
	var point := _at(source,needle,skip)
	return query.references(snapshot,path,point.y,point.x)

func _rename(query, snapshot: String, path: String, source: String, needle: String, replacement: String, skip := 0) -> Dictionary:
	var point := _at(source,needle,skip)
	return query.prepare_rename(snapshot,path,point.y,point.x,replacement)

func _compile(compiler, map_type, source: String, path: String, spellings: Dictionary) -> void:
	var output := path.get_base_dir().path_join("generated").path_join(path.get_file().get_basename()+".gd")
	var compiled = compiler.compile(source,path,output)
	_check(compiled.ok,"native compile "+path+" "+str(compiled.diagnostics))
	if not compiled.ok: return
	var map = compiled.source_map
	var code: String = compiled.code
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output,FileAccess.WRITE)
	file.store_string(code)
	file.close()
	for spelling in spellings:
		var point := _at(code,spelling)
		var original = map.original_position(point.y+1,point.x+1)
		_check(original!=null and source.substr(original.index).begins_with(spellings[spelling]),"generated -> authored "+spelling)
	_check(map.get_script()==map_type,"compiler owns map")

func _apply(documents: Dictionary, edits: Array) -> Dictionary:
	var result := documents.duplicate(true)
	for index in range(edits.size()-1,-1,-1):
		var edit: Dictionary = edits[index]
		var document: Dictionary = result[edit.path]
		var start: int = edit.range.start.offset
		var end: int = edit.range.end.offset
		_check(document.revision==edit.revision and document.text.substr(start,end-start)==edit.expected,"reverse edit exact expected text/revision")
		document.text = document.text.substr(0,start)+edit.replacement+document.text.substr(end)
	return result

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var addon: String = args[0] if not args.is_empty() else "res://addons/estragon"
	var api = load(addon+"/compiler/source_queries.gd")
	var compiler = load(addon+"/compiler/compiler.gd")
	var map_type = load(addon+"/compiler/source_map.gd")
	if api==null or api.get_script_constant_map().get("CAPABILITY_VERSION",0)!=1:
		printerr("SDK capability unavailable")
		quit(1)
		return
	_check(api.capabilities().version==1,"packed capability discovery")
	var query = api.new()
	var main := "res://Main.gogo"
	var panel := "res://nested/Pane.gogo"
	var child := "res://Child.gogo"
	var text := (MAIN % addon).replace("\n","\r\n")
	var documents := {
		main:{"text":text,"revision":"main-1"},
		panel:{"text":PANEL,"revision":"pane-unsaved"},
		child:{"text":CHILD,"revision":"child-1","editable":false},
	}
	var started := Time.get_ticks_usec()
	var accepted: Dictionary = query.update("one",documents,"res://",true)
	_check(accepted.status=="ok","snapshot: "+str(accepted))
	if accepted.status!="ok":
		quit(1)
		return
	var count := _find(query,"one",main,text,"pane.count",5)
	print("SDK292 cold_us=",Time.get_ticks_usec()-started)
	_check(count.status=="resolved","typed receiver: "+str(count))
	if count.status!="resolved":
		quit(1)
		return
	_check(count.symbol.declaration.path==panel and count.symbol.kind=="bindable","exact external bindable declaration")
	_check(count.references.size()==4 and count.complete,"typed, GGX attribute, inherited and owner references: "+str(count))
	var other := _find(query,"one",main,text,"self.count",5)
	var local := _find(query,"one",panel,PANEL,"return count",7)
	_check(other.status=="resolved" and other.symbol.id!=count.symbol.id and other.references.size()==1,"inner-class same spelling")
	_check(local.status=="resolved" and local.symbol.kind=="parameter" and local.references.size()==1,"parameter shadows bindable")
	var tag := _find(query,"one",main,text,"</Pane>",2)
	_check(tag.status=="resolved" and tag.references.size()==3,"opening, closing and typed alias: "+str(tag))
	var handler := _find(query,"one",main,text,"pressed={increment}",9)
	_check(handler.status=="resolved" and handler.references.size()==2,"both named GGX handlers: "+str(handler))
	if handler.status=="resolved":
		var selected: Dictionary = handler.selection
		_check(selected.range.start.offset==text.find("pressed={increment}")+9 and selected.text=="increment","emoji + CRLF use UTF-32")
	_check(_rename(query,"one",main,text,"pane.count","value",5).status=="unsupported","inherited read-only use blocks edits")
	_check(_find(query,"one",main,text,"button.text",7).symbol.provenance=="native","native property readonly")
	_check(_rename(query,"one",main,text,"pressed={increment}","read",9).status=="collision","name capture rejected")
	_check(_rename(query,"one",main,text,"pressed={increment}","var",9).status=="invalid_identifier","keyword rejected")
	var alias_rename := _rename(query,"one",main,text,"</Pane>","SidePane",2)
	_check(alias_rename.status=="ok" and alias_rename.edits.size()==4,"one identity edits both tags, preload declaration and type")
	var dirty := text.replace("return pane.count","return pane.count + pane.count")
	documents[main] = {"text":dirty,"revision":"main-dirty"}
	started = Time.get_ticks_usec()
	var changed: Dictionary = query.update("two",documents,"res://",true)
	var updated := _find(query,"two",main,dirty,"pane.count",5)
	print("SDK292 dirty_us=",Time.get_ticks_usec()-started," reused=",changed.get("reused_documents"))
	_check(changed.reused_documents==2 and updated.references.size()==5,"one dirty overlay and two reused parses")
	_check(query.references("one",main,0,0).status=="stale_snapshot","stale snapshot")
	_check(query.references("two",main,0,1000).status=="invalid_position","column cannot spill")
	_check(query.update("two",{}).status=="revision_conflict","snapshot identity immutable")
	var with_dynamic := dirty+"\nfunc dynamic(target, key: String):\n    return target.get(key) + target.count\n"
	documents[main] = {"text":with_dynamic,"revision":"main-dynamic"}
	query.update("three",documents,"res://",true)
	_check(_find(query,"three",main,with_dynamic,"target.count",7).status=="unsupported","dynamic target unresolved")
	_check(_rename(query,"three",main,with_dynamic,"pane.count","total",5).status=="incomplete","dynamic access blocks candidate edits")
	var with_named_access := text+"\nfunc lookup(pane: Pane):\n    return pane.get(\"total\")\n"
	documents[main] = {"text":with_named_access,"revision":"main-named-access"}
	query.update("named",documents,"res://",true)
	_check(_rename(query,"named",main,with_named_access,"pane.count","total",5).status=="collision","rename cannot capture existing named reflection")
	documents.erase(child)
	documents[main] = {"text":text,"revision":"main-1"}
	query.update("four",documents,"res://",true)
	var rename := _rename(query,"four",main,text,"pane.count","total",5)
	_check(rename.status=="ok" and rename.edits.size()==4,"closed cross-file bindable edits: "+str(rename))
	if rename.status=="ok":
		var edited := _apply(documents,rename.edits)
		_check("func echo(count: int)" in edited[panel].text and "self.count" in edited[main].text,"shadowed names unchanged")
		for path in edited:
			var file := FileAccess.open(path,FileAccess.WRITE)
			if file==null:
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
				file = FileAccess.open(path,FileAccess.WRITE)
			file.store_string(edited[path].text)
			file.close()
		_compile(compiler,map_type,edited[panel].text,panel,{})
		_compile(compiler,map_type,edited[main].text,main,{"return pane.total":"return pane.total"})
		var script = load("res://generated/Main.gd")
		_check(script!=null and script.can_instantiate(),"renamed native output loads")
		if script!=null and script.can_instantiate():
			var host: Node = script.new()
			root.add_child(host)
			await process_frame
			await process_frame
			var mounted: Node = host.find_child("Pane",true,false)
			if mounted==null and host.get_child_count()>0 and host.get_child(0).get_child_count()>0: mounted = host.get_child(0).get_child(0)
			_check(mounted!=null and mounted.get("total")==1 and host.read(mounted)==1,"renamed GGX attribute and typed receiver mount")
			if mounted!=null:
				mounted.bump()
				_check(mounted.get("total")==2,"bindable write survived rename")
			host.queue_free()
	if FileAccess.file_exists("res://Counter.gogo"):
		await _counter(query,compiler,map_type,addon)
	_source_only(query)
	print("SDK292_SOURCE_QUERIES checked=",checked," failed=",failed)
	quit(1 if failed else 0)

func _counter(query, compiler, map_type, addon: String) -> void:
	var path := "res://Counter.gogo"
	var source := FileAccess.get_file_as_string(path).replace("../../../addons/estragon",addon)
	source += "\n# count and increment are prose.\nfunc example(count: int) -> String:\n    return \"count 🐈 increment\" + str(count)\n"
	var documents := {path:{"text":source,"revision":"counter-dirty"}}
	query.update("counter",documents,"res://",true)
	var count := _rename(query,"counter",path,source,"var count","counter_value",4)
	var handler := _rename(query,"counter",path,source,"pressed={increment}","increase",9)
	_check(count.status=="ok" and count.edits.size()==6,"real Counter declaration/read/write/binding rename: "+str(count))
	_check(handler.status=="ok" and handler.edits.size()==2,"real Counter GGX pressed rename: "+str(handler))
	if count.status!="ok" or handler.status!="ok": return
	var edits: Array = count.edits+handler.edits
	edits.sort_custom(func(a,b): return a.range.start.offset<b.range.start.offset)
	var edited: String = _apply(documents,edits)[path].text
	_check("func example(count: int)" in edited and "\"count 🐈 increment\"" in edited and "# count and increment are prose." in edited,"Counter preserves shadowed param, comment and string")
	_compile(compiler,map_type,edited,path,{"counter_value += 1":"counter_value += 1"})
	var script = load("res://generated/Counter.gd")
	if script==null or not script.can_instantiate():
		_check(false,"real renamed Counter native script")
		return
	var counter: Node = script.new()
	root.add_child(counter)
	await process_frame
	await process_frame
	var label := counter.get_node_or_null("UI/Panel/Count")
	var increment := counter.get_node_or_null("UI/Panel/Actions/Increment")
	var reset := counter.get_node_or_null("UI/Panel/Actions/Reset")
	_check(label!=null and increment!=null and reset!=null,"real Counter mounts after edit")
	if label!=null and increment!=null and reset!=null:
		increment.pressed.emit()
		await process_frame
		await process_frame
		_check(counter.get("counter_value")==1 and label.text=="Count: 1" and not reset.disabled,"renamed pressed handler/bindable/disabled update through native runtime")
		reset.pressed.emit()
		await process_frame
		await process_frame
		_check(counter.get("counter_value")==0 and label.text=="Count: 0" and reset.disabled,"reset uses renamed source and retains label")
	counter.free()

func _source_only(query) -> void:
	var browser := "res://Browser.gogo"
	var imported := "res://Imported.gd"
	var source := """extends Node2D
const Element = preload("res://node_modules/optional/Element.gd")
const Imported = preload("res://Imported.gd")
func build_view() -> Element:
    return <Imported answer={42} />
func local() -> int:
    var café: int = 1
    return café
"""
	var imported_text := """@tool
extends Node2D
var answer: int
static func _static_init() -> void:
    var file := FileAccess.open("user://authored-code-ran", FileAccess.WRITE)
    file.store_string("unexpected")
"""
	var file := FileAccess.open(imported,FileAccess.WRITE)
	file.store_string(imported_text)
	file.close()
	var documents := {
		browser: {"text":source,"revision":"browse"},
		imported: {"text":imported_text,"revision":"readonly"},
	}
	query.update("source-only",documents,"/virtual/alternate-project",true)
	var property := _find(query,"source-only",browser,source,"answer")
	_check(property.status=="resolved" and property.symbol.declaration.path==imported and not property.symbol.editable,"alternate root can browse a read-only dirty import")
	_check(not FileAccess.file_exists("user://authored-code-ran"),"source analysis never initializes imported application code")
	var unicode := _rename(query,"source-only",browser,source,"return café","coffee",7)
	_check(unicode.status=="ok" and unicode.edits.size()==2 and unicode.edits[0].expected=="café","Unicode authored name can rename to supported spelling")
	var invalid := "extends Node\nfunc broken():\n    return (\n"
	query.update("invalid",{browser:{"text":invalid,"revision":"invalid"}})
	_check(query.references("invalid",browser,0,0).get("reason")=="invalid_authored_source","malformed dirty buffer has an explicit unsupported state")
	var initializer := """extends Node
var count: int
func test() -> int:
    var count: int = (
        count + 1
    )
    return count
"""
	query.update("initializer",{browser:{"text":initializer,"revision":"initializer"}})
	_check(_find(query,"initializer",browser,initializer,"count + 1").status=="unsupported","multiline local initializer with a shadowed name is conservative")
	_check(_rename(query,"initializer",browser,initializer,"return count","total",7).status=="incomplete","ambiguous initializer blocks otherwise local rename")
