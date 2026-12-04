extends SceneTree

const Build = preload("res://addons/estragon/editor/build_service.gd")
const Background = preload("res://addons/estragon/editor/background_changes.gd")
const Leaf := "res://app/Leaf.gogo"
const Mid := "res://app/Mid.gogo"
const Host := "res://app/Host.gogo"
const Probe := "res://app/generated/Probe.gd"
const Element := "const Element = preload(\"res://addons/estragon/runtime/composition/element.gd\")\n"
const Text := "const Text = preload(\"res://addons/estragon/runtime/node/text.gd\")\n"
var observer = Background.new()
var memo := {}
var checks := 0
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	print("HOT01_INCREMENTAL ",label,": ",ok)
	failed = failed or not ok

func write(path: String, content: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(content)
	file.close()

func replace(path: String, from: String, to: String) -> void:
	var original := FileAccess.get_file_as_string(path)
	check(original.contains(from),"fixture contains "+from)
	write(path,original.replace(from,to))

func build() -> Dictionary:
	var change: Dictionary = observer.poll()
	var before: Dictionary = observer.begin(change.get("snapshot",{}))
	var report := Build.run_build("res://",observer.retired(before),null,true,before,memo,true)
	observer.accept(before,report)
	return report

func compare(warm: Dictionary, label: String) -> void:
	var cold := Build.run_build("res://",[],null,true)
	check(warm.ok==cold.ok and warm.outputs==cold.outputs and warm.source_diagnostics==cold.source_diagnostics and warm.diagnostics==cold.diagnostics,label+" diagnostics and inventory")
	if warm.ok:
		check(warm.background_artifacts==cold.background_artifacts and warm.live==cold.live and cold.changed.is_empty(),label+" code, map and live descriptors")

func run() -> void:
	var leaf := "extends Node2D\n"+Element+Text+"@bindable var caption: String = \"stored\"\nfunc build_view() -> Element:\n\treturn <Text text=\"One\" width=\"80px\" />\n"
	write(Leaf,leaf)
	write(Mid,"extends \"Leaf.gd\"\n")
	write(Host,"extends Node2D\n"+Element+"const Mid = preload(\"Mid.gd\")\nfunc build_view() -> Element:\n\treturn <Mid caption=\"authored\" />\n")
	write("res://app/Probe.gogo","extends RefCounted\nstatic func witness() -> String:\n\treturn \"saved\"\n")
	var initial := build()
	check(initial.ok and initial.work.compiled==4 and initial.work.validated==4,"cold seed validates every output")
	if not initial.ok:
		print(JSON.stringify(initial))
		quit(1)
		return

	replace(Leaf,"One","émoji 🐈 long")
	var body := build()
	check(body.ok and body.work.compiled==1 and body.work.import_cutoffs>=2 and body.work.validated==4 and body.work.written==2,"Unicode visual edit cuts direct and inherited readers but validates every native path")
	compare(body,"visual edit")
	replace(Leaf,"80px","125px")
	var next := build()
	check(next.ok and next.work.compiled==1,"repeated visual edit advances prior source observations")
	compare(next,"geometry edit")

	replace(Leaf,"caption: String","title: String")
	var rejected := build()
	check(not rejected.ok and rejected.work.compiled>=3 and FileAccess.get_file_as_bytes("res://app/generated/Leaf.gd").get_string_from_utf8().contains("caption"),"typed declaration propagates and invalid consumer retains previous artifacts")
	compare(rejected,"invalid consumer")
	replace(Host,"caption=","title=")
	var repaired := build()
	check(repaired.ok and repaired.work.compiled>=3 and repaired.work.validated==4,"metadata repair recompiles transitive readers")
	compare(repaired,"metadata repair")

	replace(Leaf,"func build_view", "# moved declaration\nfunc build_view")
	var moved := build()
	check(moved.ok and moved.work.compiled>=3 and moved.work.import_cutoffs==0,"comments and moved source spans retain conservative propagation")
	compare(moved,"moved source")
	memo.clear()
	var cold_cache := build()
	check(cold_cache.ok and cold_cache.work.compiled==4 and cold_cache.work.validated==4,"memo loss restores full frontend and native validation")

	var actual: GDScript = load(Probe)
	var published := FileAccess.get_file_as_string(Probe)
	actual.source_code = published.replace("\"saved\"","\"stale\"")
	var stale_reload := actual.reload()
	actual.source_code = published
	check(stale_reload==OK and actual.call("witness")=="stale","equal source bytes reproduce obsolete compiled native code")
	var validated := build()
	check(validated.ok and validated.work.compiled==0 and validated.work.validated==4 and load(Probe)==actual and actual.call("witness")=="saved","warm reuse still reloads actual Script identity and rejects stale bytecode as evidence")

	var map_path := Probe+".map.json"
	write(map_path,"tampered")
	var artifact := build()
	check(artifact.ok and artifact.work.compiled==4 and artifact.work.written==1,"changed generated map invalidates the exact output witness")
	compare(artifact,"map repair")

	write("res://app/Independent.gogo","extends RefCounted\n")
	var added := build()
	check(added.ok and added.work.compiled==5,"added source invalidates inventory")
	DirAccess.remove_absolute("res://app/Independent.gogo")
	var retired := build()
	check(retired.ok and retired.work.compiled==4 and not FileAccess.file_exists("res://app/generated/Independent.gd"),"deleted source retires its artifacts")
	compare(retired,"inventory repair")
	var config := "res://gogo.config.json"
	write(config,"{\"version\":1,\"source_roots\":[\"app\"]}\n")
	var config_edit := build()
	check(config_edit.ok and config_edit.work.compiled==4 and config_edit.work.validated==4,"changed config bytes invalidate the warm environment")
	compare(config_edit,"config edit")

	var library := "res://app/Library.gogo"
	write(library,"extends RefCounted\nexport layout const <Shared gap=\"4px\">\n\t<Main />\n</Shared>\n")
	var before_host := FileAccess.get_file_as_string(Host)
	write(Host,"extends Node2D\n"+Element+"const Library = preload(\"Library.gd\")\nvar library: Library = Library.new()\nfunc build_view() -> Element:\n\treturn <library.Shared />\n")
	var preset := build()
	check(preset.ok and preset.work.compiled==5,"exported layout gets a fresh consumer on import")
	if not preset.ok: print("HOT01_PRESET_DIAGNOSTICS ",preset.diagnostics)
	if preset.ok:
		replace(library,"4px","9px")
		var changed_preset := build()
		check(changed_preset.ok and changed_preset.work.compiled>=2 and changed_preset.work.import_cutoffs==0,"a changed exported default keeps whole-source invalidation")
		compare(changed_preset,"exported preset edit")
	write(Host,before_host)
	var reset_import := build()
	check(reset_import.ok,"restoring an import replaces previous consumer edges")
	if reset_import.ok and preset.ok:
		replace(library,"9px","6px")
		var after_reset := build()
		check(after_reset.ok and after_reset.work.compiled==1,"the retired import no longer recompiles its former consumer")
		compare(after_reset,"retired import edge")
	write(Host,"extends Node2D\n"+Element+"func build_view() -> Element:\n\treturn <Recovered />\n")
	var missing := build()
	check(not missing.ok,"missing project tag fails without publishing a partial transaction")
	compare(missing,"missing project tag")
	var recovered := "res://app/Recovered.gogo"
	write(recovered,"extends Node2D\n")
	var recovered_build := build()
	check(recovered_build.ok and recovered_build.work.compiled==6,"new project tag repairs the failed dependency without another Host edit")
	compare(recovered_build,"resolved project tag")
	DirAccess.make_dir_recursive_absolute("res://app/duplicate")
	var collision := "res://app/duplicate/Recovered.gogo"
	write(collision,"extends Node2D\n")
	var ambiguous := build()
	check(not ambiguous.ok and str(ambiguous.diagnostics).contains("Ambiguous project Gogo component Recovered"),"name collision invalidates automatic resolution")
	compare(ambiguous,"ambiguous project tag")
	DirAccess.rename_absolute(collision,"res://app/duplicate/Renamed.gogo")
	var renamed := build()
	check(renamed.ok and renamed.work.compiled==7,"renaming the duplicate repairs the exact source inventory")
	compare(renamed,"renamed source")

	var uid := ResourceUID.create_id()
	var native_a := "res://app/NativeA.gd"
	var native_b := "res://app/NativeB.gd"
	write(native_a,"extends Node2D\n")
	write(native_b,"extends Node2D\n")
	ResourceUID.add_id(uid,native_a)
	write(Host,"extends Node2D\n"+Element+"const Link = preload(%s)\nfunc build_view() -> Element:\n\treturn <Link />\n"%JSON.stringify(ResourceUID.id_to_text(uid)))
	var initial_uid := build()
	check(initial_uid.ok and FileAccess.get_file_as_string("res://app/generated/Host.gd").contains("NativeA.gd"),"UID-resolved native alias is emitted by its actual path")
	ResourceUID.set_id(uid,native_b)
	var remapped := build()
	check(remapped.ok and remapped.work.compiled==7 and FileAccess.get_file_as_string("res://app/generated/Host.gd").contains("NativeB.gd"),"UID-only remap invalidates the warm frontend witness")
	compare(remapped,"native UID remap")
	ResourceUID.remove_id(uid)

	var model := "res://app/Model.gogo"
	var shape := '@bindable\nextends RefCounted\nvar title: String = "initial"\n'
	var hydration := '.assign(self, "model", Model.new()'
	var generated_host := "res://app/generated/Host.gd"
	write(model,shape)
	write(Host,"extends Node2D\n"+Element+Text+'const Model = preload("M\\u006fdel.gd")\nvar model: Model = Model.new()\nfunc build_view() -> Element:\n\tself.model = Model.new()\n\treturn <Text text={self.model.title} />\n')
	var typed := build()
	check(typed.ok and FileAccess.get_file_as_string(generated_host).contains(hydration),"escaped import resolves a typed data shape")
	compare(typed,"typed data seed")
	write(model,shape.trim_prefix("@bindable\n"))
	var ordinary := build()
	check(ordinary.ok and ordinary.work.compiled>=2 and ordinary.work.import_cutoffs==0
		and not FileAccess.get_file_as_string(generated_host).contains(hydration),
		"removing the imported data shape invalidates the consumer hydration")
	compare(ordinary,"ordinary imported model")
	write(model,shape.replace("initial","repaired"))
	var restored := build()
	check(restored.ok and restored.work.compiled>=2
		and FileAccess.get_file_as_string(generated_host).contains(hydration),"repair restores imported hydration")
	compare(restored,"repaired imported data")
	print("HOT01_INCREMENTAL_ASSERTIONS ",checks," failed=",failed)
	if not failed: print("HOT01_INCREMENTAL_OK")
	quit(1 if failed else 0)
