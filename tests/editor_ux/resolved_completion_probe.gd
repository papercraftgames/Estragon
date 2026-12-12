extends SceneTree
## Isolated source-only replay. Pass --baseline on the parent revision to
## record the same query with the structural regressions disabled.
const Completion = preload("res://addons/estragon/editor/completion.gd")
const Context = preload("res://addons/estragon/editor/lexical_context.gd")
const Profile = preload("res://addons/estragon/editor/profile.tres")
const Sources = preload("res://addons/estragon/compiler/project_sources.gd")
const PATH := "res://perf_fixture/Probe.gogo"
const BOX := "res://addons/estragon/runtime/node/box.gd"
const HEADER := 'extends Node2D\nconst Panel = preload("' + BOX + '")\n'
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("PERF300 FAIL ",label)

func write(path: String, bytes: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var output := FileAccess.open(path,FileAccess.WRITE)
	output.store_string(bytes)

func options(model, text: String) -> Array:
	var rows := text.split("\n")
	return model.candidates(text,PATH,Context.new(),rows.size()-1,rows[-1].length())

func includes(choices: Array, insert: String, type: String = "") -> bool:
	return choices.any(func(item): return item.insert==insert and (type.is_empty() or item.text.ends_with(" — "+type)))

func exact(model) -> bool:
	var counts: Dictionary = Profile.snapshot().counts
	return not model.project_index.discovered and counts.get("completion.project_items",0)==0 and counts.get("completion.project_classification",0)==0

func cold(size: int, baseline: bool) -> void:
	var fixture := 'extends "'+BOX+'"\n'
	for index in range(12):
		fixture += "var field_%d: float = 0.0\nfunc probe_%d() -> float: return field_%d\n" % [index,index,index]
	for index in range(size):
		write("res://perf_fixture/Other%02d.gogo" % index,fixture)
	var samples := []
	var inventory := []
	var counts := {}
	for attempt in range(3):
		var model := Completion.new()
		Profile.reset()
		var start := Time.get_ticks_usec()
		var choices := options(model,HEADER+"func view(): return <Panel hei")
		samples.append(Time.get_ticks_usec()-start)
		var profile := Profile.snapshot()
		counts = profile.counts
		inventory.append(profile.max_us.get("completion.project_items",0))
		check(includes(choices,"height"),"cold explicit Box height at size "+str(size))
		if not baseline:
			check(exact(model),"cold explicit Box performs no inventory work")
	print("PERF300 cold ",size," ",JSON.stringify({"candidate_us":samples,"inventory_us":inventory,"counts":counts}))

func explicit_targets() -> void:
	Profile.reset()
	var native_text := "extends Node2D\nconst Native = Node2D\nfunc view(): return <Native pos"
	var model := Completion.new()
	check(includes(options(model,native_text),"position","Vector2") and exact(model),"explicit native identity without inventory")
	check(includes(options(model,HEADER+"func view(): return <Panel layout_app"),"layout_applied"),"typed addon base signal")
	var shadowed := HEADER.replace("Panel","Button") + "const Other = Button\nfunc view(): return <Other hei"
	check(includes(options(model,shadowed),"height") and exact(model),"transitive explicit alias keeps imported identity when it shadows native Button")
	var duplicate := HEADER + 'const Panel = preload("' + BOX + '")\nfunc view(): return <Panel hei'
	check(options(model,duplicate).is_empty() and exact(model),"duplicate lexical preload aliases are ambiguous")
	var layout := HEADER+"func view():\n\tlayout const <Region><Panel /></Region>\n\treturn <Panel hei"
	check(includes(options(model,layout),"height") and exact(model),"visible layout area inherits its exact imported base")
	var placement := HEADER+"layout const <Region><Area /></Region>\nfunc view(): return <Region><Panel row"
	check(includes(options(model,placement),"row_span") and exact(model),"exact Grid parent still supplies placement for the requested prefix")
	var text := 'extends Node2D\nconst Pick = preload("Local.gd")\nfunc view(): return <Pick '
	var local := "res://perf_fixture/Local.gogo"
	var base := "res://perf_fixture/Base.gogo"
	var output := Sources.output_for(local)
	model.sources[local] = 'extends "Base.gd"\nvar badge: String = ""\nsignal picked(index: int)\n'
	model.sources[base] = "extends Node2D\nvar marker: float = 2.0\n"
	check(includes(options(model,text+"mar"),"marker","float"),"unsaved generated-path alias inherits from unsaved Gogo base")
	check(includes(options(model,text+"pic"),"picked"),"unsaved Gogo signal")
	check(not FileAccess.file_exists(output) and not ResourceLoader.has_cached(output),"source-only lookup does not generate or load the script")
	check(model.definition_location(text,PATH,"Pick",2).is_empty() and model.definition(text,PATH,"Pick")==local and exact(model),"explicit definition jumps to unsaved authored source without discovery")
	var plan := model.import_plan(text,PATH,[{"alias":"PanelBox","path":BOX}],2)
	check(plan.text.contains("const PanelBox") and exact(model),"explicit import plan performs no inventory lookup")
	var named := HEADER+'func build_view(): return <Panel id="PanelBox" />'
	check(model.import_plan(named,PATH,[{"alias":"PanelBox","path":BOX}],2).text.is_empty() and exact(model),"import plan reserves authored GGX ID")
	model.sources[base] = "extends Node2D\nvar marker: int = 2\n"
	check(includes(options(model,text+"mar"),"marker","int"),"referenced base buffer invalidates member types")
	model.sources[base] = "extends Node2D\nfunc _init(value: float): pass\n"
	check(options(model,text+"key").is_empty(),"inherited required constructor blocks GGX completion")
	model.sources[local] += "func _init(value: float = 0.0): super(value)\n"
	check(includes(options(model,text+"bad"),"badge","String"),"optional constructor remains constructible")
	model.sources[local] = "extends RefCounted\nvar badge: String\n"
	check(options(model,text+"bad").is_empty(),"non-Node alias cannot supply tag members")
	model.sources[local] = "@abstract\nextends Node2D\nvar badge: String\n"
	check(options(model,text+"bad").is_empty(),"abstract alias cannot supply tag members")
	model.sources[local] = 'extends "Base.gd"\nvar badge: String\n'
	model.sources[base] = 'extends "Local.gd"\n'
	check(options(model,text+"bad").is_empty(),"cyclic inheritance is rejected")
	model.sources[local] = "extends Node2D\nvar badge: String\n"
	write(output,"extends Node2D\nvar bogus: String\n")
	write(output+".map.json","{}")
	check(includes(options(model,text+"bad"),"badge") and options(model,text+"bog").is_empty(),"buffer beats stale generated bytes")
	model.sources.clear()
	check(options(model,text+"bog").is_empty() and model.definition(text,PATH,"Pick").is_empty(),"orphan generated output cannot supply a tag or definition")
	check(exact(model),"referenced source changes never classify unrelated components")

func discovery() -> void:
	var model := Completion.new()
	var header := "extends Node2D\nfunc view(): return <"
	var original := "res://perf_fixture/Card.gogo"
	write(original,"extends Node2D\nvar size_hint: int = 1\n")
	Profile.reset()
	check(includes(options(model,header+"Node2D pos"),"position") and Profile.snapshot().counts.get("completion.project_items",0)==0,"bare native name checks collisions without classifying components")
	check(includes(options(model,header+"Card size_"),"size_hint","int"),"unique bare name resolves its authored component")
	check(model.definition(header+"Card />",PATH,"Card")==original,"bare definition finds authored component")
	check(model.import_plan(header+"Card />",PATH).text.contains('preload("Card.gd")'),"Add Missing Imports finds the unique project tag")
	Profile.reset()
	check(includes(options(model,header+"Car"),"Card") and Profile.snapshot().counts.get("completion.project_classification",0)>0,"prefix offers project import and classifies inventory on demand")
	write("res://perf_fixture/Other/Card.gogo","extends RefCounted\n")
	write("res://perf_fixture/Node2D.gogo","extends Node2D\n")
	model.invalidate()
	check(options(model,header+"Card size_").is_empty(),"duplicate authored names remain ambiguous even if one cannot construct")
	check(options(model,header+"Node2D pos").is_empty(),"bare native spelling with authored collision stays ambiguous")
	check(options(model,header+"Missing key").is_empty(),"missing component has no GGX properties")
	check(includes(options(model,"extends Node2D\nconst Native = Node2D\nfunc view(): return <Native pos"),"position"),"explicit native alias disambiguates colliding filename")

func snapshot() -> void:
	Profile.reset()
	var scope := Sources.new()
	scope.exact_snapshot = true
	var path := "res://perf_fixture/Virtual.gogo"
	scope.overrides[path] = "extends Node2D\nvar virtual_field: String\nfunc value() -> StandardMaterial3D: return null\n"
	scope.overrides["res://perf_fixture/generated/Local.gd.map.json"] = "{}"
	var model := Completion.new()
	model.project_index = scope
	var text := 'extends Node2D\nconst Pick = preload("Virtual.gd")\nfunc view(): return <Pick virtual_'
	check(includes(options(model,text),"virtual_field","String") and exact(model),"supplied snapshot works without disk or project discovery")
	check(options(model,HEADER+"func view(): return <Panel hei").is_empty(),"snapshot forbids unlisted disk Script")
	check(model.definition(HEADER,PATH,"Panel").is_empty(),"snapshot definition cannot escape the source inventory")
	check(options(model,text.replace("Virtual.gd","Local.gd").replace("virtual_","bog")).is_empty(),"snapshot cannot use orphan generated output on disk")
	check(model.definition(text,PATH,"Pick")==path,"exact snapshot definition uses authored path")
	var receiver := 'extends Node2D\nconst Pick = preload("Virtual.gd")\nfunc view():\n\tvar item := Pick.new().value()\n\titem.'
	check(includes(options(model,receiver),"albedo_color") and exact(model),"inferred native receiver uses exact supplied Script source without inventory walks")
	check(options(model,receiver.replace("Virtual.gd","Local.gd")).is_empty(),"inferred Script receiver cannot escape the supplied snapshot")
	var updated := Sources.new()
	updated.exact_snapshot = true
	updated.overrides[path] = "extends Node2D\nvar virtual_field: int\nfunc value() -> BoxMesh: return null\n"
	check(includes(options(model,text),"virtual_field","String"),"original snapshot member value remains usable")
	model.project_index = updated
	check(includes(options(model,text),"virtual_field","int") and exact(model),"replaced scope invalidates exact target and members with unchanged caret text")
	var refreshed := options(model,receiver)
	check(includes(refreshed,"size") and not includes(refreshed,"albedo_color") and exact(model),"replaced snapshot invalidates inferred type")
	Profile.reset()
	check(includes(options(model,receiver),"size") and exact(model) and Profile.snapshot().counts.get("completion.declarations",0)==0,"warm inferred receiver reuses scoped index")

func _initialize() -> void:
	write("res://gogo.config.json",'{"version":1,"source_roots":["perf_fixture"]}')
	write(PATH,HEADER)
	Profile.set_enabled(true)
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	cold(1,baseline)
	cold(31,baseline)
	if not baseline:
		explicit_targets()
		discovery()
		snapshot()
	Profile.set_enabled(false)
	print("PERF300 ",checks," checks, ",failures," failures")
	if failures==0: print("PERF300_OK")
	quit(0 if failures==0 else 1)
