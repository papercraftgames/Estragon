extends "runtime.gd"
## Real GUI/unhandled dispatch and real elapsed time under the graphical native runner.
const Checkbox = preload("res://addons/estragon/runtime/node/checkbox.gd")
const Radio = preload("res://addons/estragon/runtime/node/radio.gd")
const RadioGroup = preload("res://addons/estragon/runtime/node/radio_group.gd")
const DELAY := 0.18
const INTERVAL := 0.09
var events: Array[String] = []
var presses: Array[int] = []
var started := 0

func track(target) -> void:
	target.repeat_delay = DELAY
	target.repeat_interval = INTERVAL
	target.button_down.connect(func():
		events.append("down")
		started = Time.get_ticks_msec())
	target.pressed.connect(func():
		events.append("pressed")
		presses.append(Time.get_ticks_msec()))
	target.button_up.connect(func(): events.append("up"))

func reset_trace() -> void:
	events.clear()
	presses.clear()

func wait_for_press(count: int) -> void:
	var deadline := Time.get_ticks_msec()+2000
	while presses.size() < count and Time.get_ticks_msec() < deadline:
		await process_frame

func timing(label: String) -> void:
	var expected := ["down","pressed","pressed","pressed","up"]
	check(events==expected,label+" orders down, three repeats, up and no release activation")
	if presses.size() != 3: return
	var elapsed := [presses[0]-started,presses[1]-presses[0],presses[2]-presses[1]]
	print("SDK_BATCH_TIMING ", label, " milliseconds=", elapsed)
	check(elapsed[0]>=int(DELAY*1000)-25 and elapsed[0]<=int(DELAY*1000)+150,label+" first repeat delay")
	for interval in elapsed.slice(1):
		check(interval>=int(INTERVAL*1000)-25 and interval<=int(INTERVAL*1000)+150,label+" repeat interval")

func move_pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(motion)
	await process_frame
	await process_frame

func run():
	Engine.max_fps = 60
	root.size = Vector2i(640,480)
	var entry = Entry.new()
	entry.direction = "column"
	entry.width = 210
	entry.gap = 8
	var target = button("Hold")
	var other = button("Other")
	entry.add_child(target)
	entry.add_child(other)
	root.add_child(entry)
	track(target)
	await frames()

	check(not target.auto_repeat and target._repeat_timer==null,"repeat defaults to off with no timer")
	target.repeat_delay = INF
	target.repeat_interval = NAN
	target.repeat_delay = -1.0
	target.repeat_interval = 0.0
	check(target.repeat_delay==DELAY and target.repeat_interval==INTERVAL,"invalid timings retain their last finite positive values")
	await mouse(target,true)
	await create_timer(DELAY*2).timeout
	check(events==["down"] and target._repeat_timer==null,"default pointer hold waits for release without a timer")
	await mouse(target,false)
	check(events==["down","up","pressed"],"ordinary pointer down/up precede one activation")
	target.focus_mode = Control.FOCUS_NONE
	reset_trace()
	await mouse(target,true)
	target.width = 190
	await frames()
	await mouse(target,false)
	check(events==["down","up","pressed"] and not target.has_focus(),"focus-none pointer hold survives an eligible layout change")
	target.focus_mode = Control.FOCUS_ALL
	target.auto_repeat = true
	reset_trace()
	await click(target)
	check(events==["down","up","pressed"],"repeat-enabled short pointer click still activates on release")
	reset_trace()
	await mouse(target,true)
	await key(KEY_SPACE)
	await key(KEY_SPACE,false)
	await wait_for_press(3)
	await mouse(target,false)
	await create_timer(INTERVAL*2).timeout
	timing("pointer and concurrent accept")

	reset_trace()
	await tap(KEY_ENTER)
	check(events==["down","up","pressed"],"short keyboard hold activates on matching release")
	reset_trace()
	await key(KEY_ENTER)
	await key(KEY_ENTER,true,true)
	await key(KEY_SPACE)
	await key(KEY_SPACE,false)
	check(events==["down"],"OS echo and competing key leave one keyboard hold")
	await wait_for_press(3)
	await key(KEY_ENTER,false)
	await create_timer(INTERVAL*2).timeout
	timing("keyboard")
	reset_trace()
	await key(KEY_SPACE)
	await click(target)
	check(events==["down"],"pointer cannot claim an active keyboard hold on the same button")
	await key(KEY_SPACE,false)
	check(events==["down","up","pressed"],"keyboard remains the activation owner")

	reset_trace()
	var point: Vector2 = target.get_global_transform_with_canvas()*Vector2(12,12)
	await mouse(target,true)
	await move_pointer(Vector2(580,320))
	await create_timer(DELAY*1.5).timeout
	check(events==["down"] and target._repeat_timer.is_stopped(),"pointer departure suspends repeat")
	await move_pointer(point)
	await create_timer(DELAY*0.4).timeout
	check(events==["down"],"pointer reentry restarts the full delay")
	await wait_for_press(1)
	await move_pointer(Vector2(580,320))
	await mouse(other,false)
	check(events==["down","pressed","up"],"outside release balances the hold without activation")

	reset_trace()
	await mouse(target,true)
	await tap(KEY_ESCAPE)
	await mouse(target,false)
	check(events==["down","up"],"Escape cancels pointer capture")
	reset_trace()
	await key(KEY_SPACE)
	other.grab_focus()
	await key(KEY_SPACE,false)
	check(events==["down","up"],"native focus loss cancels keyboard")
	target.grab_focus()
	reset_trace()
	await key(KEY_ENTER)
	root.focus_exited.emit()
	await key(KEY_ENTER,false)
	check(events==["down","up"],"Window focus loss cancels the repeat timer")
	reset_trace()
	await mouse(target,true)
	paused = true
	await create_timer(DELAY*1.5).timeout
	paused = false
	await mouse(target,false)
	check(events==["down","up"] and target._repeat_timer.is_stopped(),"pause cancels capture with no activation on resume")
	entry.process_mode = Node.PROCESS_MODE_ALWAYS
	reset_trace()
	await mouse(target,true)
	paused = true
	paused = false
	await mouse(target,false)
	check(events==["down","up"],"pause cancels repeat even when the button can still process")
	paused = true
	reset_trace()
	await mouse(target,true)
	await create_timer(DELAY*1.5).timeout
	await mouse(target,false)
	paused = false
	entry.process_mode = Node.PROCESS_MODE_INHERIT
	check(events==["down","up","pressed"],"a process-always pause menu can still receive an ordinary click")
	reset_trace()
	await mouse(target,true)
	target.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(DELAY*1.5).timeout
	target.process_mode = Node.PROCESS_MODE_INHERIT
	await mouse(target,false)
	check(events==["down","up"],"disabled processing ends the hold")

	reset_trace()
	var cover := Button.new()
	cover.position = point-Vector2(12,12)
	cover.size = Vector2(126,42)
	cover.text = "Native"
	var native_activations := [0]
	cover.pressed.connect(func(): native_activations[0] += 1)
	root.add_child(cover)
	await frames()
	await click(target)
	check(events.is_empty() and native_activations[0]==1,"native overlap keeps ordinary GUI ownership")
	cover.hide()
	await mouse(target,true)
	cover.show()
	await move_pointer(point)
	await create_timer(DELAY*1.5).timeout
	await mouse(target,false)
	check(events==["down","up"] and native_activations[0]==1,"native-intercepted motion ends custom repeat capture")
	cover.queue_free()

	reset_trace()
	var hide_on_up := func(): target.hide()
	target.button_up.connect(hide_on_up,CONNECT_ONE_SHOT)
	await click(target)
	check(events==["down","up"],"button_up handler can invalidate release activation before pressed")
	target.show()
	await frames()
	reset_trace()
	var disable_on_down := func(): target.disabled = true
	target.button_down.connect(disable_on_down,CONNECT_ONE_SHOT)
	await click(target)
	check(events==["down","up"] and target.disabled,"down callback disabling balances the hold immediately")
	target.disabled = false

	reset_trace()
	target.pressed.connect(func(): target.hide(),CONNECT_ONE_SHOT)
	await mouse(target,true)
	await wait_for_press(1)
	await create_timer(INTERVAL*2).timeout
	await mouse(target,false)
	check(events==["down","pressed","up"],"repeat callback can hide without another timeout")
	target.show()
	await frames()
	reset_trace()
	target.pressed.connect(func(): entry.remove_child(target),CONNECT_ONE_SHOT)
	await mouse(target,true)
	await wait_for_press(1)
	await create_timer(INTERVAL*2).timeout
	await mouse(other,false)
	check(events==["down","pressed","up"] and target.get_parent()==null and not entry._get_pointer_router().has_capture(),"unmount inside repeat balances hold and relinquishes capture")
	entry.add_child(target)
	await frames()
	reset_trace()
	target.pressed.connect(func(): target.queue_free(),CONNECT_ONE_SHOT)
	await mouse(target,true)
	await wait_for_press(1)
	await create_timer(INTERVAL*2).timeout
	await mouse(other,false)
	check(events==["down","pressed","up"] and not is_instance_valid(target),"queued free during repeat leaves no live hold")

	var packed_target = button("PackedHold")
	packed_target.auto_repeat = true
	track(packed_target)
	entry.add_child(packed_target)
	await frames()
	reset_trace()
	await mouse(packed_target,true)
	await wait_for_press(1)
	packed_target.auto_repeat = false
	await create_timer(INTERVAL*2).timeout
	await mouse(packed_target,false)
	check(events==["down","pressed","up"],"turning off repeat stops the active timer without restoring release activation")
	packed_target.auto_repeat = true
	var packed := PackedScene.new()
	check(packed.pack(packed_target)==OK,"repeat configuration packs after live timer use")
	var restored = packed.instantiate()
	entry.add_child(restored)
	await frames()
	check(restored.auto_repeat and restored.repeat_delay==DELAY and restored.repeat_interval==INTERVAL and restored._repeat_timer==null and restored.get_child_count(true)==1,"packed reload saves timings and only recreates the native focus endpoint")

	var another_entry = Entry.new()
	another_entry.position.x = 300
	another_entry.width = 200
	root.add_child(another_entry)
	reset_trace()
	await mouse(packed_target,true)
	packed_target.reparent(another_entry,false)
	await mouse(packed_target,false)
	check(events==["down","up"] and not entry._get_pointer_router().has_capture(),"entry transfer ends the old hold without a release activation")
	another_entry.queue_free()
	await frames()

	await controls(entry)
	await clips()
	entry.queue_free()
	await frames()
	print("SDK_BATCH_HOLDS assertions=",checks," failed=",failed)
	if not failed: print("SDK_BATCH_HOLDS_OK")
	quit(1 if failed else 0)

func controls(entry) -> void:
	var toggle = Toggle.new()
	var checkbox = Checkbox.new()
	var group = RadioGroup.new()
	var radio = Radio.new()
	radio.value = "one"
	group.add_child(radio)
	entry.add_child(toggle)
	entry.add_child(checkbox)
	entry.add_child(group)
	for target in [toggle,checkbox,radio]:
		target.text = "Selection"
		target.width = 160
		target.height = 44
		target.auto_repeat = true
		track(target)
	await frames()
	for target in [toggle,checkbox,radio]:
		reset_trace()
		await mouse(target,true)
		await create_timer(DELAY*1.5).timeout
		await mouse(target,false)
		check(events==["down","up","pressed"] and target._repeat_timer==null,"single activation on opted-in "+target.get_script().resource_path.get_file())
	check(toggle.value and checkbox.value and group.value=="one","binary and radio values are edited once")

func clips() -> void:
	reset_trace()
	var entry = Entry.new()
	entry.position = Vector2(290,0)
	entry.width = 210
	entry.height = 200
	var scroll = Box.new()
	scroll.width = 180
	scroll.height = 70
	scroll.vertical_scroll = true
	var target = button("ScrollHold")
	var filler = button("Filler")
	filler.height = 150
	track(target)
	target.auto_repeat = true
	scroll.add_child(target)
	scroll.add_child(filler)
	entry.add_child(scroll)
	root.add_child(entry)
	await frames()
	await mouse(target,true)
	scroll.scroll_offset = Vector2(0,55)
	await create_timer(DELAY*1.5).timeout
	await mouse(filler,false)
	check(events==["down","up"] and not target.has_focus(),"scroll and clip invalidate a held pointer")
	entry.queue_free()
	await frames()
