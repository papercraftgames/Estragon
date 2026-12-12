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
	var winner_events := []
	host.winner_changed.connect(func(previous,value): winner_events.append([instance_id(previous),instance_id(value)]))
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
	check(host.winner==first and winner==host.root_node.get_node("Keyed/Row3") and record.allocations==counts[0] and winner_events==[[instance_id(winner),instance_id(first)]],"keyed reorder selects current last retained instance without allocations")
	var removed_id := instance_id(first)
	host.items=[3,2]
	await frames()
	check(host.winner.id=="2" and host.complete==3 and winner_events.size()==2 and winner_events.back()==[removed_id,instance_id(host.winner)],"removing last occurrence selects previous surviving native item")
	host.items=[3,2,4]
	await frames()
	check(host.winner.id=="4" and host.complete==4,"new repeated occurrence becomes winner")
	var selected=host.winner
	host.winner=host.root_node.get_node("Keyed/Row3")
	host.tick+=1
	await frames()
	check(host.winner==selected,"successful retained commit restores the owned slot to its actual selected node")
	var previous=host.complete
	var event_count := winner_events.size()
	host.tick+=1
	await frames()
	check(host.winner==selected and host.unkeyed_winner==unkeyed and host.complete==previous+1,"successful unchanged retained commit emits exactly once")
	print("CORE03_EXPECTED_REJECTION_BEGIN")
	host.bad=true
	await frames()
	print("CORE03_EXPECTED_REJECTION_END")
	check(host.winner==selected and host.complete==previous+1 and host.winner.id=="4" and winner_events.size()==event_count,"invalid native id spread preserves entire previous tree/slots without signal")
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
	await observed_ids()
	await mixed_ids()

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
	check(host.completed==1 and host.inherited_node!=null and host.has_signal("inherited_node_changed"),"inherited effective build_view and native completion signal publish base helper ID")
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
var child_notified: bool=false
func _ready():render_complete.connect(committed)
func committed():
    completed+=1
    child_pending=self.child_host.internal_node==null
func child_changed(_previous: Node, value: Node):
    if value!=null and self.child_host!=null:
        child_notified=value==self.child_host.internal_node
func build_view()->Element:return <Node><Child id="child_host" internal_node_changed={child_changed} /></Node>
''',"IdParent")
	if parent==null: return
	host=parent.new()
	root.add_child(host)
	await frames()
	check(host.completed==1 and host.child_pending and host.child_notified and host.child_host.completed==1 and host.child_host.internal_node!=null,"parent ID identifies typed child host; independently scheduled child signal is its own barrier")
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

func observed_ids():
	# The example Anim is built by the ordinary build service in the consumer.
	var animation = load("res://app/generated/Anim.gd")
	var example = load("res://app/generated/AnimatedTarget.gd")
	check(animation != null and example != null,"direct-target animation example is built through the ordinary compiler")
	if animation==null or example==null: return
	var scene_host = example.new()
	var initial := []
	scene_host.render_complete.connect(func():
		var anim = scene_host.get_child(0).get_child(1)
		initial.append(anim.target)
	)
	root.add_child(scene_host)
	await frames()
	check(initial==[null,scene_host.cube],"exact mesh-first example settles automatically after one retained follow-up")
	await create_timer(0.15).timeout
	check(scene_host.cube!=null and scene_host.cube.position.y>0.0,"the executable example animates its native cube")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		check(capture.save_png("res://core-observable-ids.png")==OK,"native animation example renders a capture")
	scene_host.free()
	var script=compile('''extends Node3D
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
const Anim=preload("res://app/generated/Anim.gd")
@bindable var shown: bool=true
@bindable var version: int=1
@bindable var tick: int=0
func build_view()->Element:
    var revision = tick
    return <Node3D>
        <Anim id="consumer" target={cube} />
        {<MeshInstance3D id="cube" key={version} mesh={BoxMesh.new()} /> if shown else null}
        {<Node3D id="peer" key={"peer" + str(version)} /> if shown else null}
    </Node3D>
''',"ReactiveIds")
	if script==null: return
	var host=script.new()
	var cube_events := []
	var peer_events := []
	var target_events := []
	var completions := []
	host.cube_changed.connect(func(previous: MeshInstance3D,value: MeshInstance3D):
		cube_events.append([instance_id(previous),instance_id(value),instance_id(host.peer),value==host.cube])
	)
	host.peer_changed.connect(func(previous: Node3D,value: Node3D):
		peer_events.append([instance_id(previous),instance_id(value),instance_id(host.cube),value==host.peer])
	)
	host.render_complete.connect(func():
		completions.append(instance_id(host.cube))
		if completions.size()==1:
			check(host.consumer.target==null,"first commit publishes IDs before applying the observed follow-up")
			host.consumer.target_changed.connect(func(previous: Node3D,value: Node3D):
				target_events.append([instance_id(previous),instance_id(value)])
			)
	)
	root.add_child(host)
	await frames()
	var anim = host.consumer
	check(anim!=null and host.cube!=null and host.peer!=null,"consumer-first native tree mounts")
	if anim==null: host.free(); return
	var old := instance_id(host.cube)
	var old_peer := instance_id(host.peer)
	check(anim.target==host.cube and target_events==[[0,old]],"unqualified read retargets consumer authored before target")
	check(cube_events==[[0,old,old_peer,true]] and peer_events==[[0,old_peer,old,true]] and completions==[old,old],"first notifications see all sibling IDs and guarded completion")
	var observer_script=compile('''extends Node3D
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
const Source=preload("ReactiveIds.gd")
var source: Source
func build_view()->Element:
    return <Node3D name="ExternalView" visible={source.cube != null} />
''',"ExternalRead")
	if observer_script==null: host.free(); return
	var observer=observer_script.new()
	observer.source=host
	root.add_child(observer)
	await frames()
	var unrelated_script=compile('''extends Node
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
func build_view()->Element:return <Node />
''',"Unrelated")
	if unrelated_script==null: observer.free(); host.free(); return
	var unrelated=unrelated_script.new()
	root.add_child(unrelated)
	await frames()
	var record=State.records[host.get_instance_id()]
	var observer_record=State.records[observer.get_instance_id()]
	var unrelated_record=State.records[unrelated.get_instance_id()]
	var motion=anim._motion
	var runs: int=record.runs
	await create_timer(0.15).timeout
	check(host.cube.position.y>0.0 and runs==record.runs and observer_record.runs==1,"real tween moves retained mesh without invalidating reference readers")
	host.tick+=1
	await frames()
	check(record.runs==runs+1 and observer_record.runs==1 and anim._motion==motion and target_events.size()==1 and cube_events.size()==1,"unrelated state keeps consumer, tween and unchanged ID subscriptions stable")
	host.version=2
	await frames()
	var replacement := instance_id(host.cube)
	var new_peer := instance_id(host.peer)
	check(replacement!=old and cube_events==[[0,old,old_peer,true],[old,replacement,new_peer,true]] and peer_events.back()==[old_peer,new_peer,replacement,true],"compatible typed replacement emits one coherent old-to-new batch")
	check(host.consumer==anim and anim.target==host.cube and target_events==[[0,old],[old,replacement]] and not is_instance_id_valid(old),"replacement retargets retained consumer before old native target is freed")
	check(observer_record.runs==2 and unrelated_record.runs==1,"only the external typed reader invalidates")
	host.shown=false
	await frames()
	check(host.cube==null and host.peer==null and anim.target==null and anim._motion==null and cube_events.back()==[replacement,0,0,true] and cube_events.size()==3 and target_events.back()==[replacement,0],"conditional removal stops native behavior and emits one null transition")
	host.shown=true
	await frames()
	var reinserted := instance_id(host.cube)
	check(reinserted!=replacement and anim.target==host.cube and target_events.back()==[0,reinserted] and target_events.size()==4 and cube_events.size()==4,"reinsertion restarts behavior on the new native target")

	# Exercise the same multi-root prepare/rollback transaction used by Live
	# View. The valid root proposes new IDs before the later root rejects.
	record.live_sites["candidate"]=true
	observer_record.live_sites["candidate"]=true
	host.version=3
	var change_count := cube_events.size()
	var completed := completions.size()
	var previous_builder = observer_record.render_cache
	# A null receiver input would itself raise a GDScript error. Use a foreign
	# sibling name to fail the existing native preflight without script errors.
	var collision := Node3D.new()
	observer.get_child(0).name="PriorName"

	collision.name="ExternalView"
	observer.add_child(collision)
	var rejected: Dictionary=State.commit_live_view({"candidate":true})
	check(rejected.rejected==1 and rejected.renders==0 and observer_record.render_cache==previous_builder and cube_events.size()==change_count and completions.size()==completed and instance_id(host.cube)==reinserted,"Live View rejects a later root without publishing provisional IDs or completion")
	collision.free()
	host.version=2
	await frames()

	completed=completions.size()
	var removed=host.cube
	removed.free()
	check(host.cube==null and completions.size()==completed,"external exit synchronously clears reference without render_complete")
	await frames()
	check(host.consumer==anim and anim.target==host.cube and host.cube!=null and cube_events.size()==change_count+2 and cube_events[-2][0]==0 and cube_events[-2][1]==0 and target_events[-2]==[0,0] and target_events.back()==[0,instance_id(host.cube)],"external free emits a safe null previous value, then reactive reconciliation repairs the target")
	var before_suspend := cube_events.size()
	root.remove_child(host)
	check(host.cube==null and host.consumer==null and cube_events.size()==before_suspend+1,"suspension clears all IDs and coalesces descendant exits")
	await frames()
	root.add_child(host)
	await frames()
	check(host.consumer==anim and anim.target==host.cube and cube_events.size()==before_suspend+2,"reentry republishes retained native identity and retargets")
	observer.free()
	unrelated.free()
	host.free()
	await frames()
	check(State.records.is_empty() and State.dirty.is_empty(),"observable IDs release callbacks and queued observers on disposal")

func instance_id(value) -> int:
	return value.get_instance_id() if is_instance_valid(value) else 0

func mixed_ids():
	# This native shell has the previous compiler's plain slot and metadata.
	# A same-spelled authored signal on it must never be emitted by the runtime.
	var legacy = GDScript.new()
	legacy.resource_path="res://generated/Legacy.gd"
	legacy.source_code='''extends Node
const LegacyElement=preload("res://addons/estragon/runtime/composition/element.gd")
const _GOGO_COMPONENT_IDS_legacy = {"legacy": "Node"}
var legacy: Node
signal legacy_changed(previous: Node, value: Node)
func legacy_element() -> LegacyElement:
	var element = LegacyElement.new("Node")
	element.component_id = "legacy"
	element.declaration_owner = weakref(self)
	return element
'''
	var loaded := legacy.reload()
	check(loaded==OK,"previous generated slot shell loads")
	if loaded!=OK: return
	var file=FileAccess.open(legacy.resource_path,FileAccess.WRITE)
	file.store_string(legacy.source_code)
	file.close()
	var derived=compile('''extends "Legacy.gd"
const Element=preload("res://addons/estragon/runtime/composition/element.gd")
func build_view() -> Element:
    return <Node id="current">{legacy_element()}</Node>
''',"MixedIds")
	if derived==null: return
	var host=derived.new()
	var seen := []
	host.legacy_changed.connect(func(_old,_new): seen.append("legacy"))
	host.current_changed.connect(func(_old,_new): seen.append("current"))
	root.add_child(host)
	await frames()
	check(host.legacy!=null and host.current!=null and seen==["current"],"mixed scripts publish legacy slots without emitting unrelated signals")
	host.free()
