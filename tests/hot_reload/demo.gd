extends Node

var home: Node
var editor: LineEdit
var clicks := 0

func _ready() -> void:
	var script: GDScript = load("res://app/Screens/generated/Home.gd")
	home = script.new()
	add_child(home)
	EngineDebugger.register_message_capture("hot01",observe)
	start.call_deferred()

func find_label(node: Node, prefix: String) -> Node:
	if "text" in node and node.text.begins_with(prefix): return node
	var children: Array = node.get_layout_children() if node.has_method("get_layout_children") else node.get_children()
	for child in children:
		var result := find_label(child,prefix)
		if result!=null: return result
	return null

func start() -> void:
	for frame in range(8): await get_tree().process_frame
	for candidate in home.find_children("*","LineEdit",true,false):
		if candidate.is_visible_in_tree():
			editor = candidate
			break
	if editor==null or find_label(home,"Button 2")==null: return
	editor.grab_focus()
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_X
		key.unicode = 120
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await get_tree().process_frame
	var button := find_label(home,"Button 2")
	button.pressed.connect(func(): clicks+=1)
	await send("ready")

func observe(message: String, data: Array) -> bool:
	if message!="probe" or data.size()!=1: return false
	send.call_deferred(str(data[0]))
	return true

func send(label: String) -> void:
	var button := find_label(home,"Button 2")
	if label=="click":
		var point: Vector2 = button.get_global_transform_with_canvas()*(button.layout_size*0.5)
		for down in [true,false]:
			var mouse := InputEventMouseButton.new()
			mouse.position = point
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			Input.parse_input_event(mouse)
			Input.flush_buffered_events()
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var heading := find_label(home,"Estragon App")
	var named := find_label(home,"NAMED COMPONENTS")
	var viewport := get_viewport()
	viewport.get_texture().get_image().save_png("res://.godot/hot01-demo-"+label+".png")
	EngineDebugger.send_message("hot01:ready" if label=="ready" else "hot01:result",[{
		"label":label,"pid":OS.get_process_id(),"home":str(home.get_instance_id()),
		"input":str(editor.get_instance_id()),"text":home.textData,"caret":editor.caret_column,
		"focus":editor.has_focus(),"heading":heading.text,"heading_id":str(heading.get_instance_id()),
		"imported":named.text,"imported_id":str(named.get_instance_id()),
		"button":str(button.get_instance_id()),"clicks":clicks,
	}])

func _exit_tree() -> void:
	if EngineDebugger.has_capture("hot01"): EngineDebugger.unregister_message_capture("hot01")
