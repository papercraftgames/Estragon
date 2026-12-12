extends SceneTree
const Completion = preload("res://addons/estragon/editor/completion.gd")
const Context = preload("res://addons/estragon/editor/lexical_context.gd")
var checks := 0
var failed := false
var model := Completion.new()
const SOURCE := "res://app/Screens/Home.gogo"
func check(ok: bool, label: String) -> void:
	checks += 1
	print("E10_CHECK ",label,": ",ok)
	if not ok: failed = true
func options(text: String) -> Array:
	var at := text.find("§")
	var before := text.left(at)
	var rows := before.split("\n")
	return model.candidates(text.replace("§",""),SOURCE,Context.new(),rows.size()-1,rows[-1].length())
func has(text: String, name: String) -> bool:
	return options(text).any(func(item): return item.text==name or item.text.begins_with(name+" —"))
func hint(text: String) -> String:
	var at := text.find("§")
	var rows := text.left(at).split("\n")
	return model.call_hint(text.replace("§",""),SOURCE,Context.new(),rows.size()-1,rows[-1].length())
func _initialize() -> void:
	for base in ["Node2D","Node3D"]:
		var header: String = "extends "+base+"\nfunc demo():\n\t"
		for call in ["get_tree().","self.get_tree().","(get_tree()).","get_viewport().get_tree().","get_node(\"Path\").get_tree().","get_node(str(foo(bar()))).get_tree()."]:
			check(has(header+call+"qu§","quit"),base+" static return chain "+call)
		check(has(header+"get_viewport().§","get_visible_rect"),base+" viewport native return members")
		check(has(header+"get_node(\"Path\").§","queue_free"),base+" get_node conservative Node members")
	var tree := "extends Node2D\nvar tree: SceneTree\nfunc demo(local: Node):\n\t"
	check(has(tree+"tree.qu§","quit") and has(tree+"local.get_tree().qu§","quit"),"typed property/argument chains")
	check(has("extends Node2D\nfunc demo():\n\tvar local: Node\n\tlocal.get_tree().qu§","quit"),"typed local method chain")
	check(has("extends Node2D\nfunc scene() -> SceneTree:\n\treturn get_tree()\nfunc demo():\n\tscene().qu§","quit"),"explicit typed source method return")
	check(has("extends Node2D\nfunc scene() -> SceneTree:\n\treturn get_tree()\nfunc demo():\n\tself.scene().qu§","quit"),"explicit self source method return")
	check(hint(tree+"get_tree().quit(§").begins_with("quit(") and hint(tree+"get_tree().quit(§").contains("void"),"chained native call signature")
	check(hint(tree+"get_node(str(foo())).get_tree().quit(§").begins_with("quit("),"nested arguments do not confuse chained hint")
	check(has(tree+"get_tree() . qu§","quit"),"whitespace between postfix tokens")
	check(has(tree+"get_node(\n\t\tstr(foo())\n\t).get_tree().qu§","quit"),"multiline balanced call arguments")
	check(has(tree+"return <Node name={get_tree().qu§","quit"),"GGX attribute expression uses native chain completion")
	for bad in ["missing().","get_tree(.","tree[0].","get_tree().missing().","get_tree().quit().","get_tree().quit."]:
		check(options(tree+bad+"§").is_empty(),"unproven receiver suppressed "+bad)
	check(options("extends Node2D\nfunc scene(): return get_tree()\nfunc demo():\n\tscene().§").is_empty(),"dynamic source return never fabricated")
	check(options("extends Node2D\nfunc a(tree: SceneTree): pass\nfunc b():\n\ttree.§").is_empty(),"typed argument from different function is out of scope")
	check(options("extends Node2D\nfunc demo(tree: Variant):\n\ttree.§").is_empty(),"explicit Variant receiver remains dynamic")
	check(options(tree+'# get_tree().§').is_empty() and options(tree+'"get_tree().§').is_empty(),"comment/string suppression")
	check(has(tree+"get_node(\"paren ) and .\").get_tree().qu§","quit"),"strings in arguments stay opaque")
	check(has(tree+"((get_tree())).qu§","quit"),"nested grouped receiver")
	check(has(tree+"get_tree().root.get_tree().qu§","quit"),"native returned property chain")
	check(options("extends Node2D\nfunc demo():\n\ttree.§\n\tvar tree: SceneTree\n").is_empty(),"later local declaration does not leak into earlier scope")
	check(has("extends Node2D\nfunc demo():\n\tif true:\n\t\tvar tree: SceneTree\n\t\ttree.qu§","quit"),"typed local resolves inside its indentation block")
	check(options("extends Node2D\nfunc demo():\n\tif true:\n\t\tvar tree: SceneTree\n\ttree.§").is_empty(),"exited block local does not leak into parent scope")
	check(options("extends Node2D\nfunc demo():\n\tif true:\n\t\tvar tree: SceneTree\n\tif false:\n\t\ttree.§").is_empty(),"sibling block local does not leak into another block")
	check(options("extends Node2D\nfunc demo():\n\tvar tree: SceneTree.Unresolved\n\ttree.§").is_empty(),"unresolved qualified type does not fabricate outer-class members")
	check(options(tree+"get_tree()"+".get_tree()".repeat(40)+".§").is_empty(),"chain recursion bounded")
	check(options(tree+"get_node("+" ".repeat(4200)+").§").is_empty(),"receiver scan budget bounded")
	check(has("extends Node2D\nfunc demo():\n\treturn <Nod§","Node2D"),"GGX tag completion remains available")
	var calls := options(tree+"get_tree().qu§")
	check(calls.any(func(item): return item.text=="quit" and item.insert=="quit()" and item.kind==CodeEdit.KIND_FUNCTION and item.hint.begins_with("quit(")) and calls.all(func(item): return item.text.begins_with("qu")),"filtered callable invocation and native signature")
	check(options(tree+"get_tree().qu§()").any(func(item): return item.text=="quit" and item.insert=="quit"),"existing invocation parenthesis not duplicated")
	check(options(tree+'return <Node tree_exited={self.get_tree().qu§').any(func(item): return item.text=="quit" and item.insert=="quit"),"signal attribute completion preserves Callable reference rather than invoking it")
	check(has('extends Node2D\nconst SceneTree = Node2D\nfunc demo():\n\tget_tree().qu§',"quit"),"native return identity is not redirected by a same-named source alias")
	var helper := "res://app/ChainHelper.gd"
	DirAccess.make_dir_recursive_absolute(helper.get_base_dir())
	var file := FileAccess.open(helper,FileAccess.WRITE)
	file.store_string("extends RefCounted\nfunc scene() -> SceneTree:\n\treturn null\n")
	file.close()
	var imported := 'extends Node2D\nconst Helper = preload("../../ChainHelper.gd")\nvar helper: Helper\nfunc demo():\n\thelper.scene().qu§'
	check(has(imported,"quit") and not ResourceLoader.has_cached(helper),"source typed method metadata never loads authored Script")
	model.sources[helper] = "extends RefCounted\nfunc scene() -> Viewport:\n\treturn null\n"
	check(has(imported.replace(".qu§",".§"),"get_visible_rect") and not has(imported,"quit"),"unsaved dependency return type overrides saved metadata")
	inferred_receivers(helper)
	print("E10_ASSERTIONS ",checks," failed=",failed)
	if not failed: print("E10_CHAIN_OK")
	quit(1 if failed else 0)

func inferred_receivers(helper: String) -> void:
	var start := "extends Node2D\nfunc build_view():\n\t"
	var material := "var box_material := StandardMaterial3D.new()\n\tbox_material.albedo_color = Color.RED\n\tbox_material.§"
	var candidates := options(start+material)
	for member in ["albedo_color","roughness","metallic","changed","get_rid"]:
		check(candidates.any(func(item): return item.text == member),"inferred native Resource offers "+member)
	for declaration in ["var box_material = StandardMaterial3D.new()", "var box_material: StandardMaterial3D = StandardMaterial3D.new()"]:
		check(has(start+declaration+"\n\tbox_material.§","albedo_color"),"inferred and explicit declaration parity "+declaration)
	check(has(start+material.replace("StandardMaterial3D.new()","BoxMesh.new()"),"size") and not has(start+material.replace("StandardMaterial3D.new()","BoxMesh.new()"),"albedo_color"),"changed initializer invalidates receiver type")
	check(has(start+"var view := get_viewport()\n\tvar copy := view\n\tcopy.§","get_visible_rect"),"native return and prior local reference")
	check(has("extends Node2D\nvar color := StandardMaterial3D.new()\nfunc demo():\n\tself.color.§","metallic"),"class-scope initializer through self")
	check(has("extends Node2D\nconst Native = StandardMaterial3D\nfunc demo():\n\tvar color := Native.new()\n\tcolor.§","metallic"),"native class constant alias")
	check(has(start+"const Native := StandardMaterial3D\n\tvar color := Native.new()\n\tcolor.§","metallic"),"local native class constant alias")
	check(has(start+"var timer := Timer.new()\n\ttimer.§","timeout") and has(start+"var custom := RefCounted.new()\n\tcustom.§","reference"),"ordinary constructible Node and RefCounted classes")
	model.sources[helper] = "extends RefCounted\nfunc _init(input: int) -> void: pass\nvar answer := StandardMaterial3D.new()\nfunc result() -> StandardMaterial3D: return answer\n"
	var alias := 'extends Node2D\nconst Helper := preload("../../ChainHelper.gd")\nfunc demo():\n\t'
	check(has(alias+"var receiver := Helper.new(1)\n\tvar color := receiver.result()\n\tcolor.§","roughness") and not ResourceLoader.has_cached(helper),"script alias and typed method initializer stay source-only")
	check(has(alias+"var receiver := Helper.new(1)\n\treceiver.answer.§","roughness"),"inferred field on a source Script receiver")
	check(options(alias+"var receiver := Helper.new()\n\treceiver.§").is_empty(),"required Script constructor argument")
	model.sources["res://app/Derived.gd"] = 'extends "ChainHelper.gd"\nfunc _init() -> void: super(1)\n'
	check(has(alias.replace("ChainHelper","Derived")+"var receiver := Helper.new()\n\treceiver.§","answer"),"nearest Script constructor supplies the signature")
	check(options(alias+"var Helper: Variant\n\tvar value := Helper.new(1)\n\tvalue.§").is_empty(),"local shadow hides script alias")
	check(has(start+"const Helper = preload(\"../../ChainHelper.gd\")\n\tvar value := Helper.new(1)\n\tvalue.§","answer"),"function-local preload alias")
	model.sources["res://app/Mat.tres"] = '[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\n'
	check(has(start+'const MATERIAL = preload("../../Mat.tres")\n\tMATERIAL.§',"roughness") and not ResourceLoader.has_cached("res://app/Mat.tres"),"valid Resource constant is inferred from available text without executing preload")
	var branches := start+"var value := StandardMaterial3D.new()\n\tif true:\n\t\tvar value := BoxMesh.new()\n\t\t"
	check(has(branches+"value.§","size") and not has(branches+"value.§","albedo_color"),"inner scope shadows outer receiver")
	check(has(branches+"pass\n\telse:\n\t\tvalue.§","albedo_color"),"sibling branch sees outer receiver")
	check(has(branches+"pass\n\tvalue.§","albedo_color"),"leaving inner scope restores outer receiver")
	check(has(start+"var value := StandardMaterial3D.new()\n\tvalue.§\n\tif true:\n\t\tvar value := BoxMesh.new()","metallic"),"later declaration preserves earlier lexical binding")
	check(has(start+"var value := StandardMaterial3D.new()\n\treturn <MeshInstance3D material_override={value.§","albedo_color"),"inferred local receiver in GGX expression")
	check(has("extends Node2D\nfunc demo(): var value := StandardMaterial3D.new(); value.§","metallic"),"single-line function scope")
	var lambda := alias+"var use := func(Helper):\n\t\tvar value := Helper.new(1)\n\t\t"
	check(options(lambda+"value.§").is_empty(),"lambda argument shadows class alias")
	check(has(lambda+"pass\n\tvar value := Helper.new(1)\n\tvalue.§","answer"),"lambda argument cannot escape its body")
	check(options(start+"const value: StandardMaterial3D = StandardMaterial3D.new()\n\tvalue.§").is_empty(),"typed constant cannot use runtime Object.new")
	for body in ["var value := BaseMaterial3D.new()", "const value := StandardMaterial3D.new()", "var value := unknown()", "var value: Variant = StandardMaterial3D.new()", "var value = StandardMaterial3D.new()\n\tvalue = unknown()", "var value := Vector3.ZERO if true else StandardMaterial3D.new()", "var value := later\n\tvar later := StandardMaterial3D.new()"]:
		check(options(start+body+"\n\tvalue.§").is_empty(),"unproven receiver stays unknown "+body)
	check(has(start+"var value: Material = StandardMaterial3D.new()\n\tvalue.§","get_rid") and not has(start+"var value: Material = StandardMaterial3D.new()\n\tvalue.§","roughness"),"explicit base type remains authoritative")
