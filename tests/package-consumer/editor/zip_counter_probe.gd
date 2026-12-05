extends Node
## Observes the canonical Counter in the real child game during ZIP acceptance.
const ORIGINAL := "Estragon native Gogo Counter"
const UPDATED := "Estragon ZIP Live View"

func _ready() -> void:
	observe.call_deferred()

func observe() -> void:
	var counter = get_parent()
	for frame in range(6):
		await get_tree().process_frame
	var button = counter.get_node("UI/Panel/Actions/Increment")
	var label = counter.get_node("UI/Panel/Count")
	var title = counter.get_node("UI/Panel/Title")
	var label_id: int = label.get_instance_id()
	var title_id: int = title.get_instance_id()
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.layout_size * 0.5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
	for frame in range(6):
		await get_tree().process_frame
	if counter.count != 1 or label.text != "Count: 1" or title.text != ORIGINAL:
		push_error("ZIP child Counter pointer interaction failed")
		return
	report("clicked")
	while title.text == ORIGINAL:
		await get_tree().process_frame
	if title.text != UPDATED or counter.count != 1 or label.text != "Count: 1" or \
			counter.get_node("UI/Panel/Count").get_instance_id() != label_id or \
			counter.get_node("UI/Panel/Title").get_instance_id() != title_id:
		push_error("ZIP child Live View lost the Counter or retained Nodes")
		return
	await RenderingServer.frame_post_draw
	report("live")

func report(step: String) -> void:
	var file := FileAccess.open("res://.godot/zip-" + step, FileAccess.WRITE)
	file.store_string("ok")
