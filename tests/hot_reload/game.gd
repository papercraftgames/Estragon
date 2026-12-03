extends Node

const State = preload("res://addons/estragon/runtime/composition/state.tres")
const ResourcePaths := ["res://app/generated/Base.gd","res://app/generated/Leaf.gd","res://app/generated/Host.gd"]
var host: Node2D
var code: Array[Script] = []
var before_binding: int
var continuation: Callable
var lazy: Node

func _ready() -> void:
	var packaged := OS.get_environment("HOT01_PACK_PROOF")=="1"
	if not packaged and not EngineDebugger.is_active():
		get_tree().quit(2)
		return
	get_tree().create_timer(240.0 if OS.get_environment("HOT01_REVISED")=="1" else 130.0).timeout.connect(get_tree().quit.bind(3))
	for path in ResourcePaths:
		code.append(load(path))
	host = code.back().new()
	host.name = "Host"
	add_child(host)
	if packaged: prove_pack.call_deferred()
	else: start.call_deferred()

func prove_pack() -> void:
	await frames(8)
	var label = host.find_child("LeafText",true,false)
	var live = State.get("live_view")
	var ok: bool = label!=null and label.text=="Leaf fix" and not live.active and not EngineDebugger.has_capture("estragon_live_view")
	if ok: print("HOT01_PACK_OK")
	get_tree().quit(0 if ok else 1)

func input_node() -> Node:
	return host.get_node("UI/Edit")

func editor() -> LineEdit:
	return input_node().find_children("*","LineEdit",true,false)[0]

func mounted_edit():
	var record = State.records[host.get_instance_id()]
	for child in record.mounted.children:
		if child.node.get_ref()==input_node(): return child.bindings["value"]
	return null

func type(letter: String) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = letter.to_upper().unicode_at(0)
		event.unicode = letter.unicode_at(0)
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame

func frames(count: int) -> void:
	for index in range(count): await get_tree().process_frame

func start() -> void:
	await frames(6)
	host.page = 3
	host.value = "Typed"
	await frames(4)
	editor().grab_focus()
	editor().caret_column = 3
	await type("x")
	await frames(4)
	before_binding = mounted_edit().get_instance_id()
	continuation = host.make_local_continuation() if OS.get_environment("HOT01_MODE") in ["literal","product"] else host.make_continuation()
	EngineDebugger.register_message_capture("hot01",capture)
	await reply("ready",false)

func _exit_tree() -> void:
	if EngineDebugger.has_capture("hot01"): EngineDebugger.unregister_message_capture("hot01")

func capture(message: String, data: Array) -> bool:
	if message!="probe" or data.size()!=1: return false
	var allowed := ["observe","exercise","continuation","rewired","lazy_open","paint_imperatively"] if OS.get_environment("HOT01_MODE")=="product" else ["stock","reload","refresh","exercise","replace","continuation"]
	if not data[0] in allowed: return false
	run_probe.call_deferred(data[0])
	return true

func run_probe(label: String) -> void:
	var errors: Array[int] = []
	if label=="reload":
		# Fixed fixture paths only. Consume the saved, published snapshots.
		var changed: Array[Script] = []
		for script in code:
			var published := FileAccess.get_file_as_string(script.resource_path)
			if script.source_code==published: continue
			script.source_code = published
			changed.append(script)
		for script in changed: errors.append(script.reload(true))
	elif label=="refresh" or label=="replace":
		for record in State.records.values():
			if label=="replace" and record==State.records[host.get_instance_id()]:
				# Compare against rebuilding this known framework-owned route.
				mounted_edit().disconnect_edit()
				for child in record.mounted.children:
					if child.node.get_ref()==input_node(): child.bindings.erase("value")
			record.render_cache = preload("res://addons/estragon/runtime/composition/render_cache.gd").new()
			record.schedule()
	elif label=="lazy_open":
		var next = load("res://app/generated/Lazy.gd").new()
		if lazy!=null: lazy.free()
		lazy = next
		add_child(lazy)
	elif label=="paint_imperatively":
		host.find_child("LeafText",true,false).background_color = "#114455"
	elif label=="rewired":
		await type("q")
	elif label=="exercise":
		await checkpoint("before-input")
		await type("z")
		host.get_node("UI/Action").pressed.emit()
	elif label=="continuation":
		await checkpoint("before-continuation")
		var observed = continuation.call()
		EngineDebugger.send_message("hot01:result",[{"label":label,"value":observed}])
		return
	await frames(5)
	await reply(label, label in ["stock","refresh","replace","exercise","observe"],errors)

func state() -> Dictionary:
	var input := editor()
	var binding = mounted_edit()
	var ui := host.get_node("UI")
	var leaf_text = ui.find_child("LeafText",true,false)
	var body = ui.find_child("BodyText",true,false)
	var recipe = ui.find_child("Recipe",true,false)
	var live: Dictionary = {}
	var rows := []
	if ui.has_node("Rows"):
		for row in ui.get_node("Rows").get_children():
			if not row.is_queued_for_deletion(): rows.append([str(row.name),str(row.get_instance_id())])
	if OS.get_environment("HOT01_MODE")=="product" and State.get("live_view")!=null:
		var view = State.get("live_view")
		live = {"active":view.active,"sites":State.records[ui.get_node("Leaf").get_instance_id()].live_sites.keys(),"patches":view.implementations.keys() if "implementations" in view else view.overrides.keys()}
	return {"lazy_cached":ResourceLoader.has_cached("res://app/generated/Lazy.gd"),
		"lazy_text":lazy.find_child("LeafText",true,false).text if is_instance_valid(lazy) else "",
		"leaf_text_id":str(leaf_text.get_instance_id()),"pid":OS.get_process_id(),"host":str(host.get_instance_id()),"input":str(input_node().get_instance_id()),
		"native_input":str(input.get_instance_id()),"button":str(ui.get_node("Action").get_instance_id()),
		"leaf":str(ui.get_node("Leaf").get_instance_id()),"binding":str(binding.get_instance_id()),
		"same_binding":binding.get_instance_id()==before_binding,"listeners":input_node().get_signal_connection_list("value_changed").size(),
		"value":host.value,"alternative":host.get("alternative"),"body":body.text if body!=null else "",
		"body_background":body.background_color if body!=null else "", "preset_gap":recipe.gap if recipe!=null else null,
		"preset_width":recipe.width if recipe!=null else null,"page":host.page,"focus":input.has_focus(),"caret":input.caret_column,"count":host.pressed_count,
		"base_call":host.message(),"host_call":host.host_revision(),"helper":ui.get_node("Greeting").text,
		"caption":ui.get_node("HotCaption").text if ui.has_node("HotCaption") else "",
		"leaf_text":leaf_text.text,"leaf_width":leaf_text.width,"leaf_background":leaf_text.background_color,
		"leaf_rows":leaf_text.get_parent().get_child_count(),"rows":rows,"live":live}

func checkpoint(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.godot/hot01-"+label+".png")
	var file := FileAccess.open("res://.godot/hot01-"+label+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(state()))
	file.close()

func reply(label: String, capture_frame: bool, errors: Array[int] = []) -> void:
	if capture_frame or label=="ready" and not FileAccess.file_exists("res://.godot/hot01-ready.png"):
		await checkpoint(label)
	var data := state()
	data.label = label
	data.reload_errors = errors
	EngineDebugger.send_message("hot01:ready" if label=="ready" else "hot01:result",[data])
