extends SceneTree


func _initialize() -> void:
	call_deferred("_run")

func _turns() -> void:
	for frame in range(3): await process_frame

func _run() -> void:
	var script = load("res://reactivity/generated/Conflict.gd")
	if script==null or not script.can_instantiate():
		quit(1)
		return
	var host: Node2D = script.new()
	root.add_child(host)
	await _turns()
	var managed := host.get_node("Managed")
	var stable: Label = managed.get_node("Stable")
	var changing: Label = managed.get_node("Before")
	var foreign := Label.new()
	foreign.name = "Occupied"
	managed.add_child(foreign)
	host.caption = "After"
	host.desired_name = "Occupied"
	await _turns()
	var rejected := stable.text=="Initial" and changing.name==&"Before" and foreign.get_parent()==managed
	foreign.name = "Released"
	host.caption = "Repaired"
	await _turns()
	var repaired := stable.text=="Repaired" and managed.get_node("Occupied")==changing and managed.get_node("Released")==foreign
	host.free()
	print("SDK292_CONTEXT rejected=",rejected," repaired=",repaired)
	quit(0 if rejected and repaired else 1)
