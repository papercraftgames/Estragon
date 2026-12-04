@tool
extends RefCounted
## Derive named refresh boundaries from emitted native code. The emitter marks
## GGX operands and factories, so ordinary GDScript remains part of the ABI.
const Source = preload("source.gd")
const Lexer = preload("lexer.gd")

static func tokens(text: String) -> Array:
	var lexer := Lexer.new(Source.new(text))
	var result := []
	var cursor := 0
	while cursor < text.length():
		var token := lexer.next_token(cursor)
		if token == null: return []
		cursor = token.span.end.index
		if token.kind not in ["whitespace", "comment", "newline", "continuation"]: result.append(token)
	return result

static func signature(text: String) -> String:
	var words := PackedStringArray()
	var previous_line := 0
	var depth := 0
	var indents: Array[int] = [1]
	var syntax := tokens(text)
	var has_lambda := false
	for index in range(syntax.size()-1):
		if syntax[index].text=="func" and syntax[index+1].text=="(":
			has_lambda = true
			break
	for token in syntax:
		# Inside a native lambda, indentation can have meaning even when the
		# lambda itself appears inside a call or container literal.
		if (depth == 0 or has_lambda) and token.span.start.line != previous_line:
			var column: int = token.span.start.column
			while indents.size()>1 and column<indents.back(): indents.pop_back()
			if column>indents.back(): indents.append(column)
			words.append("line:" + str(indents.size()))
		words.append(token.text)
		previous_line = token.span.end.line
		if token.text in ["(", "[", "{"]: depth += 1
		if token.text in [")", "]", "}"]: depth -= 1
	return JSON.stringify(words).sha256_text()

static func describe(writer, islands: Array, factories: Array, factory_class: String, element_class: String, indentation: String) -> Dictionary:
	var code: String = writer.code
	var semantic: String = writer.semantic_code()
	var syntax := tokens(code)
	var headers := []
	var root_statements := []
	var depth := 0
	var constants := [element_class]
	for i in range(syntax.size() - 2):
		var token = syntax[i]
		var at_root: bool = depth==0 and token.span.start.column==1
		if token.text in ["(", "[", "{"]: depth += 1
		if token.text in [")", "]", "}"]: depth -= 1
		if not at_root: continue
		root_statements.append(i)
		if token.text == "const":
			if not str(syntax[i+1].text).begins_with("_GOGO_") and syntax[i+1].text != element_class:
				constants.append(syntax[i+1].text)
		if token.text in ["func", "static"]: headers.append(i)
	var methods := {}
	var masks := []
	var inserts := []
	for i in headers:
		_method(code, semantic, syntax, root_statements, i, islands, factories, methods, masks, inserts, writer.source, indentation)
	for factory in factories:
		if not factory.get("owned", false): continue
		masks.append([factory.start, factory.end, "\n"])
	masks.sort_custom(func(a, b): return a[0] < b[0])
	var shell := ""
	var cursor := 0
	for part in masks:
		if part[0] < cursor: continue
		shell += semantic.substr(cursor, part[0] - cursor) + (part[2] if part.size() == 3 else "__ggx__")
		cursor = part[1]
	shell += code.substr(cursor)
	writer.insert_generated(inserts)
	return {"contract": signature(shell), "methods": methods, "constants": constants,
		"factory": factory_class, "indent": indentation, "source": writer.source.name, "code": writer.code.sha256_text()}

static func _method(code: String, semantic: String, syntax: Array, root_statements: Array, start: int, islands: Array, factories: Array, methods: Dictionary, masks: Array, inserts: Array, source, indentation: String) -> void:
	var index := start
	var is_static: bool = syntax[index].text == "static"
	if is_static: index += 1
	if syntax[index].text != "func" or index+3 >= syntax.size() or syntax[index+2].text != "(": return
	var name: String = syntax[index+1].text
	var depth := 1
	var parameters := PackedStringArray()
	var parameter := true
	var end := index+3
	while end < syntax.size():
		var text: String = syntax[end].text
		if depth == 1 and parameter and text != ")":
			if not text.is_valid_identifier(): return
			parameters.append(text)
			parameter = false
		if depth == 1 and text == ",": parameter = true
		if text in ["(", "[", "{"]: depth += 1
		if text in [")", "]", "}"]: depth -= 1
		if depth == 0: break
		end += 1
	var return_hint := ""
	var colon := end+1
	if colon+1 >= syntax.size(): return
	if syntax[colon].text == "->":
		var type_start: int = syntax[colon+1].span.start.index
		colon += 1
		while colon < syntax.size() and syntax[colon].text != ":": colon += 1
		if colon >= syntax.size(): return
		return_hint = code.substr(type_start, syntax[colon].span.start.index-type_start).strip_edges()
	if return_hint == "void" or syntax[colon].text != ":" or colon+1 >= syntax.size(): return
	var from: int = syntax[colon].span.end.index
	var to := code.length()
	for following in root_statements:
		if following <= colon: continue
		to = syntax[following].span.start.index
		break
	var local := []
	for island in islands:
		if island.start >= from and island.end <= to: local.append(island)
	if local.is_empty(): return
	# Named method identity persists through layout edits and line movement.
	# A native inline method gets the same body under an inserted newline.
	var inline: bool = syntax[colon+1].span.start.line == syntax[colon].span.end.line
	var body := code.substr(from, to-from).strip_edges(true, false) if inline else code.substr(from, to-from)
	if inline: body = "\n" + indentation + body
	var factory_code := ""
	var semantics := semantic.substr(from,to-from)
	for factory in factories:
		if not local.any(func(island): return factory.authored >= island.authored_start and factory.authored < island.authored_end): continue
		factory_code += code.substr(factory.start, factory.end-factory.start)
		semantics += semantic.substr(factory.start,factory.end-factory.start)
		factory.owned = true
	for island in local: masks.append([island.start,island.end])
	var family: String = source.name + "::" + name
	var id := JSON.stringify(family)
	var transport := JSON.stringify(Source.relative_path(source.generated_path().get_base_dir(), (Lexer as Script).resource_path.get_base_dir().get_base_dir().path_join("runtime/composition/live_view.tres")))
	var dispatch := "\n" + indentation + "if preload(" + transport + ").has_implementation(" + id + "):"
	var arguments := PackedStringArray(parameters)
	if not is_static: arguments.insert(0, "self")
	var call := "preload(" + transport + ").invoke(" + id + ", [" + ", ".join(arguments) + "])"
	# An assignment/typed return is checked by native GDScript. Variant is valid
	# here even for typed methods, whose original body still gets validated.
	dispatch += "\n" + indentation.repeat(2) + "return " + call
	if inline: dispatch += "\n" + indentation
	inserts.append({"at":from, "skip":syntax[colon+1].span.start.index if inline else from,
		"text":dispatch, "original":source.span(local[0].authored_start)})
	methods[name] = {"id": family, "parameters":parameters, "parameter_code":code.substr(syntax[index+2].span.end.index,syntax[end].span.start.index-syntax[index+2].span.end.index), "is_static":is_static, "body":body,
		"factories":factory_code, "fingerprint":signature(semantics),
		"line":source.position(local[0].authored_start).line}
