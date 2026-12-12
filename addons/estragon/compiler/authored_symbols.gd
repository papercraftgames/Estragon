@tool
extends RefCounted
## Authored declaration and use sites over the compiler's parser and lexical scopes.
const Parser = preload("parser.gd")
const Lexer = preload("lexer.gd")
const Model = preload("model.gd")
const Source = preload("source.gd")
const Layouts = preload("layouts.gd")
const Bindable = preload("bindable.gd")

var file: Source
var module: Model.Module
var lexical: Layouts
var declarations: Dictionary = {}
var names: Dictionary = {}
var class_scopes := {0: true}
var bases: Dictionary = {}
var components: Array = []
var uses: Array = []
var native_syntax: Array = []
var unsupported: Array = []
var opaque_scopes: Array = []
var statements: PackedInt32Array
var global_name := ""
var valid := false

func _init(path: String, text: String, output: String) -> void:
	file = Source.new(text,path,output)
	file.native_tokens = {}
	var parser := Parser.new(file)
	parser.collect_statements = true
	module = parser.parse()
	if module == null: return
	statements = parser.statement_starts
	lexical = Layouts.new(file)
	lexical.module = module
	lexical._index()
	_declarations()
	_collect_components(module.parts)
	_collect_uses(parser.lexer.tokens)
	var bindable := Bindable.new(file)
	bindable.apply(module)
	for part in module.parts:
		if part is Model.Bindable and declarations.has(part.name_span.start.index):
			var declaration: Dictionary = declarations[part.name_span.start.index]
			declaration.kind = "bindable"
			declaration.generated_signal = part.signal_name
			declaration.data_shape = module.data_shape
	valid = file.diagnostics.is_empty()

func _declarations() -> void:
	var tokens := lexical.tokens
	for index in range(tokens.size()-1):
		var token: Model.Token = tokens[index]
		if token.text=="class" and tokens[index+1].kind=="identifier":
			var body := _body_scope(token.span.start.index)
			if body>=0: class_scopes[body] = true
		elif token.text=="extends":
			var scope := lexical._scope(token.span.start.index)
			if scope==0: bases[0] = tokens[index+1]
		elif token.text=="class_name" and token.span.start.column==1:
			global_name = tokens[index+1].text
			_declare({"span":tokens[index+1].span,"name":global_name,"scope":0,"kind":"class_name"},index+1)
	for symbol in lexical.symbols:
		var offset: int = symbol.span.start.index
		var index := _token_index(offset)
		if index<0: continue
		_declare(symbol,index)
		if symbol.kind in ["var","func"]:
			var declaration: Dictionary = declarations[offset]
			var previous := index-2
			while previous>=1:
				if tokens[previous-1].text=="@" and (tokens[previous].text.begins_with("export") or tokens[previous].text=="rpc"):
					declaration.external_contract = true
					break
				if tokens[previous].text in ["var","func","const","signal","class"] or tokens[previous].span.start.line+2<symbol.span.start.line: break
				previous -= 1
		if symbol.kind=="class":
			var declaration: Dictionary = declarations[offset]
			declaration.body = _body_scope(tokens[index-1].span.start.index)
			if index+2<tokens.size() and tokens[index+1].text=="extends": bases[declaration.body] = tokens[index+2]

func _token_index(offset: int) -> int:
	var low := 0
	var high := lexical.tokens.size()
	while low<high:
		var middle := (low+high)>>1
		if lexical.tokens[middle].span.start.index<offset: low = middle+1
		else: high = middle
	return low if low<lexical.tokens.size() and lexical.tokens[low].span.start.index==offset else -1

func _body_scope(offset: int) -> int:
	var parent: int = lexical._scope(offset)
	for index in range(1,lexical.scopes.size()):
		var scope: Dictionary = lexical.scopes[index]
		if scope.parent==parent and scope.start>offset:
			if file.position(scope.start).line==file.position(offset).line+1: return index
			# Blank lines and comments do not have anchors. A later block belongs
			# to this header only when no intervening native statement starts.
			var start := file.position(offset).line
			for token in lexical.tokens:
				if token.span.start.index>=scope.start: return index
				if token.span.start.line>start and lexical._scope(token.span.start.index)==parent: return -1
			return -1
	return -1

func _declare(symbol: Dictionary, index: int) -> void:
	var item := symbol.duplicate()
	var tokens := lexical.tokens
	item.path = file.name
	item.id = "%s@%d" % [file.name,symbol.span.start.index]
	item.member = class_scopes.has(item.scope)
	item.type = ""
	item.type_at = -1
	item.visible = lexical.scopes[item.scope].start
	if index+2<tokens.size() and symbol.kind in ["var","const","parameter"] and tokens[index+1].text==":" and tokens[index+2].kind=="identifier" and (index+3>=tokens.size() or tokens[index+3].text not in [".","["]):
		item.type = tokens[index+2].text
		item.type_at = tokens[index+2].span.start.index
	if not item.member and symbol.kind not in ["parameter","for"]:
		var next := statements.bsearch(symbol.span.end.index)
		item.visible = statements[next] if next<statements.size() else file.text.length()
	if symbol.kind=="for":
		item.scope = _body_scope(tokens[index-1].span.start.index)
		if item.scope<0: return
		item.member = false
		item.visible = lexical.scopes[item.scope].start
	declarations[item.span.start.index] = item
	if not names.has(item.name): names[item.name] = []
	names[item.name].append(item)

func own(name: String, scope: int, offset: int) -> Array:
	var candidates: Array = []
	for declaration in names.get(name,[]):
		if declaration.scope==scope and declaration.visible<=offset and not opaque(declaration.span.start.index):
			candidates.append(declaration)
	return candidates

func initializing(name: String, scope: int, offset: int) -> bool:
	for declaration in names.get(name,[]):
		if declaration.scope==scope and offset>=declaration.span.end.index and offset<declaration.visible:
			return true
	return false

func owner(offset: int) -> int:
	var scope: int = lexical._scope(offset)
	while not class_scopes.has(scope): scope = lexical.scopes[scope].parent
	return scope

func _collect_components(parts: Array) -> void:
	for part in parts:
		if part is Model.Layout:
			unsupported.append({"reason":"layout_preset","span":part.span})
		elif part is Model.Component:
			components.append(part)
			for attribute in part.attributes:
				if attribute.value is Model.GdExpression: _collect_components(attribute.value.parts)
			_collect_components(part.children)
		elif part is Model.GdExpression:
			_collect_components(part.parts)

func _collect_uses(tokens: Array) -> void:
	var items: Array = []
	for token in tokens:
		if token.kind not in ["whitespace","comment","continuation"]: items.append(token)
	native_syntax = items
	for index in range(items.size()):
		var token: Model.Token = items[index]
		var prior: String = items[index-1].text if index>0 else ""
		var before: String = items[index-2].text if index>1 else ""
		var next: String = items[index+1].text if index+1<items.size() else ""
		if token.kind=="identifier" and (token.text in ["match","enum"] or token.text=="func" and next=="(" or token.text=="set" and next=="(" and index>0 and items[index-1].kind=="newline") or token.kind=="operator" and token.text==";":
			_opaque(token)
		if token.kind=="string":
			continue
		if token.kind=="delimiter" and token.text=="[" and index>0 and (items[index-1].kind=="identifier" or prior in [")","]"]):
			if prior not in Lexer.KEYWORDS and prior not in ["Array","Dictionary"]:
				var index_use := {"token":token,"kind":"index","receiver":prior}
				if index+2<items.size() and items[index+1].kind=="string" and items[index+2].text=="]":
					index_use.literal = items[index+1].text
				uses.append(index_use)
		var reflect_accessor := token.text in ["get","set"] and next=="("
		if token.kind!="identifier" or token.text in Lexer.KEYWORDS and not reflect_accessor or declarations.has(token.span.start.index): continue
		if prior in ["@","$"] or prior=="%" and _unique_path(items,index-1): continue
		var site := {"token":token,"kind":"code","receiver":"","chained":false,"next":next}
		if next=="(" and index+3<items.size() and items[index+2].kind=="string" and items[index+3].text in [")",","]:
			site.first_string = items[index+2].text
		if next=="=" and prior in ["{",","]:
			site.kind = "opaque_key"
		if prior==".":
			site.kind = "member"
			site.receiver = before
			site.chained = index>2 and (items[index-3].text in [".","$"] or items[index-3].text=="%" and _unique_path(items,index-3) or items[index-2].kind!="identifier")
			if index>=4 and before==")" and items[index-3].text=="(" and items[index-4].kind=="identifier" and (index==4 or items[index-5].text!="."):
				site.zero_arg_receiver = items[index-4]
		uses.append(site)

func _unique_path(tokens: Array, percent: int) -> bool:
	if percent==0: return true
	var before: Model.Token = tokens[percent-1]
	if before.text in [")","]","}"] or before.kind in ["string","number"]: return false
	return before.kind!="identifier" or before.text in Lexer.KEYWORDS and before.text not in ["self","true","false","null"]

func _opaque(token: Model.Token) -> void:
	var start := file.line_start(token.span.start.line)
	var end := file.line_start(token.span.start.line+1)
	var scope := _body_scope(token.span.start.index)
	if scope>=0: end = lexical.scopes[scope].end
	var span := file.span(start,end)
	opaque_scopes.append(span)
	unsupported.append({"reason":"unsupported_scope","span":token.span})

func opaque(offset: int) -> bool:
	for span in opaque_scopes:
		if offset>=span.start.index and offset<span.end.index: return true
	return false
