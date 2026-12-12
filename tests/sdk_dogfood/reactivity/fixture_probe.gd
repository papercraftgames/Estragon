extends SceneTree

const Profile = preload("res://addons/estragon/runtime/composition/profile.tres")
const Sources = preload("res://addons/estragon/runtime/composition/source_provenance.gd")

var host_commits: int
var child_commits: int
var layout_passes: int
var layout_started: int
var layout_observed: Array[int]
var native_sort_us: Array[int]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var provenance := OS.get_cmdline_user_args().has("provenance")
	if provenance and not Sources.enable():
		quit(1)
		return
	var fixture = load("res://reactivity/generated/Fixture.gd")
	if fixture==null or not fixture.can_instantiate():
		quit(1)
		return
	for variant_name in ["monolithic", "native", "child"]:
		var host: Control = fixture.new()
		host.variant_name = variant_name
		root.add_child(host)
		await host.render_complete
		for frame in 4:
			await process_frame
		var rows: VBoxContainer = host.retained_rows
		var label: Label = host.status_label()
		var row_ids := rows.get_children().map(func(row): return row.get_instance_id())
		host.render_complete.connect(func(): host_commits += 1)
		_watch_layout(host.fixture_layout)
		_watch_layout(rows)
		if variant_name == "child":
			host.status.render_complete.connect(func(): child_commits += 1)
			_watch_layout(host.status)
		host_commits = 0
		child_commits = 0
		layout_passes = 0
		native_sort_us.clear()
		Profile.set_enabled(true)
		Profile.reset()
		var frames: Array[int] = []
		for index in 30:
			var message := "Update %03d" % index
			var now := Time.get_ticks_usec()
			host.publish(message)
			await RenderingServer.frame_post_draw
			frames.append(Time.get_ticks_usec() - now)
			if label.text != message or label != host.status_label():
				printerr("FAIL %s publication or retained label at %d" % [variant_name, index])
				quit(2)
				return
			await process_frame
		var retained: bool = rows == host.retained_rows and row_ids == rows.get_children().map(func(row): return row.get_instance_id())
		var report := Profile.snapshot()
		var idle_before: Dictionary = report.counts.duplicate()
		for frame in 5:
			await process_frame
		var quiet: bool = Profile.snapshot().counts == idle_before
		print("FIXTURE ", JSON.stringify({"variant": variant_name, "samples": frames,
			"host_commits": host_commits, "child_commits": child_commits, "layout_passes": layout_passes,
			"native_sort_us": native_sort_us,
			"retained": retained, "idle": quiet, "profile": report}))
		Profile.set_enabled(false)
		if not retained or not quiet or host_commits != (30 if variant_name == "monolithic" else 0) or child_commits != (30 if variant_name == "child" else 0):
			printerr("FAIL ", variant_name)
			quit(3)
			return
		root.remove_child(host)
		root.add_child(host)
		for frame in 4:
			await process_frame
		host.publish("After reentry")
		await RenderingServer.frame_post_draw
		var resumed: bool = label == host.status_label() and rows == host.retained_rows and label.text == "After reentry"
		print("LIFECYCLE ", variant_name, " retained and updated=", resumed)
		if not resumed:
			quit(4)
			return
		layout_observed.clear()
		for index in 8:
			layout_started = Time.get_ticks_usec()
			host.publish("A longer fixture status" if index % 2 == 0 else "Short")
			await RenderingServer.frame_post_draw
			await process_frame
		layout_started = 0
		print("LAYOUT ", variant_name, " mutation_to_sort_us=", layout_observed)
		if provenance:
			var native_rows := rows.get_children()
			var query_samples: Array[int] = []
			for index in 240:
				var started := Time.get_ticks_usec()
				var result := Sources.lookup(native_rows[index])
				query_samples.append(Time.get_ticks_usec()-started)
				if result.status!="ok" or result.occurrence.instance_id!=row_ids[index]:
					printerr("FAIL provenance query ",result)
					quit(5)
					return
			query_samples.sort()
			print("SDK298_PROVENANCE_COST ",variant_name," queries=240 median_us=",query_samples[120]," p95_us=",query_samples[227])
		elif Sources.enable() or Sources.lookup(label).status!="disabled":
			printerr("FAIL provenance must be enabled before mount")
			quit(5)
			return
		host.queue_free()
		await process_frame
	quit()

func _watch_layout(container: Container) -> void:
	var started := [0]
	container.pre_sort_children.connect(func(): started[0] = Time.get_ticks_usec())
	container.sort_children.connect(func():
		if started[0]!=0: native_sort_us.append(Time.get_ticks_usec()-started[0])
		layout_event()
	)

func layout_event() -> void:
	layout_passes += 1
	if layout_started != 0:
		layout_observed.append(Time.get_ticks_usec() - layout_started)
