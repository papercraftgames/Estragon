extends SceneTree
const Build = preload("res://addons/estragon/editor/build_service.gd")
const Imports = preload("res://addons/estragon/editor/imports.gd")
const Catalog = preload("res://addons/estragon/editor/components.gd")
static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()
static func header(path: String, names: Array, spatial := false) -> String:
	var text := "extends Node3D\n" if spatial else "extends Node2D\n"
	for name in names: text += Imports.declaration(name,Catalog.path(Catalog.named("Button" if name=="UiButton" else name)),path)
	return text
static func install() -> void:
	var path := "res://app/Home.gogo"
	write(path,header(path,["Element","Entry2D","VBox","Text"])+'''@bindable var tick: int = 0
@bindable var show_children: bool = true
@bindable var alternate: bool = false
@bindable var single: bool = false
@bindable var repeat_children: bool = false
@bindable var replace_root: bool = false
func _ready() -> void:
	if OS.get_environment("E08_EDITOR_PROOF")=="1": proof.call_deferred()
func proof() -> void:
	for frame in range(10): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var settings = get_node_or_null("Settings")
	var button = settings.get_node("View/Action") if settings != null else null
	var hello = get_node("UI/Column/Hello")
	var middle = get_node("UI/Column/Middle")
	if button != null:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_transform_with_canvas()*(button.layout_size/2)
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://editor-game.png")
	var file := FileAccess.open("res://.godot/e08-game.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"settings":settings != null,"caption":button.text if button != null else "","button_y":button.global_position.y if button != null else 0,"button_height":button.layout_size.y if button != null else 0,"hello_end":hello.global_position.y+hello.layout_size.y,"middle_y":middle.global_position.y,"clicks":settings.clicks if settings != null else 0,"persisted":settings.persisted if settings != null else 0,"native_parent":settings.get_parent()==self if settings != null else false,"owner":settings.owner==self if settings != null else false,"children":get_child_count(),"sprite":get_node("Sprite2D").position==Vector2(400,220)}))
	file.close()
func references():
	if self.single: return get_node("Settings")
	return get_children() if self.show_children else []
func build_view() -> Element:
	if self.replace_root: return <Entry2D name="Other"><VBox name="OtherBox">{self.references()}</VBox></Entry2D>
	return <Entry2D name="UI" position={Vector2(30,20)} width={480.0}>
		<VBox name="Column" gap={8.0}>
			<Text name="Hello" text={"Hello World! "+str(self.tick)} />
			{self.references() if not self.alternate else null}
			<Text name="Middle" text="After settings" />
			{self.references() if self.alternate or self.repeat_children else null}
		</VBox>
	</Entry2D>
''')
	path = "res://app/Settings.gogo"
	write(path,header(path,["Element","VBox","UiButton"])+'''@export var persisted: int = 17
@bindable var caption: String = "Settings"
var clicks: int = 0
func pressed() -> void:
	clicks += 1
func build_view() -> Element:
	return <VBox name="View"><UiButton name="Action" text={self.caption} pressed={self.pressed} /></VBox>
''')
	path = "res://app/Nested.gogo"
	write(path,header(path,["Element","VBox"])+'''func build_view() -> Element:
		return <VBox name="View">{get_children()}</VBox>
	''')
	path = "res://app/Spatial.gogo"
	var header3d := header(path,["Element","Entry3D"],true)
	header3d += Imports.declaration("Part3D",(preload("res://addons/estragon/runtime/node/component_3d.gd") as Script).resource_path,path)
	write(path,header3d+'''@bindable var tick: int = 0
func build_view() -> Element:
	return <Entry3D name="UI" position={Vector3(3,4,5)}><Part3D name="Row" gap={2.0}><Part3D width={2.0} height={3.0} depth={4.0} />{get_children()}</Part3D></Entry3D>
''')
static func scene() -> Node2D:
	var home: Node2D = load("res://app/generated/Home.gd").new()
	home.name = "Home"
	var settings: Node2D = load("res://app/generated/Settings.gd").new()
	settings.name = "Settings"
	settings.position = Vector2(90,100)
	home.add_child(settings)
	settings.owner = home
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.position = Vector2(400,220)
	var image := GradientTexture2D.new()
	image.width = 24
	image.height = 24
	sprite.texture = image
	home.add_child(sprite)
	sprite.owner = home
	return home
static func save_authoring_scene() -> bool:
	var entry = preload("res://addons/estragon/runtime/node/estragon_2d.gd").new()
	var rect = preload("res://addons/estragon/runtime/node/rect.gd")
	entry.name = "NativeAuthoring"
	entry.position = Vector2(90,85)
	entry.direction = "row"
	entry.width = 290
	entry.height = 110
	entry.padding = 10
	entry.gap = 8
	entry.background_color = Color("#212a36")
	for definition in [["Card",120,Color("#434d81")],["Sibling",75,Color("#936e4d")]]:
		var card = rect.new()
		card.name = definition[0]
		card.width = definition[1]
		card.height = 62
		card.background_color = definition[2]
		entry.add_child(card)
		card.owner = entry
	var free_node := Node2D.new()
	free_node.name = "Free"
	free_node.position = Vector2(24,90)
	entry.add_child(free_node)
	free_node.owner = entry
	var scene := PackedScene.new()
	var ok := scene.pack(entry)==OK and ResourceSaver.save(scene,"res://app/NativeAuthoring.tscn")==OK
	entry.free()
	return ok

func prove_saved_authoring() -> void:
	var packed := load("res://app/SavedAuthoring.tscn") as PackedScene
	if packed==null:
		quit(1)
		return
	var entry := packed.instantiate()
	root.add_child(entry)
	await process_frame
	await RenderingServer.frame_post_draw
	var card = entry.get_node("Card")
	var sibling = entry.get_node("Sibling")
	var image := root.get_texture().get_image()
	var center := Vector2i(card.get_global_transform_with_canvas()*(card.layout_size/2.0))
	var rendered := Rect2i(Vector2i.ZERO,image.get_size()).has_point(center) and image.get_pixelv(center).is_equal_approx(Color("#434d81"))
	var ok: bool = rendered and card.width==165 and card.layout_size==Vector2(165,62) and card.position==Vector2(10,10) and sibling.position==Vector2(183,10) and card.owner==entry and entry.get_child_count()==3
	print("E08_SAVED_SCENE_CHECK saved Card renders with runtime layout and persistent ownership: ",ok)
	image.save_png("res://saved-authoring-game.png")
	if ok: print("E08_SAVED_SCENE_OK")
	quit(0 if ok else 1)

func _initialize() -> void:
	if "--saved-authoring" in OS.get_cmdline_user_args():
		prove_saved_authoring.call_deferred()
		return
	install()
	var report := Build.run_build()
	print("E08_BUILD ",JSON.stringify(report))
	if report.ok and save_authoring_scene():
		var home := Node2D.new()
		home.name = "Home"
		home.set_script(load("res://app/generated/Home.gd"))
		var packed := PackedScene.new()
		packed.pack(home)
		ResourceSaver.save(packed,"res://app/Home.tscn")
		home.free()
		ProjectSettings.set_setting("application/run/main_scene","res://app/Home.tscn")
		ProjectSettings.save()
		print("E08_BUILD_OK")
		quit(0)
	else: quit(1)
