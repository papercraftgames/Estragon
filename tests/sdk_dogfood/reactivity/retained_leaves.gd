extends SceneTree

const Profile = preload("res://addons/estragon/runtime/composition/profile.tres")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if condition: return
	failures += 1
	printerr("FAIL ",message)

func _turns() -> void:
	for frame in range(4): await process_frame

func _run() -> void:
	var script = load("res://reactivity/generated/LeafContext.gd")
	if script==null or not script.can_instantiate():
		quit(1)
		return
	var host: Node2D = script.new()
	host.shared = host.make_leaf()
	root.add_child(host)
	await _turns()
	var managed := host.get_node("Managed")
	var first: Node2D = managed.get_node("First")
	var a: Label = first.get_child(0)
	var b: Label = managed.get_node("Second").get_child(0)
	var status: Label = managed.get_node("Status")
	_check(a!=b and a.text=="Initial" and b.text=="Initial","shared description independently mounted")
	a.text = "Native override"
	Profile.set_enabled(true)
	Profile.reset()
	host.revision = 1
	await _turns()
	var counts: Dictionary = Profile.snapshot().counts
	Profile.set_enabled(false)
	_check(counts.get("retained_leaf_reconciles",0)==2 and a.text=="Native override" and status.text=="1","value equality preserves native override per mount")
	var parking := Node2D.new()
	host.add_child(parking)
	first.remove_child(a)
	parking.add_child(a)
	host.revision = 2
	await _turns()
	_check(a.get_parent()==first and a.text=="Native override","externally moved node follows normal retained reparenting")
	host.shared.properties.text = "Changed"
	host.revision = 3
	await _turns()
	_check(a.text=="Changed" and b.text=="Changed" and first.get_child(0)==a,"mutating same cached description updates both mounts")
	host.shared.properties.text = 123
	host.revision = 4
	await _turns()
	_check(a.text=="Changed" and b.text=="Changed" and status.text=="3","invalid mutable input rolls back entire transaction")
	host.shared.properties.text = "Repaired"
	host.revision = 5
	await _turns()
	_check(a.text=="Repaired" and b.text=="Repaired" and status.text=="5","invalid leaf repairs through existing transaction")
	var foreign := Node.new()
	foreign.name = "Foreign"
	a.add_child(foreign)
	host.show_first = false
	await _turns()
	_check(not is_instance_valid(a) and foreign.get_parent()==host and b.text=="Repaired","removal rescues foreign descendants and keeps other mount")
	host.show_first = true
	await _turns()
	var new_first := managed.get_node("First")
	_check(new_first.get_child(0).text=="Repaired" and managed.get_node("Second").get_child(0)==b,"replacement and surviving mount retain independent ownership")
	root.remove_child(host)
	root.add_child(host)
	await _turns()
	host.revision = 6
	await _turns()
	_check(managed.get_node("Second").get_child(0)==b and status.text=="6","suspend/reentry retains native output and updates")
	host.free()
	print("SDK294_RETAINED_LEAVES checked=",checks," failed=",failures)
	quit(1 if failures else 0)
