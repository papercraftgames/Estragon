extends "runtime.gd"
## Exercise the same Counter document used by the live warning regression.
func run():
	var host = load("res://app/generated/CounterMaterial.gd").new()
	var commits: Array[int] = []
	var ids: Array[int] = []
	host.connect("render_complete",func(): commits.append(host.count))
	host.connect("cube_changed",func(_before,after): ids.append(after.get_instance_id() if after!=null else 0))
	root.add_child(host)
	await frames()
	var cube: MeshInstance3D = host.cube
	var panel = host.get_node("CounterView").get_layout_child("Panel")
	var increment = panel.get_layout_child("Actions").get_layout_child("Increment")
	await click(increment)
	await frames()
	check(host.count==1 and commits.has(1) and ids==[cube.get_instance_id()],"Counter short click commits once with one observable cube")
	var released := [0]
	increment.button_up.connect(func(): released[0] = host.count,CONNECT_ONE_SHOT)
	await mouse(increment,true)
	var deadline := Time.get_ticks_msec()+2500
	while host.count<4 and Time.get_ticks_msec()<deadline: await process_frame
	check(root.title=="Estragon Counter — holding","GGX down handler observes the active hold")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://counter-hold.png")
	await mouse(increment,false)
	await create_timer(0.2).timeout
	check(released[0]>=4 and host.count==released[0] and root.title=="Estragon Counter","Counter repeat changes bindable count and release finishes without another activation")
	check(host.cube==cube and ids.size()==1 and commits.has(released[0])
		and is_equal_approx(cube.rotation_degrees.z,float(released[0])) and increment.pressed.get_connections().size()==1,
		"repeat commits rotate the same 3D cube and preserve subscriptions")
	host.queue_free()
	await frames()
	if not failed: print("SDK_BATCH_COUNTER_OK")
	quit(1 if failed else 0)
