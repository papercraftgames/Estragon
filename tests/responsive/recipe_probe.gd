extends RefCounted
const State = preload("res://addons/estragon/runtime/composition/state.tres")
const Grid = preload("res://addons/estragon/runtime/node/grid.gd")
const Definition = preload("res://addons/estragon/runtime/node/internal/grid_definition.gd")
var checks := 0
var passed := true

func check(result: bool, label: String) -> void:
	checks += 1
	passed = passed and result
	print("LAYOUT03_CHECK ",label,": ",result)

func settle(tree: SceneTree) -> void:
	for frame in range(8): await tree.process_frame

func click(tree: SceneTree, button: Control) -> void:
	var event := InputEventMouseButton.new()
	event.position = button.get_global_transform_with_canvas()*(button.size*0.5)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	tree.root.push_input(event,true)
	event = event.duplicate()
	event.pressed = false
	tree.root.push_input(event,true)

func run(tree: SceneTree, negative: bool = false, host: Node = null) -> bool:
	var old_size := tree.root.size
	tree.root.size = Vector2i(350,260)
	var owns_host := host==null
	if owns_host:
		host = load("res://app/generated/Recipes.gd").new()
		tree.root.add_child(host)
	await settle(tree)
	var grid = host.get_node("Entry/Dashboard")
	var body = grid.get_node("Body")
	var first = body.get_node("First")
	var action: Button = grid.get_node("Action")
	var details: Button = grid.get_node("Details")
	var original: Dictionary = host.recipe.duplicate(true)
	var ids := [action.get_instance_id(),details.get_instance_id(),body.get_instance_id()]
	var runs: int = State.records[host.get_instance_id()].runs
	check(grid.layout_size.x==270 and grid.get_content_rect().size.x==250,"grow allocation and content insets")
	check(action.position==Vector2(10,10) and details.position==Vector2(10,150) and first.position==Vector2.ZERO,"base recipe and independent nested base")
	click(tree,details)
	check(details.button_pressed,"native optional toggle data before omission")

	tree.root.size = Vector2i(499,260)
	await settle(tree)
	check(action.position==Vector2(10,10),"399 content stays below threshold")
	tree.root.size = Vector2i(500,260)
	await settle(tree)
	check(grid.get_content_rect().size.x==400 and action.position==Vector2(170,10) and details.size.x==400,"inclusive 400 threshold moves Action and spans Details")
	check(body.layout_size.x==160 and first.position==Vector2.ZERO,"nested Grid uses its own 160-wide allocation")
	click(tree,action)
	if negative:
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png("res://recipe-medium.png")
	details.grab_focus()
	check(details.has_focus(),"native Control receives focus in active region")

	var flushes: int = host.get_node("Entry").get_layout_stats().flush
	for width in [721,500,350,499,720,700]:
		tree.root.size = Vector2i(width,260)
	await settle(tree)
	check(grid.get_content_rect().size.x==600 and action.position==Vector2(10,10) and action.size.x==600,"inclusive 600 threshold spans Action")
	check(not details.is_visible_in_tree() and not details.has_focus(),"omission hides retained Control and releases native focus")
	click(tree,action)
	check(host.clicks==2,"native hit target follows both layouts")
	check(body.layout_size.x==480 and first.position==Vector2(240,0),"nested Grid switches on its independent 480-wide allocation")
	check(State.records[host.get_instance_id()].runs==runs,"resize burst does not reexecute the Gogo view")
	var stats: Dictionary = host.get_node("Entry").get_layout_stats()
	check(stats.flush-flushes<=3,"resize burst remains coalesced ("+str(stats.flush-flushes)+" flushes)")
	var grid_stats: Dictionary = grid.get_layout_stats()
	await settle(tree)
	check(stats==host.get_node("Entry").get_layout_stats() and grid_stats==grid.get_layout_stats(),"settled layout has zero idle work")
	if negative:
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png("res://recipe-wide.png")
		var invalid := original.duplicate(true)
		invalid.variants[1].min = 400
		print("LAYOUT03_REJECTION_BEGIN")
		host.recipe = invalid
		host.title = "Repair committed"
		await settle(tree)
		print("LAYOUT03_REJECTION_END")
		check(grid.responsive==original and action.text=="Native action" and not details.visible,"preflight preserves the whole previously mounted view")
		host.recipe = original
		await settle(tree)
		check(action.text=="Repair committed" and grid.responsive==original,"repair atomically commits pending props")
		host.recipe = {}
		await settle(tree)
		check(action.size.x==600 and details.visible and details.position==Vector2(10,150),"removing recipe restores base template at wide allocation")
		host.recipe = original
		await settle(tree)
		check(not details.visible,"restored recipe omits area again")
		host.details_props = {"visible":false}
		await settle(tree)
		tree.root.size = Vector2i(500,260)
		await settle(tree)
		check(not details.visible,"authored visibility changes made while omitted survive reappearance")
		host.details_props = {}
		await settle(tree)
		check(details.visible and details.size.x==400,"clearing a late visibility spread restores the authored default")
	tree.root.size = Vector2i(350,260)
	await settle(tree)
	check(details.visible and details.button_pressed and details.position==Vector2(10,150),"optional Control reappears with retained native state")
	check(ids==[grid.get_node("Action").get_instance_id(),grid.get_node("Details").get_instance_id(),grid.get_node("Body").get_instance_id()],"keyed and nested native identities survive")
	if negative:
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png("res://recipe-base.png")
		definition_and_pack(original)
	if owns_host: host.free()
	tree.root.size = old_size
	await settle(tree)
	print("LAYOUT03_ASSERTIONS ",checks," passed=",passed)
	return passed

func definition_and_pack(recipe: Dictionary) -> void:
	var base := {"columns":1,"rows":[40,100,40],"areas":["Action","Body","Details"],"responsive":recipe.duplicate(true)}
	base.responsive.axis = "height"
	var parsed := Definition.configuration(base,[{"area":"Action"},{"area":"Body"},{"area":"Details"}])
	check(not parsed.has("error"),"height recipe normalizes through existing GridDefinition")
	check(Definition.select(parsed,Vector3(900,-1,0))==parsed,"intrinsic selected axis uses the base")
	check(Definition.select(parsed,Vector3(0,600,0)).placements[2]==null,"height threshold applies optional area omission")
	check(Definition.configuration(base,[{"row":2,"column":0}]).get("item",-1)==0,"placement mismatch in inactive variants identifies the source child")
	var native := Grid.new()
	native.columns = base.columns
	native.rows = base.rows
	native.areas = base.areas
	native.responsive = base.responsive
	var packed := PackedScene.new()
	var filename := "res://packed-recipe.tscn"
	var saved := packed.pack(native)==OK and ResourceSaver.save(packed,filename)==OK
	if saved:
		var restored = load(filename).instantiate()
		check(restored.responsive==base.responsive and restored.areas==base.areas,"native PackedScene restores base before recipes")
		restored.free()
	else: check(false,"native recipe packs")
	native.free()
