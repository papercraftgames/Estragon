extends SceneTree
const Compiler = preload("res://addons/estragon/compiler/compiler.gd")
var failures := 0
var checks := 0
var sequence := 0
const HEADER := 'extends Node2D\nconst Element=preload("res://addons/estragon/runtime/composition/element.gd")\nconst Text=preload("res://addons/estragon/runtime/node/text.gd")\nconst Box=preload("res://addons/estragon/runtime/node/box.gd")\n'
func check(value: bool,label: String):
	checks += 1
	print("CORE01_FRONTEND ",label,": ",value)
	if not value: failures += 1
func compile(body: String):
	sequence += 1
	return Compiler.compile(HEADER+body,"res://Probe.gogo","res://generated/Probe%d.gd" % sequence)
func native(result) -> bool:
	if not result.ok: return false
	var script := GDScript.new()
	script.resource_path="res://generated/Probe%d.gd" % sequence
	script.source_code=result.code
	return script.reload()==OK
func _initialize():
	component_id_checks()
	var body := '@bindable var caption: String="Flynn"\nfunc label(value: String)->String:return value.to_upper()\nfunc badge()->Element:\n\tvar local := label(self.caption)\n\treturn <Text text={local} />\nfunc build_view()->Element:return <Box>{badge()}{badge()}</Box>\n'
	var result = compile(body)
	check(result.ok and native(result),"native typed calls, inferred locals and GGX helper lowering")
	if result.ok:
		check(result.code.contains('"reactive": ["badge", "build_view"]') and result.code.contains('"ordinary": ["label"]'),"actual authored GGX classifies reactive functions; ordinary function stays opaque")
		check(result.code.count('.call_at(')>=3 and result.code.contains(' as String)'),"distinct sourced invocation sites and preserved return inference")
		var again = Compiler.compile(HEADER+body,"res://Probe.gogo","res://generated/Probe%d.gd" % sequence)
		check(again.code==result.code and again.source_map.serialize()==result.source_map.serialize(),"deterministic sourced call lowering")
		var generated_index: int = result.code.find('.call_at(')
		var position = preload("res://addons/estragon/compiler/source.gd").new(result.code).position(generated_index)
		var mapped = result.source_map.original_position(position.line,position.column)
		check(mapped!=null and mapped.line==8,"generated call maps to authored call expression")
	result = compile('const Ordinary=preload("res://app/ordinary.gd")\nvar ordinary=Ordinary.new()\nfunc build_view()->Element:\n\tvar label := ordinary.label("typed")\n\treturn <Text text={label} />\n')
	check(result.ok and native(result) and result.code.contains(' as String)'),"imported ordinary .gd call retains native inferred return type")
	result = compile('const Ordinary=preload("res://app/ordinary.gd")\nvar ordinary=Ordinary.new()\nfunc build_view()->Element:return <Text text={ordinary.map("custom map")} />\n')
	check(result.ok and native(result) and result.code.contains(".method_at("),"ordinary imported map method is memoized; native traversal spelling is not a global exemption")
	result = compile('var bag: Dictionary={}\nfunc row(value: int)->Element:return <Text key={value} text={str(value)} />\nfunc build_view()->Element:\n\tvar list: Array=[]\n\tfor i in range(2): list.append(row(i))\n\treturn <Box>{list}</Box>\n')
	check(result.ok and native(result),"ordinary loops, void native calls and keyed descriptions compile")
	result = compile('func decorate(value: Element)->Element:return value\nfunc build_view()->Element:return decorate(<Text text="nested call" />)\n')
	check(result.ok and native(result),"native calls can contain GGX expression arguments")
	result = compile('static func badge(value: String)->Element:return <Text text={value} />\nfunc build_view()->Element:return badge("static")\n')
	check(result.ok and native(result) and result.code.contains('"badge"'),"static GGX helper classification uses authored body")
	result = compile('func no_markup()->Element:return Element.new(Text)\nfunc build_view()->Element:return <Box>{no_markup()}</Box>\n')
	check(result.ok and native(result) and result.code.contains('"reactive": ["build_view"]'),"manual Element construction is an ordinary function")
	result = compile('func event()->void:pass\nfunc build_view()->Element:return <Node2D ready={event} />\n')
	check(result.ok and native(result) and not result.code.contains('.call_at('),"handler references are not invocations")
	result = compile('func helper()->String:return "literal helper()"\nfunc build_view()->Element:\n\t# helper() is a comment\n\treturn <Text text="helper()" />\n')
	check(result.ok and native(result) and not result.code.contains('.call_at('),"strings and comments do not acquire calls")
	print("CORE01_EXPECTED_SEMANTIC_BEGIN")
	result = compile('func helper(value: String)->String:return value\nfunc build_view()->Element:return <Text text={helper(42)} />\n')
	check(result.ok and not native(result),"native proof preserves invalid argument rejection")
	print("CORE01_EXPECTED_SEMANTIC_END")
	result = compile('const _GOGO_RENDER_FUNCTIONS=[]\nfunc build_view()->Element:return <Text />\n')
	check(not result.ok and result.diagnostics[0].message.contains("Reserved"),"hygienic render metadata collision rejects")
	print("CORE01_FRONTEND_ASSERTIONS ",checks," failures=",failures)
	if failures==0: print("CORE01_FRONTEND_OK")
	quit(0 if failures==0 else 1)

func component_id_checks():
	var result = compile('func unused()->Element:return <Node id="future_node" />\nfunc build_view()->Element:\n\tvar local=func(): return <Node2D id="nested_node" />\n\treturn <Box id="body_node">{local()}</Box>\nfunc forward()->Node:return self.future_node\n')
	check(result.ok and native(result),"CORE03 forward native/Script typed IDs across unused helpers and closures")
	if result.ok:
		check(result.code.contains('var future_node: Node = null') and result.code.contains('var nested_node: Node2D = null') and result.code.contains('var body_node: Box = null'),"CORE03 hoisted useful nullable native and Script types")
		check(result.code.contains('signal render_complete') and result.code.contains('.declaration_owner = weakref(') and not result.code.contains('"id":'),"CORE03 reserved ID is provenance, never a native property")
		var index: int = result.code.find('var future_node:')
		var at=preload("res://addons/estragon/compiler/source.gd").new(result.code).position(index)
		var mapped=result.source_map.original_position(at.line,at.column)
		check(mapped!=null and mapped.line==HEADER.count("\n")+1,"CORE03 hoisted declaration maps to authored ID")
	result = compile('func build_view()->Element:return <Node />\n')
	check(result.ok and native(result) and result.code.contains('signal render_complete'),"CORE03 no-ID composition has native completion signal")
	for markup in ['<Node id />','<Node id={"valid"} />','<Node id={42} />','<Node id="" />','<Node id="two words" />','<Node id="if" />','<Node id="int" />','<Node id="name" />','<Node id="render_complete" />','<Node id="same" id="other" />','<Node><Node id="same" /><Node id="same" /></Node>']:
		result = compile('func build_view()->Element:return '+markup+'\n')
		check(not result.ok and not result.diagnostics.is_empty() and result.diagnostics[0].span.start.line==HEADER.count("\n")+1,"CORE03 authored invalid/duplicate/reserved declaration "+markup)
	for declaration in ['var taken: Node','const taken=42','func taken():pass','signal taken','const taken=preload("res://addons/estragon/runtime/node/box.gd")']:
		result = compile(declaration+'\nfunc build_view()->Element:return <Node id="taken" />\n')
		check(not result.ok and result.diagnostics[0].message.contains('conflict'),"CORE03 class declaration conflict "+declaration)
	for body in [
		'signal cube_changed\nfunc build_view()->Element:return <Node id="cube" />\n',
		'@bindable var cube: int=0\nfunc build_view()->Element:return <Node id="cube_changed" />\n',
		'func build_view()->Element:return <Node><Node id="cube" /><Node id="cube_changed" /></Node>\n',
		'func build_view()->Element:return <Node><Node id="cube_changed" /><Node id="cube" /></Node>\n',
	]:
		result = compile(body)
		check(not result.ok and result.diagnostics[0].message.contains("conflict"),"CORE03 generated ID signal reserves its spelling in either declaration order")
	var project=preload("res://addons/estragon/compiler/project_sources.gd").new()
	project.exact_snapshot = true

	var base_path := "res://BaseIds.gogo"
	project.overrides[base_path] = HEADER+'func build_view()->Element:return <Node id="inherited_node" />\n'
	var derived := 'extends "BaseIds.gd"\nvar inherited_node_changed: int=0\n'
	result = Compiler.compile(derived,"res://DerivedIds.gogo","res://generated/DerivedIds.gd",project)
	check(not result.ok and result.diagnostics[0].message.contains("inherited GGX ID signal"),"CORE03 inherited generated name conflict is a compiler diagnostic")
	var analysis=preload("res://addons/estragon/compiler/component_ids.gd").source_index(derived,"res://DerivedIds.gogo",project)
	check(not analysis.diagnostics.is_empty() and analysis.diagnostics[0].message.contains("inherited GGX ID signal"),"CORE03 source-only index applies the inherited name contract")
	result = compile('static func make()->Element:return <Node id="static_node" />\nfunc build_view()->Element:return <Node />\n')
	check(not result.ok and result.diagnostics[0].message.contains('instance'),"CORE03 static owner is diagnosed before native emission")
	result = compile('signal render_complete\nfunc build_view()->Element:return <Node />\n')
	check(not result.ok and result.diagnostics[0].message.contains('render_complete'),"CORE03 generated native signal collision diagnosed")
	result = compile('func make()->Element:return <Node id="_under_score" />\nfunc build_view()->Element:\n\tvar values: Array=[1,2]\n\treturn <Node>{values.map(func(_n): return make())}</Node>\n')
	for diagnostic in result.diagnostics: print(diagnostic.format())
	check(result.ok and native(result),"CORE03 repeated same declaration site and underscore ID compile")
	result = compile('const Actual=preload("res://app/native_id.gd")\nfunc build_view()->Element:return <Actual {...{"id":"native-before"}} id="native_node" />\n')
	check(result.ok and native(result) and result.code.contains('var native_node: Actual = null') and result.code.contains('.expand('),"CORE03 independent typed native property spread and explicit declaration")
	result = compile('const Actual=preload("res://app/native_id.gd")\nfunc build_view()->Element:return <Actual id={"native value"} />\n')
	check(not result.ok and result.diagnostics[0].message.contains('{...{"id": value}}'),"CORE03 native id collision gives concrete spread escape")
	result = Compiler.compile('extends RefCounted\n@bindable var value: String="ok"\n',"res://Data.gogo","res://generated/Data.gd")
	check(result.ok and native(result),"CORE03 declaration pass preserves code-only bindable data")
	var completion=load("res://addons/estragon/editor/completion.gd").new()
	var lexical=preload("res://addons/estragon/editor/lexical_context.gd").new()
	var authored=HEADER+'const Actual=preload("res://app/native_id.gd")\nfunc build_view()->Element:return <Actual id="live_node" />\nfunc imperative():\n\tself.live_node.\n'
	var lines=authored.split("\n")
	var row=lines.size()-2
	var options=completion.candidates(authored,"res://Probe.gogo",lexical,row,lines[row].length())
	check(options.any(func(item): return item.insert=="id") and options.any(func(item): return item.insert=="queue_free()"),"CORE03 live source-only typed Script ID property/native method completion before build")
	var location=completion.definition_location(authored,"res://Probe.gogo","live_node",row)
	check(not location.is_empty() and location.row==HEADER.count("\n")+1,"CORE03 symbol lookup targets authored ID declaration")
	var signal_location=completion.definition_location(authored,"res://Probe.gogo","live_node_changed",row)
	check(signal_location==location,"CORE03 generated signal lookup targets the same authored declaration")
	var signal_source=authored.replace("self.live_node.","self.live_node_ch")
	lines=signal_source.split("\n")
	options=completion.candidates(signal_source,"res://Probe.gogo",lexical,row,lines[row].length())
	check(options.any(func(item): return item.insert=="live_node_changed"),"CORE03 source-only completion offers the observation signal")
	var exact: String = HEADER+'var other: int=0\nfunc build_view()->Element:return <Node id="cube" />\nfunc read()->int:return self.other\n'
	var query=preload("res://addons/estragon/compiler/source_queries.gd").new()
	query.update("ids",{"res://RenameIds.gogo":{"text":exact,"revision":"ids"}}, "res://", true)
	var rename: Dictionary = query.prepare_rename("ids","res://RenameIds.gogo",HEADER.count("\n"),4,"cube_changed")
	check(rename.status=="collision","CORE03 source rename cannot introduce a generated ID signal spelling")
	var live_a=Compiler.compile(exact,"res://RenameIds.gogo","res://generated/RenameIds.gd",null,true)
	var live_b=Compiler.compile(exact.replace('id="cube"','id="other_cube"'),"res://RenameIds.gogo","res://generated/RenameIds.gd",null,true)
	check(live_a.ok and live_b.ok and live_a.live.contract!=live_b.live.contract,"CORE03 changing a generated ID signal changes the Live View shell contract")

	authored=HEADER+'const Actual=preload("res://app/native_id.gd")\nfunc build_view()->Element:return <Actual id'
	lines=authored.split("\n")
	row=lines.size()-1
	options=completion.candidates(authored,"res://Probe.gogo",lexical,row,lines[row].length())
	check(options.any(func(item): return item.text.contains("Declare component variable")) and options.any(func(item): return item.text.contains("native property via spread") and item.insert=='{...{"id": ""}}' and item.select_start>=0),"CORE03 reserved ID/native spread completion immediately distinguished")
	result = compile('func build_view()->Element:return <Node id="café_node" />\n')
	check(result.ok and native(result),"CORE03 supported native Unicode identifier grammar")
	result = compile('layout const <NamedLayout><NamedZone /></NamedLayout>\nfunc build_view()->Element:return <NamedLayout id="grid_host"><NamedZone id="zone_host" /></NamedLayout>\n')
	check(result.ok and native(result) and not result.code.contains('var grid_host: Variant') and not result.code.contains('var zone_host: Node '),"CORE03 preset IDs retain actual resolved Script types")
	result = compile('const Leaf=preload("res://app/generated/Leaf.gd")\nfunc build_view()->Element:return <Leaf id="child_host" />\n')
	check(result.ok and native(result) and result.code.contains('var child_host: _GogoProject_'),"CORE03 project Gogo ID uses hygienic actual typed component import")
	for body in ['static var taken: int=0\nfunc build_view()->Element:return <Node id="taken" />\n','@bindable var taken: int=0\nfunc build_view()->Element:return <Node id="taken_changed" />\n','const _GOGO_COMPONENT_IDS_fake={}\nfunc build_view()->Element:return <Node />\n','class Inner:\n\tfunc make():return <Node id="inside" />\nfunc build_view()->Element:return <Node />\n']:
		result = compile(body)
		check(not result.ok and not result.diagnostics.is_empty(),"CORE03 static/generated/native declaration conflict or unsupported inner scope")
	result = compile('layout const <NamedLayout><NamedZone /></NamedLayout>\nfunc build_view()->Element:return <Node id="NamedLayout" />\n')
	check(not result.ok and result.diagnostics[0].message.contains('conflict'),"CORE03 class-level preset cannot be overwritten by ID")

	result = compile('func build_view()->Element:return <Node id="PROCESS_MODE_DISABLED" />\n')
	check(not result.ok and result.diagnostics[0].message.contains('conflict'),"CORE03 inherited native integer constants cannot be shadowed by IDs")
	authored=HEADER+'const Actual=preload("res://app/native_id.gd")\nfunc build_view()->Element:return <Actual id'
	lines=authored.split("\n")
	row=lines.size()-1
	check(completion.call_hint(authored,"res://Probe.gogo",lexical,row,lines[row].length()).contains('{...{"id": value}}'),"CORE03 native collision immediately explains the spread escape in supported CodeEdit hint")
	authored=HEADER+'func build_view()->Element:return <Node id="café_node" />\nfunc use_name():\n\tself.café'
	lines=authored.split("\n")
	row=lines.size()-1
	options=completion.candidates(authored,"res://Probe.gogo",lexical,row,lines[row].length())
	check(options.any(func(item):return item.insert=="café_node"),"CORE03 fully typed Unicode ID prefix uses the shared native lexer in completion")
