extends SceneTree
## Run in an isolated project with the staged owner Counter fixture under app/.
const API = preload("res://addons/estragon/editor/semantic_diagnostics.gd")
const Compiler = preload("res://addons/estragon/compiler/compiler.gd")
const Validation = preload("res://addons/estragon/compiler/script_validation.gd")
const Completion = preload("res://addons/estragon/editor/completion.gd")
const Lexical = preload("res://addons/estragon/editor/lexical_context.gd")
const COUNTER := "res://app/CounterMaterial.gogo"
const OUTPUT := "res://app/generated/CounterMaterial.gd"
const PANEL := "res://app/InspectorPanelFixture.gogo"
const BASE := "res://app/Base.gd"
const MARKER := "res://native-executed"

var query := API.new()
var failures: Array[String] = []
var serial := 0
var native: bool = API.capabilities().native
var baseline: String

func _initialize() -> void:
	baseline = FileAccess.get_file_as_string(COUNTER)
	_expect(not baseline.is_empty(),"owner fixture present")
	_expect(native==(Engine.get_version_info().minor==7),"pinned capability negotiation")
	_owner_reproduction()
	_generated_signals()
	_contracts()
	_native_language()
	_execution_boundary()
	print("LANG-DIAG native capability=%s checks=%d failures=%s" % [native,serial,failures])
	quit(0 if failures.is_empty() else 1)

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		printerr("LANG-DIAG FAIL: "+label)

func _run(text: String, dependencies: Dictionary = {}, path := COUNTER, profile := true, warnings := {}) -> Dictionary:
	serial += 1
	var id := "request-"+str(serial)
	var docs := {path:{"text":text,"revision":id}}
	for dependency in dependencies:
		docs[dependency] = {"text":dependencies[dependency],"revision":dependencies[dependency].sha256_text()}
	var started := Time.get_ticks_usec()
	var updated := query.update(id,docs,{"native_profile":profile,"project_revision":"isolated-fixture","sdk_revision":"working-tree","warning_settings":warnings})
	_expect(updated.status=="ok","snapshot accepted "+id)
	var result := query.analyze(id,path)
	_expect(result.status=="ok","current snapshot analyzed "+id)
	_expect(result.snapshot==id and result.revision==id and result.dependencies.size()==docs.size(),"exact revision vector "+id)
	print("LANG-DIAG ",id," ",Time.get_ticks_usec()-started,"us ",result.coverage," ",result.reason," ",result.timings)
	return result

func _errors(result: Dictionary) -> Array:
	return result.records.filter(func(record): return record.severity=="error")

func _has(result: Dictionary, fragment: String, origin := "") -> bool:
	return result.records.any(func(record): return fragment in record.message and (origin.is_empty() or record.origin==origin))

func _attribute(attribute: String) -> String:
	return "# 🐲\r\n"+baseline.replace('name="Cube"','name="🐲" '+attribute)

func _range(text: String, record: Dictionary) -> String:
	return text.substr(record.range.start.offset,record.range.end.offset-record.range.start.offset)

func _owner_reproduction() -> void:
	var unknown := _attribute('junk="nothing"')
	var bad := _run(unknown)
	_expect(_has(bad,"property/signal junk","frontend"),"owner unknown attribute")
	_expect(bad.records.size()==1 and _range(unknown,bad.records[0])=="junk","UTF-32 range after supplementary character and CRLF")
	var incomplete := _attribute("").replace("material_override={box_material}","material_override={box_material}\n                    junk=")
	var syntax := _run(incomplete)
	_expect(_has(syntax,"Expected a quoted string","syntax"),"owner missing value remains parser error")
	_expect(syntax.records[0].precision=="point" and syntax.records[0].range.start.offset==incomplete.find("junk=")+5,"missing value insertion point")
	var wrong := _attribute("material_overlay={32}")
	var typed := _run(wrong)
	if native:
		var error := _errors(typed)
		_expect(error.size()==1 and _has(typed,"material_overlay","native"),"owner Material error from engine")
		if error.size()==1:
			_expect(_range(wrong,error[0])=="{32}","precise source-mapped Material expression")
			_expect(error[0].native.expected_type=="Material" and error[0].native.actual_type=="int","engine expected and actual types")
			var build := Compiler.compile(wrong,COUNTER,OUTPUT)
			_expect(build.ok,"normal build reaches native validation")
			print("LANG-DIAG BEGIN expected build rejection")
			var validated := Validation.validate(build,OUTPUT)
			print("LANG-DIAG END expected build rejection")
			_expect(not validated.ok and validated.diagnostics.size()==1 and validated.diagnostics[0].native.message==error[0].native.message,"actual native build parity")
	else:
		_expect(typed.coverage.native=="unavailable" and _errors(typed).is_empty(),"4.0 advertises missing native diagnostics")
	var same := query.analyze(typed.snapshot,COUNTER)
	_expect(same.cached and same.records==typed.records,"warm exact snapshot")
	for attribute in ["material_overlay={box_material}","material_overlay={null}","", "material_overlay={dynamic_value()}"]:
		var source := _attribute(attribute)
		if "dynamic_value" in attribute: source += "\nfunc dynamic_value(): return null\n"
		var valid := _run(source)
		_expect(_errors(valid).is_empty() and (not native or valid.coverage.native=="checked"),"valid Material/null/default/dynamic case "+attribute)
	_expect(query.analyze(typed.snapshot,COUNTER).status=="stale_snapshot","older response rejected after repair")
	_expect(query.analyze("request-"+str(serial),COUNTER,func(): return true).status=="cancelled","superseded request cancelled")
	_expect(not FileAccess.file_exists(OUTPUT) and not ResourceLoader.has_cached(OUTPUT),"typing did not publish or cache generated script")
	_expect(FileAccess.get_file_as_string(COUNTER)==baseline,"authored bytes unchanged")

func _contracts() -> void:
	var head := 'extends Node\nconst Element = preload("../../addons/estragon/runtime/composition/element.gd")\n'
	var render := head+'func build_view() -> Element:\n\treturn <InspectorPanelFixture caption="ok" custom_event={receive} />\nfunc receive(_value: int) -> void: pass\n'
	var panel := 'extends "res://app/Base.gd"\n@bindable var local_value: int = 0\n'
	var base := "extends Node\nsignal custom_event(value: int)\nvar caption: String\n"
	var dependencies := {PANEL:panel,BASE:base}
	var valid := _run(render,dependencies)
	_expect(_errors(valid).is_empty() and (not native or valid.coverage.native=="checked"),"ordinary inherited Script property and authored signal")
	dependencies[BASE] = base.replace("caption","headline")
	var renamed := _run(render,dependencies)
	_expect(_has(renamed,"property/signal caption","frontend"),"unsaved renamed inherited member invalidates dependency cache")
	_expect(renamed.dependencies[BASE]!=valid.dependencies[BASE],"changed dependency revision returned")
	_expect(_run(render.replace("caption=","headline="),dependencies).records.all(func(d): return d.severity!="error"),"renamed consumer repaired")
	var handler := _run(render.replace("receive(_value: int)","receive()"),{PANEL:panel,BASE:base})
	_expect(_has(handler,"Callable arity","frontend"),"provable direct signal handler arity")
	var unknown := _run(head+'func build_view() -> Element: return <NotAWidget />\n')
	_expect(_has(unknown,"Unknown Node GGX component","frontend"),"unknown tag")
	_expect(_has(_run(head+'func build_view() -> Element: return <Material />\n'),"non-constructible","frontend"),"nonconstructible tag")
	_expect(_has(_run(head+'func build_view() -> Element: return <InspectorPanelFixture />\n',{PANEL:panel,"res://other/InspectorPanelFixture.gogo":panel,BASE:base}),"Ambiguous project Gogo component","frontend"),"ambiguous tag")
	_expect(_has(_run(head+'func build_view() -> Element: return <Timer time_left={3} />\n'),"read-only","frontend"),"native read-only field")
	_expect(_has(_run(head+'func build_view() -> Element: return <Node name="a" name="b" />\n'),"Duplicate Node property","frontend"),"duplicate attribute")
	_expect(_has(_run(head+'func build_view() -> Element: return <Node id="a-b" />\n'),"id","frontend"),"invalid component ID")
	_expect(_has(_run(head+'func build_view() -> Element: return <Node bind:value={self.value} />\n'),"bind:* syntax was removed","frontend"),"legacy binding diagnostic")
	_expect(_has(_run(head+'func build_view() -> Element: return <MeshInstance3D material_overlay="bad" />\n'),"only strings","frontend"),"invalid literal form")
	var spread := head+'func build_view() -> Element: return <Node {...props()} name={&"ok"} />\nfunc props(): return {}\n'
	var spreads := _run(spread)
	_expect(_errors(spreads).is_empty(),"dynamic spread and StringName valid")

func _native_language() -> void:
	var wrong := baseline+"\nfunc wrong() -> int:\n    var broken = missing_identifier\n    move_local_x()\n    return \"wrong\"\n"
	var actual := _run(wrong)
	var warn := _run("extends Node\nfunc note():\n\tvar unused_check := 1\n",{},"res://app/Note.gd")
	if not native: return
	_expect(_has(actual,"missing_identifier","native") and _has(actual,"Too few arguments","native"),"multiple real native diagnostics")
	_expect(_has(actual,"return","native"),"native return type error")
	_expect(warn.warnings=="native" and warn.records.any(func(record): return record.severity=="warning" and record.native.code=="UNUSED_VARIABLE"),"genuine engine warning")
	var bad := _run(_attribute("material_overlay={not_declared}"))
	_expect(_has(bad,"not_declared","native"),"native GDScript island")
	var enums := 'extends Node\nconst Element = preload("../../addons/estragon/runtime/composition/element.gd")\nfunc build_view() -> Element: return <Node process_mode={Node.PROCESS_MODE_DISABLED} />\n'
	_expect(_errors(_run(enums)).is_empty(),"valid native enum")

func _generated_signals() -> void:
	var compiled := Compiler.compile(baseline,COUNTER,OUTPUT)
	_expect(compiled.ok and compiled.code.contains('@warning_ignore("unused_signal")\nsignal render_complete\n')
		and compiled.code.contains('@warning_ignore("unused_signal")\nsignal cube_changed(previous: MeshInstance3D, value: MeshInstance3D)')
		and not compiled.code.contains('@warning_ignore("unused_signal")\nsignal count_changed'),"only dynamically emitted Counter signals carry declaration-local annotations")
	var clean := _run(baseline)
	_expect(clean.records.is_empty() and clean.get("native_details",[]).is_empty(),"valid repeat Counter emits no live diagnostic")
	_expect(clean.coverage.native==("checked" if native else "unavailable"),"generated signal fix preserves capability reporting")
	var button_row := baseline.left(baseline.find('<Button name="Increment"')).count("\n")
	var lines := baseline.split("\n")
	var column := lines[button_row].find("<Button")+8
	var choices := Completion.new().candidates(baseline,COUNTER,Lexical.new(),button_row,column)
	var property_types := {"auto_repeat":"bool","repeat_delay":"float","repeat_interval":"float"}
	for property in property_types:
		var suffix: String = " — "+property_types[property]
		_expect(choices.any(func(item): return item.insert==property and item.kind==CodeEdit.KIND_MEMBER and item.text.ends_with(suffix)),
			"typed button property offered "+property)
	for event in ["button_down","button_up"]:
		_expect(choices.any(func(item): return item.insert==event and item.kind==CodeEdit.KIND_SIGNAL),"button lifecycle signal offered "+event)
	var bad_handler := _run(baseline.replace("func start_hold()","func start_hold(_extra: int)"))
	_expect(_has(bad_handler,"Callable arity","frontend"),"button_down checks handler signature")
	var bad_literal := _run(baseline.replace("repeat_interval={0.08}",'repeat_interval="soon"'))
	_expect(_has(bad_literal,"only strings","frontend"),"float repeat timing rejects a String literal")
	var bad_type := _run(baseline.replace("repeat_delay={0.4}","repeat_delay={bad_delay()}")+"\nfunc bad_delay() -> Vector2: return Vector2.ONE\n")
	if not native: return
	_expect(_has(bad_type,"repeat_delay","native"),"native typed repeat setting rejects Vector2")

	var logger = Validation._capture(OUTPUT)
	logger.include_warnings = true
	OS.call("add_logger",logger)
	var validated := Validation.validate(compiled,OUTPUT)
	OS.call("remove_logger",logger)
	_expect(EngineDebugger.is_active() and validated.ok and logger.snapshot().is_empty(),"ordinary native validation with warning delivery enabled produces no generated signal warnings")

	var authored := baseline.replace("extends Node2D\n","extends Node2D\nsignal unused_changed\n")
	authored += "\nfunc warning_sample():\n    var unused_sample := 1\n"
	var warnings := {"unused_signal":1,"unused_variable":1}
	var own := _run(authored,{},COUNTER,true,warnings)
	_expect(own.records.any(func(record): return record.severity=="warning" and record.native.code=="UNUSED_SIGNAL" and "signal unused_changed" in _range(authored,record)),
		"authored _changed name stays a source-mapped native warning")
	_expect(own.records.any(func(record): return record.severity=="warning" and record.native.code=="UNUSED_VARIABLE"),"authored variable warning remains visible")
	_expect(own.native_details.is_empty(),"authored warnings do not bring back synthetic warnings")
	var quiet := _run(authored,{},COUNTER,true,{"unused_signal":0,"unused_variable":1})
	_expect(quiet.records.size()==1 and quiet.records[0].native.code=="UNUSED_VARIABLE","caller warning settings still apply")

	var data_path := "res://app/WarningsData.gogo"
	var data := "@bindable\nextends RefCounted\nvar tags: ArrayCollection[String] = []\n"
	var data_build := Compiler.compile(data,data_path,"res://app/generated/WarningsData.gd")
	_expect(data_build.ok and data_build.code.contains('@warning_ignore("unused_signal")\nsignal _gogo_data_changed'),"data graph change signal uses the same local annotation")
	var with_dependency := 'extends Node\nconst DataModel = preload("generated/WarningsData.gd")\nfunc make(): return DataModel.new()\n'
	var dep := _run(with_dependency,{data_path:data+"\nsignal dependency_changed\n"},BASE,true,warnings)
	_expect(dep.records.any(func(record): return record.path==data_path and record.severity=="warning" and record.native.code=="UNUSED_SIGNAL" and "dependency_changed" in record.message)
		and dep.native_details.is_empty(),"generated dependency preserves authored warnings and suppresses only its dynamic data signal")

	# Feed the real checker a deliberate fault outside the generated code's
	# authored map. This models an emitter regression independently of syntax.
	var snapshot := "unmapped-generated-fault"
	query.update(snapshot,{COUNTER:{"text":baseline,"revision":snapshot}},{"native_profile":true})
	var generated = query._compile(COUNTER)
	var original: String = generated.code
	generated.code += "\nfunc _test_generated_fault() -> int: return no_generated_member\n"
	var fault := query._analyze(COUNTER,func(): return false)
	generated.code = original
	_expect(fault.reason=="native_diagnostics_without_authored_location" and fault.native_details.any(func(record):
		return record.severity=="error" and "no_generated_member" in record.message),"unmapped generated native errors remain visible")

func _execution_boundary() -> void:
	var marker := ProjectSettings.globalize_path(MARKER)
	var write := 'FileAccess.open(%s,FileAccess.WRITE).store_string("executed")' % var_to_str(marker)
	var static_init := 'extends Node\nstatic func _static_init():\n\t'+write+'\n'
	var static_field := 'extends Node\nstatic var executed = start()\nstatic func start():\n\t'+write+'\n'
	var tool := '@tool\nextends Node\nfunc _init():\n\t'+write+'\n'
	var head := "extends Node\n"
	var dependency := "res://app/Sentinel.gd"
	var dep := {dependency:static_init}
	var init := _run(static_init,{},dependency)
	var preloaded := _run(head+'const Trigger = preload("res://app/Sentinel.gd")\n',dep,"res://app/Main.gd")
	var hidden := _run(head+'const Trigger = preload("res://app/"+"Sentinel.gd")\n',dep,"res://app/Main.gd")
	var loaded := _run(head+'func _init():\n\t'+write+'\n\tload("res://app/Sentinel.gd")\n',dep,"res://app/Main.gd")
	var authored_tool := _run(tool,{},dependency)
	var raw := _run(head+'const Raw = r"just text"\n',{},"res://app/Main.gd")
	var outside := _run(head+'const Missing = preload("res://app/Missing.gd")\n',{},"res://app/Main.gd")
	var static_value := _run(static_field,{},dependency)
	if native:
		_expect(init.reason=="authored_static_initialization" and preloaded.reason==init.reason,"static initializer and transitive preload denied")
		_expect(hidden.reason=="nonliteral_native_preload","computed path denied")
		_expect(loaded.coverage.native=="checked" and _errors(loaded).is_empty(),"runtime load and constructor analyzed without running")
		_expect(authored_tool.reason=="authored_tool_script" and raw.reason=="unsupported_native_raw_string","tool and unsupported lexical forms denied")
		_expect(outside.reason=="dependency_outside_snapshot","missing import has incomplete coverage")
		_expect(static_value.reason=="authored_static_initialization","static field initialization denied")
	_expect(not FileAccess.file_exists(MARKER) and not ResourceLoader.has_cached(dependency),"no authored constructor, tool, static init, load, or live Script cache execution")
	if native: _check_only_control(dependency,static_init)

func _check_only_control(path: String, code: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	_expect(file!=null,"positive sentinel control fixture can be staged")
	if file==null: return
	file.store_string(code)
	file.close()
	var output: Array = []
	var status := OS.execute(OS.get_executable_path(),PackedStringArray(["--headless","--path",
		ProjectSettings.globalize_path("res://"),"--check-only","--script",path]),output,true)
	_expect(status==0 and FileAccess.file_exists(MARKER),"bare --check-only executes the isolated static-init control")
	DirAccess.remove_absolute(MARKER)
	DirAccess.remove_absolute(path)
