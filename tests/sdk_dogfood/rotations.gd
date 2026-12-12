extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition: return
	failures += 1
	printerr("FAIL ",label)

func _turns() -> void:
	for frame in range(4): await process_frame

func _compile(name: String):
	var compiler = load("res://addons/estragon/compiler/compiler.gd")
	var path := "res://fixtures/"+name+".gogo"
	var output := "res://fixtures/generated/"+name+".gd"
	var result = compiler.compile(FileAccess.get_file_as_string(path),path,output)
	_check(result.ok,"compile "+name)
	if not result.ok:
		for diagnostic in result.diagnostics: printerr(diagnostic.format())
		return null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var file := FileAccess.open(output,FileAccess.WRITE)
	file.store_string(result.code)
	file.close()
	return load(output)

func _run() -> void:
	root.size = Vector2i(520,310)
	var pure_script = _compile("Rotations")
	var owner_script = _compile("Owner")
	if pure_script==null or owner_script==null:
		quit(1)
		return
	var pure: Node = pure_script.new()
	root.add_child(pure)
	await _turns()
	var world := pure.get_node_or_null("World")
	_check(world is Node3D,"pure Gogo world mounts")
	var owner: Node = owner_script.new()
	if world==null:
		root.add_child(owner)
		await _turns()
		_check(owner.has_node("CounterView"),"exact owner Gogo view mounts")
		print("SDK292_ROTATIONS_BASELINE blocked=",failures)
		quit(1)
		return
	var cube := world.get_node("Cube") as MeshInstance3D
	var light := world.get_node("Light") as DirectionalLight3D
	var derived := world.get_node("Nested/Derived") as MeshInstance3D
	_check(cube.rotation_degrees.is_equal_approx(Vector3(25,35,0)),"native Cube degrees")
	_check(cube.rotation.is_equal_approx(Vector3(deg_to_rad(25),deg_to_rad(35),0)),"native Cube radians")
	_check(light.rotation_degrees.is_equal_approx(Vector3(-45,-30,0)),"native Light degrees")
	_check(derived.get_script().resource_path.ends_with("fancy_mesh.gd") and derived.rotation_degrees.is_equal_approx(Vector3(25,35,0)),"script-derived initial native degrees")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		var center := picture.get_pixel(picture.get_width()/2,picture.get_height()/2)
		var corner := picture.get_pixel(10,10)
		_check(absf(center.v-corner.v)>0.15,"actual rendered and lit cube differs from background")
		_check(picture.save_png("res://cube.png")==OK,"native cube capture")
	pure.degrees = Vector3(-15,50,5)
	await _turns()
	_check(derived.rotation_degrees.is_equal_approx(Vector3(-15,50,5)),"reactive degree changes")
	pure.mode = 1
	await _turns()
	_check(derived.rotation.is_equal_approx(Vector3(0.125,0.25,0.375)),"explicit reactive radians")
	pure.mode = 2
	await _turns()
	_check(derived.rotation_degrees.is_equal_approx(Vector3(1,2,3)),"removed rotation restores script native default")
	pure.mode = 3
	await _turns()
	_check(derived.rotation_degrees.is_equal_approx(Vector3(1,2,3)),"invalid scalar preserves prior native value")
	_check(world.get_node("Nested/Derived")==derived and world.get_node("Cube")==cube,"invalid transaction retains tree and identity")
	pure.mode = 0
	await _turns()
	_check(derived.rotation_degrees.is_equal_approx(Vector3(-15,50,5)),"failed branch repairs reactively")
	_check(world.get_node("Nested/Derived")==derived,"identity survives repair")
	var weak_cube: WeakRef = weakref(cube)
	pure.free()
	await _turns()
	_check(weak_cube.get_ref()==null,"native tree lifetime cleanup")
	root.add_child(owner)
	await _turns()
	var mixed: Node = owner.find_child("World",true,false)
	_check(owner.has_node("CounterView") and mixed is Node3D,"exact mixed Gogo owner tree mounts")
	if mixed!=null:
		var mixed_cube := mixed.get_node("Cube") as MeshInstance3D
		var mixed_light: DirectionalLight3D
		for node in mixed.get_children():
			if node is DirectionalLight3D: mixed_light = node
		_check(mixed_light!=null and mixed_light.rotation_degrees.is_equal_approx(Vector3(-45,-30,0)),"mixed light degree authority")
		_check(mixed_cube.rotation_degrees.is_equal_approx(Vector3(25,35,0)) and mixed_cube.rotation.is_equal_approx(Vector3(deg_to_rad(25),deg_to_rad(35),0)),"mixed Cube retains native transforms")
		owner.increment()
		await _turns()
		_check(owner.count==1 and mixed.get_node("Cube")==mixed_cube,"mixed Counter update retains Cube")
	owner.free()
	var canvas_script = _compile("CanvasRotations")
	if canvas_script!=null:
		var host: Node = canvas_script.new()
		root.add_child(host)
		await _turns()
		var canvas := host.get_node_or_null("Canvas") as Node2D
		_check(canvas!=null,"scalar 2D canvas mounts")
		if canvas!=null:
			_check(is_equal_approx(canvas.rotation,deg_to_rad(30)) and is_equal_approx(canvas.skew,0.1) and canvas.scale.is_equal_approx(Vector2(2,1.5)),"2D degrees/skew/scale")
			var degrees: Control = canvas.get_node("DegreeControl")
			var radians: Control = canvas.get_node("RadianControl")
			var node: Node2D = canvas.get_node("RadianNode")
			_check(is_equal_approx(degrees.rotation,deg_to_rad(25)) and is_equal_approx(radians.rotation,0.25) and is_equal_approx(node.rotation,0.5),"Control and Node2D scalar rotations")
		host.free()
	print("SDK292_ROTATIONS checked=",checks," failed=",failures)
	quit(1 if failures else 0)
