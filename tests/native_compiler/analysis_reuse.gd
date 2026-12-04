extends SceneTree
## Optional baseline comparison. Run identical copies of this probe against both
## compiler checkouts and compare the artifact JSON, separately from the profile.
const Compiler = preload("res://addons/estragon/compiler/compiler.gd")
const Sources = preload("res://addons/estragon/compiler/project_sources.gd")
const Profile = preload("res://addons/estragon/editor/profile.gd")

const Wide := "extends Node2D\nconst Text = preload(\"res://addons/estragon/runtime/node/text.gd\")\nconst Column = preload(\"res://addons/estragon/runtime/node/vbox.gd\")\nstatic func caption():\n\treturn <Column>\n"
const Mixed := """extends Node2D
const Button = preload("res://addons/estragon/runtime/node/bu\\u0074ton.gd")
const Model = preload("res://examples/values/generated/Model.gd")
@bindable var model: Model = Model.new()
@bindable var count: int = 0
func inline(): return <Button text="inline" />
func nested(label: String = "été"):
	var callback := func():
		var prefix := "α"
		return prefix + label
	var values: ArrayCollection[Model] = [{"lives": 2}]
	for value in values:
		for other in values:
			var shadow := func(model: Dictionary): model = {"lives": 3}
			shadow.call({})
			self.model = {"lives": other.lives}
	return <Button text={callback.call() + str(self.count)} />
func multiline():
	var message := \"\"\"alpha
	beta 🐈\"\"\"
	return <Button text={message} />
func final_method(): return <Button text="EOF" />"""

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Expected an absolute output JSON path after --")
		quit(1)
		return
	var wide := Wide
	for row in range(72):
		wide += '\t\t<Text key="%d" text="Representative row %d" />\n' % [row,row]
	wide += "\t</Column>\n"
	var cases := [
		["res://tests/Wide.gogo",wide,true],
		["res://tests/Mixed.gogo",Mixed,true],
		["res://tests/🧪/Mixed.gogo",Mixed,true],
		["authored/Moved.gogo",("\n"+Mixed).replace("\n","\r\n"),true],
		["res://tests/Mixed.gogo",Mixed.replace('var shadow := func(model: Dictionary)', 'var shadow := func(value: Dictionary)'),true],
		["res://tests/Broken.gogo",Mixed.replace('<Button text="EOF" />','<MissingTag />'),false],
		["res://tests/Broken.gogo",Mixed.replace('<Button text="EOF" />','<Button text="unfinished'),false],
		["res://tests/Broken.gogo",Mixed,true],
	]
	for path in ["examples/data/Inventory.gogo","examples/layouts/Library.gogo","examples/layouts/Layouts.gogo"]:
		cases.append(["res://"+path,FileAccess.get_file_as_string("res://"+path),true])
	var artifacts := []
	var profiles := []
	for entry in cases:
		var source_name: String = entry[0]
		var generated := source_name.get_base_dir().path_join("generated").path_join(source_name.get_file().get_basename()+".gd")
		if not generated.begins_with("res://"): generated = "res://"+generated
		var profile := Profile.new()
		var result: Compiler.Compilation
		for attempt in range(4 if source_name.ends_with("/Wide.gogo") else 1):
			var project := Sources.new()
			project.profiler = profile
			project.track_import_projection = true
			result = Compiler.compile(entry[1],source_name,generated,project,true)
		if result.ok != entry[2] or entry[1].is_empty():
			push_error("Unexpected compile result for "+source_name+": "+str(result.diagnostics))
			quit(1)
			return
		var diagnostics := []
		for diagnostic in result.diagnostics:
			diagnostics.append([diagnostic.source_name,diagnostic.message,diagnostic.span.start.offset,
				diagnostic.span.end.offset,diagnostic.span.start.line,diagnostic.span.start.column,
				diagnostic.span.end.line,diagnostic.span.end.column])
		artifacts.append({"source":source_name,"code":result.code,"map":result.source_map.serialize() if result.ok else "",
			"live":result.live,"diagnostics":diagnostics,"projection":result.import_projection})
		profiles.append({"source":source_name,"profile":profile.snapshot()})
	var output := FileAccess.open(args[0],FileAccess.WRITE)
	var metrics := FileAccess.open(args[0]+".profile",FileAccess.WRITE)
	if output == null or metrics == null:
		push_error("Could not write compiler equivalence evidence")
		quit(1)
		return
	output.store_string(JSON.stringify(artifacts)+"\n")
	metrics.store_string(JSON.stringify(profiles)+"\n")
	print("HOT01_ANALYSIS_ARTIFACTS ", artifacts.size())
	quit()
