extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)

func settle() -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw

func image() -> Image:
	return root.get_texture().get_image()

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	Input.parse_input_event(motion)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

func run() -> void:
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var home = load("res://app/generated/Home.gd").new()
	root.add_child(home)
	await settle()
	var entry = home.get_node("UI")
	var body = entry.get_layout_children()[0].get_layout_child(&"Body")
	var panel = body.get_layout_child(&"Panel")
	var local = panel.get_layout_child(&"Local")
	var app = panel.get_layout_child(&"App")
	var field_panel = body.get_layout_child(&"FieldPanel")
	var field = field_panel.get_layout_child(&"Field")
	var point: Vector2 = app.global_position + app.layout_size*0.5
	var local_before: Vector2 = local.global_position
	var range_before: Vector2 = body.scroll_range
	check(is_equal_approx(app.global_position.x+app.layout_size.x,620) and is_equal_approx(app.global_position.y,20),"app logical top-right")
	var frame := image()
	var painted := not frame.get_pixelv(Vector2i(point)).is_equal_approx(Color("#202020"))
	frame.save_png("res://clip-escape.png")
	await click(point)
	check(painted != baseline,"application button rendered at its logical location")
	check(home.app_clicks == (0 if baseline else 1),"application button click dispatched exactly once when visible")
	print("CLIP_ESCAPE_FRAME app=",app.global_position," size=",app.layout_size," sample=",frame.get_pixelv(Vector2i(point))," clicks=",home.app_clicks," local=",local_before," range=",range_before)
	if not baseline:
		await click(field.global_position + Vector2(35,14))
		check(root.gui_get_focus_owner() is LineEdit,"native input focuses outside Body")
		body.scroll_offset = Vector2(0,60)
		await settle()
		check(local.global_position.is_equal_approx(local_before-Vector2(0,60)),"local button follows scroll")
		check(body.scroll_range==range_before,"application positions leave range unchanged")
		check((app.global_position+app.layout_size*0.5).is_equal_approx(point),"app button stationary during scroll")
		home.body_visible = false
		await settle()
		check(not app.is_visible_in_tree() and not field.is_visible_in_tree(),"logical ancestor hides escaped children")
	home.free()
	await settle()
	print("CLIP_ESCAPE_SCENE ",checks," assertions, failures=",failures)
	if failures==0: print("CLIP_ESCAPE_SCENE_OK")
	quit(0 if failures==0 else 1)
