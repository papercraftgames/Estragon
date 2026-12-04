extends SceneTree

const Entry = preload("res://addons/estragon/runtime/node/estragon_2d.gd")
const NativeButton = preload("res://addons/estragon/runtime/node/button.gd")
var clicks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func frame() -> Image:
	for index in range(3): await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func click(point: Vector2) -> void:
	for pressed in [true, false]:
		var input := InputEventMouseButton.new()
		input.position = point
		input.button_index = MOUSE_BUTTON_LEFT
		input.pressed = pressed
		Input.parse_input_event(input)
		await process_frame

func run() -> void:
	var outer := Control.new()
	outer.size = Vector2(390,300)
	outer.clip_contents = true
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(outer)
	var entry = Entry.new()
	entry.width = 510
	entry.height = 300
	entry.background_color = Color("#202020")
	outer.add_child(entry)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(30,70)
	clip.size = Vector2(150,160)
	clip.scale = Vector2(1.2,1.2)
	entry.add_child(clip)
	var host := Node2D.new()
	entry.add_child(host)
	host.transform = clip.get_transform()
	var branch := Node2D.new()
	clip.add_child(branch)
	branch.position = Vector2(160,0)
	var button = NativeButton.new()
	button.apply_layout_size(Vector3(110,38,0))
	button.background_color = Color("#ac2333")
	button.text = "Matrix"
	branch.add_child(button)
	entry._get_pointer_router().register_button(button)
	button.pressed.connect(func(): clicks += 1)
	var field := LineEdit.new()
	field.position = Vector2(0,60)
	field.size = Vector2(230,42)
	field.text = "Native field"
	branch.add_child(field)
	for mode in ["ancestry","top-level","host"]:
		if mode=="top-level":
			var global_before: Transform2D = branch.global_transform
			branch.top_level = true
			branch.global_transform = global_before
		if mode=="host":
			branch.top_level = false
			branch.reparent(host,false)
			branch.scale = Vector2.ONE
			branch.position = Vector2(160,0)
			entry._get_pointer_router().register_button(button)
		var view := await frame()
		var button_point: Vector2 = button.to_global(Vector2(12,12))
		var field_point := field.get_global_transform()*Vector2(12,14)
		var outer_point := field.get_global_transform()*Vector2(200,14)
		var before := clicks
		await click(button_point)
		await click(field_point)
		var hit := clicks>before
		var focused := field.has_focus()
		if focused: field.release_focus()
		await click(outer_point)
		var outer_hit := field.has_focus()
		if outer_hit: field.release_focus()
		var painted := view.get_pixelv(Vector2i(button_point)).r>0.4
		var outer_painted := view.get_pixelv(Vector2i(outer_point)).is_equal_approx(view.get_pixel(500,150)) == false
		print("CLIP_ESCAPE_MATRIX ",mode," painted=",painted," hit=",hit," focus=",focused," outer_painted=",outer_painted," outer_focus=",outer_hit," basis=",branch.global_transform)
		view.save_png("res://matrix-"+mode+".png")
		if mode=="ancestry" and (painted or hit or focused): failures += 1
		if mode=="host" and (not painted or not focused or not hit or outer_hit or outer_painted): failures += 1
	if failures==0: print("CLIP_ESCAPE_MATRIX_OK")
	quit(0 if failures==0 else 1)
