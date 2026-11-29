extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
const State=preload("res://addons/estragon/runtime/composition/state.tres")
var checks:=0
var failures:=0
func check(value: bool,label: String):
	checks+=1
	print("CORE03_NATIVE ",label,": ",value)
	if not value: failures+=1
func frames():
	for index in range(8): await process_frame
func compile(text: String, name: String):
	var compiled=Compiler.compile(text,"res://"+name+".gogo","res://generated/"+name+".gd")
	for diagnostic in compiled.diagnostics: print(diagnostic.format())
	check(compiled.ok,"compile "+name)
	if not compiled.ok: return null
	var script=GDScript.new()
	script.resource_path="res://generated/"+name+".gd"
	script.source_code=compiled.code
	check(script.reload()==OK,"native typed semantics "+name)
	if not script.can_instantiate(): return null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(script.resource_path.get_base_dir()))
	var file=FileAccess.open(script.resource_path,FileAccess.WRITE)
	if file==null:
		check(false,"isolated fixture output is writable")
		return null
	file.store_string(compiled.code)
	file.close()
	return script
func _initialize(): run.call_deferred()
func run():
	var script=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
const NativeID=preload("res://app/native_id.gd")
@bindable var items: Array=[1,2,3]
@bindable var show: bool=true
@bindable var bad: bool=false
@bindable var tick: int=0
var complete: int=0
var ready_null: bool=false
var complete_valid: bool=true
var mutate_once: bool=false
var outside: Element
var incoming: Element
func _ready():
    ready_null=self.root_node==null and self.winner==null
    render_complete.connect(committed)
func committed():
    complete+=1
    complete_valid=complete_valid and self.root_node!=null and self.root_node.get_parent()==self and self.winner!=null and self.winner.id==str(self.items[-1])
    self.winner.set_process(false)
    if mutate_once:
        mutate_once=false
        self.tick+=1
func row(item)->Element:
    return <NativeID id="winner" key={item} name={"Row"+str(item)} {...{"id":12 if self.bad else str(item)}} />
func singleton()->Element:return <Node id="unkeyed_winner" />
func discarded()->Element:return <Node id="never_mounted" />
func build_view()->Element:
    var ignored=discarded()
    var observe=self.tick
    return <Node id="root_node"><Node name="Keyed">{self.items.map(func(item): return row(item))}</Node><Node name="Repeat">{singleton()}{[singleton(),null]}</Node><Node name="Last">{singleton()}</Node>{<Node id="conditional" /> if self.show else null}{self.incoming}</Node>
''',"Ids")
	if script==null: quit(1); return
	var host=script.new()
	check(host.root_node==null and host.winner==null and host.never_mounted==null,"construction leaves all typed fields null")
	var outside=host.row(99)
	check(host.winner==null and outside!=null,"description evaluation outside rendering never writes fields")
	root.add_child(host)
	await frames()
	check(host.ready_null and host.complete==1 and host.complete_valid,"normal READY connection sees first completed native tree and properties")
	var winner=host.winner
	var first=host.root_node.get_node("Keyed/Row1")
	var unkeyed=host.unkeyed_winner
	check(winner==host.root_node.get_node("Keyed/Row3") and winner.id=="3" and not winner.is_processing(),"actual typed native member supports imperative calls and independent native id")
	check(host.unkeyed_winner==host.root_node.get_node("Last").get_child(0) and host.never_mounted==null,"normalized preorder selects last cached unkeyed occurrence; discarded helper stays null")
	check(winner.name=="Row3" and winner.get_meta_list().is_empty() and winner.owner==null,"ID never leaks into native name/metadata/persistent ownership")
	var record=State.records[host.get_instance_id()]
	var counts=[record.allocations,record.writes,record.runs,host.complete]
	await frames()
	check(counts==[record.allocations,record.writes,record.runs,host.complete],"no idle render, signal or field work")
	host.items=[3,2,1]
	await frames()
	check(host.winner==first and winner==host.root_node.get_node("Keyed/Row3") and record.allocations==counts[0],"keyed reorder selects current last retained instance without allocations")
	host.items=[3,2]
	await frames()
	check(host.winner.id=="2" and host.complete==3,"removing last occurrence selects previous surviving native item")
	host.items=[3,2,4]
	await frames()
	check(host.winner.id=="4" and host.complete==4,"new repeated occurrence becomes winner")
	var selected=host.winner
	host.winner=host.root_node.get_node("Keyed/Row3")
	host.tick+=1
	await frames()
	check(host.winner==selected,"successful retained commit restores the owned slot to its actual selected node")
	var previous=host.complete
	host.tick+=1
	await frames()
	check(host.winner==selected and host.unkeyed_winner==unkeyed and host.complete==previous+1,"successful unchanged retained commit emits exactly once")
	print("CORE03_EXPECTED_REJECTION_BEGIN")
	host.bad=true
	await frames()
	print("CORE03_EXPECTED_REJECTION_END")
	check(host.winner==selected and host.complete==previous+1 and host.winner.id=="4","invalid native id spread preserves entire previous tree/slots without signal")
	host.bad=false
	await frames()
	check(host.complete==previous+2 and host.winner==selected,"repair commits once with retained winner")
	var foreign=script.new()
	print("CORE03_EXPECTED_REJECTION_BEGIN")
	host.incoming=foreign.row(20)
	host.tick+=1
	await frames()
	print("CORE03_EXPECTED_REJECTION_END")
	check(host.winner==selected and foreign.winner==null and host.complete==previous+2,"foreign lexical owner rejects before native or slot mutation")
	host.incoming=null
	host.tick+=1
	await frames()
	foreign.free()
	host.show=false
	await frames()
	check(host.conditional==null,"conditional removal clears slot before native disposal")
	host.show=true
	await frames()
	check(host.conditional!=null,"conditional restoration republishes actual node")
	previous=host.complete
	host.mutate_once=true
	host.tick+=1
	await frames()
	check(host.complete==previous+2 and host.complete_valid,"completion handler state change schedules exactly one guarded follow-up")
	previous=host.complete
	selected=host.winner
	selected.free()
	check(host.winner!=selected and host.winner!=null and host.winner.id=="2" and host.complete==previous,"native free immediately repairs surviving winner without success notification")
	host.render_complete.disconnect(host.committed)
	host.items=[]
	await frames()
	check(host.winner==null,"all repeated occurrences removed clears field")
	root.remove_child(host)
	check(host.root_node==null and host.unkeyed_winner==null and host.conditional==null,"suspend clears inactive slots synchronously")
	root.add_child(host)
	await frames()
	check(host.root_node!=null and host.unkeyed_winner!=null and host.winner==null,"successful reentry republishes live retained tree")
	var independent=script.new()
	root.add_child(independent)
	await frames()
	check(independent.winner!=null and independent.winner!=host.winner and independent.root_node!=host.root_node,"different class instances own independent named storage")
	independent.free()
	host.free()
	await frames()
	check(State.records.is_empty() and State.dirty.is_empty(),"disposal releases records, selection callbacks and queued work")
	await inheritance_checks()
	print("CORE03_NATIVE_ASSERTIONS ",checks," failures=",failures)
	if failures==0: print("CORE03_NATIVE_OK")
	quit(0 if failures==0 else 1)
func inheritance_checks():
	var base=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
func make()->Element:return <Node id="inherited_node" />
func build_view()->Element:return <Node>{make()}</Node>
''',"IdBase")
	if base==null: return
	var derived=compile('extends "IdBase.gd"\nvar completed: int=0\nfunc _ready():render_complete.connect(func(): completed+=1)\n',"IdDerived")
	if derived==null: return
	var host=derived.new()
	root.add_child(host)
	await frames()
	check(host.completed==1 and host.inherited_node!=null,"inherited effective build_view and native completion signal publish base helper ID")
	var packed=PackedScene.new()
	check(packed.pack(host)==OK,"native host with named transient tree packs")
	host.free()
	var restored=packed.instantiate()
	check(restored.inherited_node==null,"pack/reload never serializes live ID pointer")
	root.add_child(restored)
	await frames()
	check(restored.inherited_node!=null and restored.completed==1,"packed host reconstructs named tree and first completion")
	restored.free()
	var child=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
var completed: int=0
func _ready():render_complete.connect(func(): completed+=1)
func build_view()->Element:return <Node id="internal_node" />
''',"IdChild")
	if child==null: return
	var parent=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
const Child=preload("IdChild.gd")
var completed: int=0
var child_pending: bool=false
func _ready():render_complete.connect(committed)
func committed():
    completed+=1
    child_pending=self.child_host.internal_node==null
func build_view()->Element:return <Node><Child id="child_host" /></Node>
''',"IdParent")
	if parent==null: return
	host=parent.new()
	root.add_child(host)
	await frames()
	check(host.completed==1 and host.child_pending and host.child_host.completed==1 and host.child_host.internal_node!=null,"parent ID identifies typed child host; independently scheduled child signal is its own barrier")
	host.free()
	await frames()
	check(State.records.is_empty(),"independent nested subtree disposal releases both computations")
	var no_ids=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
@bindable var tick: int=0
var completed: int=0
func _ready():render_complete.connect(func(): completed+=1)
func build_view()->Element:
    var current=self.tick
    return <Node />
''',"NoIds")
	if no_ids==null: return
	host=no_ids.new()
	root.add_child(host)
	await frames()
	check(host.completed==1,"component with zero IDs emits first native completion")
	host.tick+=1
	await frames()
	check(host.completed==2,"no-ID retained reconciliation emits once even with unchanged native tree")
	await frames()
	check(host.completed==2,"no-ID idle frames emit nothing")
	host.free()
	var owned=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
func build_view()->Element:return <Node id="id" />
''',"OwnedId")
	if owned==null: return
	var owned_property: Dictionary={}
	for property in owned.get_script_property_list():
		if str(property.name)=="id": owned_property=property
	check(not owned_property.is_empty() and not preload("res://addons/estragon/runtime/composition/native_attributes.gd").writable("Node",owned,"id",owned_property),"ordinary native attribute validation cannot overwrite hoisted storage through an id spread")
	var writable=load("res://app/native_id.gd")
	for property in writable.get_script_property_list():
		if str(property.name)=="id": owned_property=property
	check(preload("res://addons/estragon/runtime/composition/native_attributes.gd").writable("Node",writable,"id",owned_property),"authored real native id remains an ordinary writable property")
