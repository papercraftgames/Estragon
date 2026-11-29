extends RefCounted
func frames(tree: SceneTree):
	for index in range(8): await tree.process_frame
func click(node: Node):
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=node.get_global_transform_with_canvas()*Vector2(12,12)
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		Input.parse_input_event(event)
		for index in range(8): await node.get_tree().process_frame

func run(host: Node) -> Dictionary:
	var tree:=host.get_tree()
	await frames(tree)
	var column=host.get_node("UI/Column")
	var action=column.get_node("Action")
	var id: int=action.get_instance_id()
	var ok:=true
	var observed:=true
	var static_text: String=column.get_node("Ordinary/Static").text
	for size in [Vector2i(640,480),Vector2i(1000,800)]:
		tree.root.size=size
		host.model.label="Game "+str(size.x)
		await frames(tree)
		await click(action)
		await frames(tree)
		ok=ok and host.get_node("UI").layout_size==Vector2(640,480) and action.get_instance_id()==id
		observed=observed and column.get_node("Badges").get_child(0).get_node("Label").text==host.model.label.to_upper()
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png("res://core01-game-"+str(size.x)+".png")
	var named_ok: bool=await named_components(host)
	var result: Dictionary={"ok":ok and named_ok,"named_components":named_ok,"edits":host.edits,"value":host.model.value,"identity":id==action.get_instance_id(),"observed":observed,"static":column.get_node("Ordinary/Static").text==static_text}
	print("CORE01_GAME ",JSON.stringify(result))
	var file:=FileAccess.open("res://.godot/core01-game.tmp",FileAccess.WRITE)
	file.store_string(JSON.stringify(result))
	file.close()
	DirAccess.rename_absolute("res://.godot/core01-game.tmp","res://.godot/core01-game.json")
	return result

func named_components(host: Node) -> bool:
	var tree=host.get_tree()
	host.get_node("UI").hide()
	var demo=load("res://app/generated/Named.gd").new()
	tree.root.add_child(demo)
	await frames(tree)
	var input=demo.search_input
	var last=demo.item_button
	print("CORE03_GAME_INITIAL ",JSON.stringify({"commits":demo.commits,"input":input!=null,"focus":input.get_focus_control().has_focus(),"last":last.text}))
	var ok: bool=named_check(demo.commits==1 and input!=null and input.get_focus_control().tooltip_text=="Ready after composition" and last.text=="Item 3","initial completion/native initialization/last item")
	await click(demo.reverse_button)
	await frames(tree)
	ok=named_check(demo.item_button.text=="Item 1" and last!=demo.item_button and is_instance_valid(last) and demo.search_input==input,"keyed reorder retains native members") and ok
	await click(demo.last_button)
	await frames(tree)
	ok=named_check(demo.item_button.get_focus_control().has_focus(),"imperative last item focus") and ok
	await click(demo.focus_button)
	await frames(tree)
	ok=named_check(input.get_focus_control().has_focus(),"imperative input focus") and ok
	input.get_focus_control().text="Imperative native edit"
	input.get_focus_control().text_changed.emit("Imperative native edit")
	await frames(tree)
	ok=named_check(demo.query=="Imperative native edit" and demo.search_input==input,"native edit projects through two-way value") and ok
	await click(demo.clear_button)
	await frames(tree)
	ok=named_check(demo.item_button==null,"empty list clears ID") and ok
	await click(demo.clear_button)
	await frames(tree)
	ok=named_check(demo.item_button!=null and demo.item_button.text=="Item 3","list restoration republishes last item") and ok
	await click(demo.details_button)
	await frames(tree)
	ok=named_check(demo.detail_label==null,"conditional removal clears ID") and ok
	await click(demo.details_button)
	await frames(tree)
	var commits: int=demo.commits
	await frames(tree)
	ok=named_check(demo.detail_label!=null and demo.commits==commits,"conditional restoration and idle") and ok
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png("res://core03-named-components.png")
	print("CORE03_GAME native ID focus/keyed reorder/clear/conditional/two-way/idle: ",ok)
	demo.free()
	host.get_node("UI").show()
	return ok

func named_check(value: bool,label: String) -> bool:
	print("CORE03_GAME_CHECK ",label,": ",value)
	return value
