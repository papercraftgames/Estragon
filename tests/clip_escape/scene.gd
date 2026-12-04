extends SceneTree

const Hosts = preload("res://addons/estragon/runtime/node/internal/composition_hosts.tres")
const Composition = preload("res://addons/estragon/runtime/composition/state.tres")
const Box = preload("res://addons/estragon/runtime/node/box.gd")
const Entry = preload("res://addons/estragon/runtime/node/estragon_2d.gd")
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

func mouse_button(point: Vector2, pressed: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	Input.parse_input_event(motion)
	await mouse_button(point,true)
	await mouse_button(point,false)

func press_key(code: Key, unicode := 0) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.unicode = unicode
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame

func run() -> void:
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var home = load("res://app/generated/Home.gd").new()
	root.add_child(home)
	await settle()
	var entry = home.get_node("UI")
	var base = entry.get_layout_children()[0]
	var body = base.get_layout_child(&"Body")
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
		await interactions(home,entry,body,panel,local,app,field_panel,field,point,range_before,local_before)
		await scope_probe()
		await pack_probe()
	home.free()
	await settle()
	if not baseline:
		check(Hosts.presentations.is_empty() and Hosts.presentation_groups.is_empty() and Hosts.presentation_slots.is_empty(),"free releases native proxies and weak logical slots")
	print("CLIP_ESCAPE_SCENE ",checks," assertions, failures=",failures)
	if failures==0: print("CLIP_ESCAPE_SCENE_OK")
	quit(0 if failures==0 else 1)

func interactions(home, entry, body, panel, local, app, field_panel, field, point: Vector2, range_before: Vector2, local_before: Vector2) -> void:
	var ordinary := LineEdit.new()
	entry.add_child(ordinary)
	ordinary.position = app.global_position
	ordinary.size = app.layout_size
	# A transformed native Control owns its own geometry instead of joining layout.
	ordinary.scale = Vector2(1.01,1.01)
	await settle()
	await click(point)
	check(home.app_clicks==2 and not ordinary.has_focus(),"overlay button intercepts ordinary native Control in the same z stratum")
	check(not Hosts.is_presented(body.get_layout_child(&"Scalar")),"scalar @ measurement never selects presentation attachment")
	await click(field.global_position + Vector2(35,14))
	var edit := root.gui_get_focus_owner() as LineEdit
	check(edit!=null and field.is_ancestor_of(edit),"native input focuses outside Body")
	if edit!=null:
		edit.caret_column = edit.text.length()
		await press_key(KEY_Z,122)
		check(home.caption.ends_with("z"),"native key edits the retained two-way Gogo binding")
		edit.caret_column = 2
		home.anchor = "12px"
		home.anchor_x = "20px"
		await settle()
		check(field_panel.get_parent()==body._composition_child_parent() and root.gui_get_focus_owner()==edit and edit.caret_column==2,"local reattachment preserves focus and caret")
		home.anchor = "@20px"
		home.anchor_x = "@160px"
		await settle()
		check(Hosts.is_presented(field_panel) and root.gui_get_focus_owner()==edit and edit.caret_column==2,"app reattachment preserves focus and caret")
		await press_key(KEY_TAB)
		check(root.gui_get_focus_owner()!=edit and root.gui_get_focus_owner()!=null,"Tab advances native focus from escaped field")
	body.scroll_offset = Vector2(0,60)
	await settle()
	check(local.global_position.is_equal_approx(local_before-Vector2(0,60)),"local button follows scroll")
	check(body.scroll_range==range_before,"application positions leave range unchanged")
	check((app.global_position+app.layout_size*0.5).is_equal_approx(point),"app button stationary during scroll")
	var frame_before: Transform2D = panel.global_transform
	panel.scale = Vector2(1.08,1.08)
	panel.rotation = 0.12
	await settle()
	check(app.global_transform.x.is_equal_approx(panel.global_transform.x),"overlay keeps inherited native basis")
	check(is_equal_approx((panel.global_transform*Vector2(app.position.x+app.layout_size.x,app.position.y)).x,620),"rotated trailing anchor retains affine corner")
	panel.transform = frame_before if panel.get_parent()==entry else Transform2D(0,panel.position)
	body.scroll_offset = Vector2.ZERO
	home.anchor = "90px"
	await settle()
	var mixed_local_y: float = field_panel.global_position.y
	body.scroll_offset = Vector2(0,50)
	await settle()
	check(is_equal_approx(field_panel.global_position.y,mixed_local_y-50) and is_equal_approx(field_panel.global_position.x+field_panel.layout_size.x,480),"app X/local Y escapes as one subtree and retains local scroll")
	var wheel_point: Vector2 = field.global_position+Vector2(35,14)
	var view_clip: Control = body._scroll._clip
	var clip_point: Vector2 = view_clip.get_global_transform_with_canvas().affine_inverse()*wheel_point
	check(Rect2(Vector2.ZERO,view_clip.size).has_point(clip_point),"native overlay input overlaps the original scroller")
	await mouse_button(wheel_point,true,MOUSE_BUTTON_WHEEL_DOWN)
	await mouse_button(wheel_point,false,MOUSE_BUTTON_WHEEL_DOWN)
	check(body.scroll_offset.y==50,"wheel over an escaped native hit surface does not scroll the original parent")
	home.anchor_x = "auto"
	home.anchor = "@20px"
	await settle()
	var mixed_local_x: float = field_panel.global_position.x
	body.position.x += 20
	await settle()
	check(is_equal_approx(field_panel.global_position.x,mixed_local_x+20) and is_equal_approx(field_panel.global_position.y,20),"app Y/auto X keeps logical native movement")
	body.position.x -= 20
	home.anchor = "@20px"
	home.anchor_x = "@160px"
	root.size = Vector2i(760,520)
	await settle()
	check(is_equal_approx(app.global_position.x+app.layout_size.x,740),"right anchor tracks native viewport resize")
	image().save_png("res://clip-escape-resized.png")
	root.size = Vector2i(640,480)
	body.scroll_offset = Vector2.ZERO
	await settle()
	var forward: Array[int] = [1,2]
	home.order = forward
	await settle()
	var peer = panel.get_layout_child(&"Peer1")
	var other = panel.get_layout_child(&"Peer2")
	var selected := [0]
	peer.pressed.connect(func(): selected[0] = 1)
	other.pressed.connect(func(): selected[0] = 2)
	await click(point)
	check(selected[0]==2,"equal-z native GUI chooses last logical peer")
	var reverse: Array[int] = [2,1]
	home.order = reverse
	await settle()
	await click(point)
	check(selected[0]==1 and panel.get_layout_child(&"Peer1")==peer,"keyed reorder updates native GUI order without replacing peers")
	var idle := [Hosts.presentation_work(),entry.get_layout_stats(),Composition.records[home.get_instance_id()].runs]
	await settle()
	check(idle==[Hosts.presentation_work(),entry.get_layout_stats(),Composition.records[home.get_instance_id()].runs],"idle leaves attachment, layout and reconciliation counts stable")
	var empty: Array[int] = []
	home.order = empty
	home.clipping = true
	home.scrolling = false
	await settle()
	check(Hosts.is_presented(app),"clip-only nested boundaries still escape without scrolling")
	home.clipping = false
	await settle()
	check(not Hosts.is_presented(app) and app.get_parent()==panel._composition_child_parent(),"no intervening clip restores normal placement")
	home.scrolling = true
	await settle()
	check(Hosts.is_presented(app),"scroll toggle reattaches the same Button")
	var clicks_before_hide: int = home.app_clicks
	await mouse_button(point,true)
	check(entry._get_pointer_router().has_capture(),"native GUI press starts Entry pointer capture")
	home.body_visible = false
	await settle()
	await mouse_button(point,false)
	check(home.app_clicks==clicks_before_hide and not entry._get_pointer_router().has_capture(),"hiding the logical owner cancels capture and suppresses release")
	check(not app.is_visible_in_tree() and not field.is_visible_in_tree(),"logical ancestor hides escaped children")
	check(root.gui_get_focus_owner()==null or not body.is_ancestor_of(root.gui_get_focus_owner()),"hidden branch drops native focus")
	home.body_visible = true
	await settle()
	var recorded: int = home.app_clicks
	entry.padding = 50
	entry.clip_content = true
	await settle()
	await click(point)
	check(home.app_clicks==recorded,"Entry clip remains authoritative for input")
	check(not image().get_pixelv(Vector2i(point)).is_equal_approx(Color("#666666")),"Entry clip remains authoritative for paint")
	entry.clip_content = false
	entry.padding = 0
	await settle()
	home.include_panel = false
	await settle()
	check(not is_instance_valid(app) and not is_instance_valid(panel),"description omission frees escaped roots and logical owner")
	ordinary.free()
	print("CLIP_ESCAPE_WORK moves_transforms=",Hosts.presentation_work()," idle=",idle)

func scope_probe() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(480,330)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var home = load("res://app/generated/Home.gd").new()
	home.scopes = true
	view.add_child(home)
	await settle()
	var entry = home.get_node("UI")
	var body = entry.get_layout_children()[0].get_layout_child(&"Body")
	var scopes = body.get_layout_child(&"Scopes")
	var pair_frame = scopes.get_layout_child(&"PairFrame")
	var pair = pair_frame.get_layout_child(&"Paired")
	var own = pair.get_layout_child(&"OwnClip")
	var nested_app = pair.get_layout_child(&"NestedApp")
	var nested_entry = scopes.get_layout_child(&"NestedEntry")
	var child = nested_entry.get_layout_child(&"Clip").get_layout_child(&"Child")
	check(entry.layout_size==Vector2(480,330) and pair.global_position==Vector2(40,75) and pair.layout_size.x==200,"paired app edges use the independent SubViewport allocation")
	check(Hosts.is_presented(pair) and Hosts.logical_slot(own)==own and Hosts.logical_slot(nested_app)!=nested_app,"own clipping preserves local children and lets positional app descendants escape")
	var nested_point: Vector2 = nested_app.global_position+Vector2(14,16)
	check(nested_app.global_position.x==-10 and entry._get_pointer_router().pick(nested_point)==nested_app,"negative app offset remains anchored and pickable inside visible viewport")
	var pick: Vector2 = own.global_position+Vector2(45,22)
	check(entry._get_pointer_router().pick(pick)!=own,"own clip rejects local negative overflow hit")
	check(child.get_layout_root()==nested_entry and child.get_viewport()==view and child.get_parent().get_parent().get_parent()==nested_entry,"nested Entry and SubViewport bound physical attachment")
	var grid = scopes.get_layout_child(&"VisibilityGrid")
	var details = grid.get_layout_child(&"Details")
	var optional_app = details.get_layout_child(&"OptionalApp")
	check(optional_app.is_visible_in_tree() and Hosts.is_presented(optional_app),"optional Grid area starts with a presented descendant")
	grid.width = 160
	await settle()
	check(not optional_app.is_visible_in_tree(),"responsive Grid omission hides the presented subtree")
	grid.width = 80
	await settle()
	check(details.get_layout_child(&"OptionalApp")==optional_app and optional_app.is_visible_in_tree(),"restoring the Grid area keeps presented identity")
	var previous: Transform2D = pair.global_transform
	var valid: Transform2D = pair_frame.transform
	print("CLIP_ESCAPE_EXPECTED_BEGIN")
	pair_frame.transform = Transform2D(Vector2.ZERO,Vector2(0,1),valid.origin)
	await settle()
	print("CLIP_ESCAPE_EXPECTED_END")
	check(pair.global_transform.is_equal_approx(previous),"singular logical transform keeps last usable presentation")
	pair_frame.transform = valid
	await settle()
	check(pair.global_transform.is_equal_approx(previous) and pair.layout_size.x==200,"paired presentation recovers after valid affine basis")
	view.free()
	await settle()

func pack_probe() -> void:
	var entry = Entry.new()
	entry.width = 300
	entry.height = 240
	var clip = Box.new()
	clip.width = 160
	clip.height = 140
	clip.clip_content = true
	entry.add_child(clip)
	clip.owner = entry
	var native = Box.new()
	native.name = "Native"
	native.width = 40
	native.height = 20
	clip.add_child(native)
	native.owner = entry
	root.add_child(entry)
	native.left = "@260px"
	await settle()
	check(native.owner==entry and native.get_parent()==clip._composition_child_parent(),"persisted native subtree retains parent and owner")
	var packed := PackedScene.new()
	check(packed.pack(entry)==OK,"pack authored scene with retained native clip")
	var clone := packed.instantiate()
	root.add_child(clone)
	await settle()
	var reloaded = clone.find_child("Native")
	check(reloaded!=null and reloaded.owner==clone and reloaded.left=="@260px" and not Hosts.is_presented(reloaded),"pack/reload keeps native authored geometry and owner")
	clone.free()
	entry.free()
