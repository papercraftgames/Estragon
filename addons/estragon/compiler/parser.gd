@tool
extends RefCounted
## Recursive-descent component islands composed with lexically retained GDScript.
const Model = preload("model.gd")
const Source = preload("source.gd")
const Lexer = preload("lexer.gd")
const OPERANDS := ["return", "yield", "await", "if", "elif", "else", "while", "in", "and", "or", "not", "assert", "match"]
const OPEN := {"(": ")", "[": "]", "{": "}"}
var file: Source
var lexer: Lexer
var module := Model.Module.new()
var _cursor: int = 0
var _classes: Array[Dictionary] = []
var _indentation_seen: bool = false
var _island_depth: int = 0
var collect_statements := false
var statement_starts: PackedInt32Array = []

func _init(source: Source) -> void:
	file = source
	lexer = Lexer.new(source)

func parse() -> Model.Module:
	var first: int = 0
	const TRIM := "\u0009\u000a\u000b\u000c\u000d \u00a0\u1680\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u2028\u2029\u202f\u205f\u3000\ufeff"
	while first < file.text.length() and file.text[first] in TRIM: first += 1
	if first < file.text.length() and file.text[first] == "<":
		file.fail("Gogo requires a GDScript-first module",first)
		return null
	var scanned := _scan(0, false)
	module.parts.assign(scanned.parts)
	return module if file.diagnostics.is_empty() else null

func _at(value: String) -> bool:
	return file.text.substr(_cursor, value.length()) == value

func _take(value: String) -> bool:
	if not _at(value):
		file.fail("Expected " + JSON.stringify(value), _cursor)
		return false
	lexer.token("markup-punctuation", _cursor, _cursor + value.length())
	_cursor += value.length()
	return true

func _whitespace() -> bool:
	var start := _cursor
	while lexer.char_at(_cursor) in [" ", "\t", "\r", "\n"]: _cursor += 1
	if _cursor > start: lexer.token("whitespace", start, _cursor)
	return _cursor > start

func _trivia() -> void:
	_whitespace()
	while _at("<!--") and file.diagnostics.is_empty():
		var start := _cursor
		var end := file.text.find("-->", start + 4)
		if end < 0:
			file.fail("Unterminated comment", start, file.text.length())
			return
		_cursor = end + 3
		lexer.token("markup-comment", start, _cursor)
		_whitespace()

func _name() -> Model.Token:
	var start := _cursor
	if lexer.char_at(_cursor).is_empty() or not lexer.char_at(_cursor) in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_":
		file.fail("Expected component or property name", start)
		return null
	_cursor += 1
	while not lexer.char_at(_cursor).is_empty() and lexer.char_at(_cursor) in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_0123456789.:-": _cursor += 1
	return lexer.token("markup-name", start, _cursor)

func _component(depth: int) -> Model.Component:
	_trivia()
	var start := _cursor
	if depth >= 256:
		file.fail("Component nesting exceeds 256", start)
		return null
	if not _take("<"): return null
	var name_token := _name()
	if name_token == null: return null
	var node := Model.Component.new()
	node.name = name_token.text
	node.name_span = name_token.span
	while file.diagnostics.is_empty():
		var separated := _whitespace()
		if _at("/>"):
			_take("/>")
			node.span = file.span(start, _cursor)
			return node
		if _at(">"):
			_take(">")
			break
		if not separated:
			file.fail("Expected whitespace before a property, or a tag terminator", _cursor)
			return null
		if _at("{"):
			var spread := Model.Attribute.new()
			spread.kind = "spread"
			spread.name_span = file.span(_cursor,_cursor+1)
			spread.value = _expression(true)
			if spread.value==null: return null
			spread.span = spread.value.span
			node.attributes.append(spread)
			continue
		var attribute_name := _name()
		if attribute_name == null: return null
		var after_name := _cursor
		_whitespace()
		var bare := not _at("=")
		var after_equals := -1
		if not bare:
			if not _take("="): return null
			after_equals = _cursor
			_whitespace()
		else: _cursor = after_name
		var attribute := Model.Attribute.new()
		attribute.name = attribute_name.text
		attribute.name_span = attribute_name.span
		if bare:
			attribute.kind = "boolean-shorthand"
			var value := Model.Literal.new()
			value.value = true
			value.span = attribute.name_span
			attribute.value = value
		elif _at("{"):
			attribute.value = _expression()
		else:
			var quote := lexer.char_at(_cursor)
			if quote not in ['"', "'"]:
				var missing := _at("/>") or _at(">") or _at("</") or _cursor==file.text.length()
				file.fail("Expected a quoted string or {GDScript expression} property value", after_equals if missing else _cursor)
				return null
			var quote_start := _cursor
			_cursor += 1
			var value_start := _cursor
			while lexer.char_at(_cursor) != quote:
				if _cursor >= file.text.length():
					file.fail("Unterminated property value", value_start, _cursor)
					return null
				if lexer.char_at(_cursor) in ["<", "&", "\\"]:
					file.fail("Markup delimiters, entities and escapes are not supported in literal values", _cursor)
					return null
				_cursor += 1
			var value := Model.Literal.new()
			value.value = file.text.substr(value_start, _cursor - value_start)
			value.span = file.span(value_start, _cursor)
			attribute.value = value
			_cursor += 1
			lexer.token("markup-string", quote_start, _cursor)
		if attribute.value == null: return null
		attribute.span = file.span(attribute.name_span.start.index,_cursor)
		node.attributes.append(attribute)
	while not _at("</") and file.diagnostics.is_empty():
		if _cursor >= file.text.length():
			file.fail("Missing closing tag </%s>" % node.name, _cursor)
			return null
		var child: Model.SyntaxNode
		if _at("{"): child = _expression()
		elif _at("<!--"):
			_trivia()
			continue
		elif _at("<"): child = _component(depth + 1)
		else:
			var text_start := _cursor
			while _cursor<file.text.length() and not _at("<") and not _at("{"): _cursor += 1
			var literal := Model.Literal.new()
			literal.kind = "body-text"
			literal.value = file.text.substr(text_start,_cursor-text_start)
			literal.span = file.span(text_start,_cursor)
			lexer.token("markup-text",text_start,_cursor)
			child = literal
		if child == null: return null
		node.children.append(child)
	if not file.diagnostics.is_empty() or not _take("</"): return null
	var closing := _name()
	if closing == null: return null
	if closing.text != node.name:
		file.fail("Expected </%s>, found </%s>" % [node.name, closing.text], closing.span.start.index, _cursor)
		return null
	node.closing_name_span = closing.span
	_whitespace()
	if not _take(">"): return null
	node.span = file.span(start, _cursor)
	return node

func _expression(spread: bool = false) -> Model.GdExpression:
	var start := _cursor
	var opening := 1
	if spread:
		var probe := Lexer.new(file)
		var marker := start+1
		while marker<file.text.length():
			var token := probe.next_token(marker)
			if token==null: return null
			if token.kind not in ["whitespace","newline","comment","continuation"]: break
			marker = token.span.end.index
		if file.text.substr(marker,3)!="...":
			file.fail("Expected ... in GGX spread attribute",marker)
			return null
		opening = marker+3-start
	lexer.token("attribute-spread" if spread else "expression-open", start, start + opening)
	var scanned := _scan(start + opening, true)
	if not file.diagnostics.is_empty(): return null
	if not scanned.has_token:
		file.fail("Expected a GDScript expression inside braces", start, scanned.end)
		return null
	var expression := Model.GdExpression.new()
	expression.parts.assign(scanned.parts)
	_cursor = scanned.end + 1
	lexer.token("expression-close", scanned.end, _cursor)
	expression.span = file.span(start, _cursor)
	return expression

func _copy(parts: Array[Model.SyntaxNode], start: int, end: int) -> void:
	if start >= end: return
	var code := Model.Code.new()
	code.span = file.span(start, end)
	parts.append(code)

func _scan(start: int, braced: bool) -> Dictionary:
	var parts: Array[Model.SyntaxNode] = []
	var stack: Array[Dictionary] = []
	var offset := start
	var copied := start
	var operand := true
	var has_token := false
	var continuation := false
	while offset < file.text.length() and file.diagnostics.is_empty():
		var character := lexer.char_at(offset)
		if file.text.substr(offset,3)=="...":
			file.fail("Spread is only supported as {...expression} in a GGX opening attribute list",offset,offset+3)
			break
		if braced and stack.is_empty() and character == "}":
			_copy(parts, copied, offset)
			return {"parts": parts, "end": offset, "has_token": has_token}
		if character == "<" and operand and lexer.identifier_start(lexer.char_at(offset + 1)):
			_context(offset, braced, stack.is_empty())
			if not braced and stack.is_empty() and file.position(offset).column == 1:
				file.fail("Expected a GDScript expression context before component markup", offset)
				break
			if not _classes.is_empty():
				file.fail("Component expressions inside named inner classes are outside the supported hybrid subset; use an outer-class helper", offset)
				break
			_copy(parts, copied, offset)
			_cursor = offset
			_island_depth += 1
			if _island_depth > 256:
				file.fail("Hybrid expression nesting exceeds 256", offset)
				break
			var component := _component(0)
			_island_depth -= 1
			if component == null: break
			parts.append(component)
			offset = _cursor
			copied = offset
			operand = false
			has_token = true
			continue
		# Layout declarations are statements, never expression islands.
		if not braced and stack.is_empty() and character in "le" and _context(offset,false,true).first:
			var probe := Lexer.new(file)
			var first_token := probe.next_token(offset)
			if first_token!=null and first_token.text in ["layout","export"]:
				_copy(parts,copied,offset)
				_cursor = offset
				var declaration := _layout()
				if declaration==null: break
				parts.append(declaration)
				offset = _cursor
				copied = offset
				operand = true
				continue
		var token := lexer.next_token(offset)
		if token == null: break
		var from := offset
		offset = token.span.end.index
		if collect_statements and token.kind=="continuation": continuation = true
		if token.kind in ["whitespace", "comment", "continuation"]: continue
		if token.kind == "newline":
			if stack.is_empty() and not braced: operand = true
			continue
		has_token = true
		var context := _context(from, braced, stack.is_empty())
		var line: int = context.line
		var prefix: String = context.prefix
		var first_on_line: bool = context.first
		if collect_statements:
			if not braced and stack.is_empty() and first_on_line and not continuation:
				statement_starts.append(from)
			continuation = false
		if token.kind == "string": operand = false
		elif token.kind == "identifier":
			if not module.identifiers.has(token.text): module.identifiers.append(token.text)
			if not braced and stack.is_empty() and first_on_line and token.text == "class": _classes.append({"indentation": prefix.length(), "line": line})
			operand = token.text in OPERANDS
		elif token.kind == "number": operand = false
		elif OPEN.has(character):
			stack.append({"close": OPEN[character], "start": from})
			operand = true
		elif character in [")", "]", "}"]:
			if stack.is_empty() or stack.pop_back().close != character:
				file.fail("Unmatched GDScript delimiter " + character, from)
				break
			operand = false
		else: operand = character != "."
	if file.diagnostics.is_empty():
		if not stack.is_empty(): file.fail("Unclosed GDScript delimiter; expected " + stack[-1].close, stack[-1].start, offset)
		elif braced: file.fail("Unterminated GDScript expression; expected }", start - 1, offset)
	_copy(parts, copied, offset)
	return {"parts": parts, "end": offset, "has_token": has_token}

func _context(offset: int, braced: bool, top: bool) -> Dictionary:
	var line := file.position(offset).line
	var prefix := file.text.substr(file.line_start(line), offset - file.line_start(line))
	var first := prefix.replace(" ", "").replace("\t", "").is_empty()
	if not braced and top and first:
		while not _classes.is_empty() and line > _classes[-1].line and prefix.length() <= _classes[-1].indentation: _classes.pop_back()
		if not prefix.is_empty() and not _indentation_seen:
			module.indentation = prefix
			_indentation_seen = true
	return {"line": line, "prefix": prefix, "first": first}

func _layout() -> Model.Layout:
	var start := _cursor
	if not _classes.is_empty():
		file.fail("layout declarations inside named inner classes are unsupported; use an outer lexical scope",start)
		return null
	var result := Model.Layout.new()
	var token := lexer.next_token(_cursor)
	if token.text=="export":
		result.exported = true
		_cursor = token.span.end.index
		_whitespace()
		token = lexer.next_token(_cursor)
	if token==null or token.text!="layout":
		file.fail("export requires a layout const/var declaration",start,_cursor)
		return null
	_cursor = token.span.end.index
	_whitespace()
	token = lexer.next_token(_cursor)
	if token==null or token.text not in ["const","var"]:
		file.fail("layout requires const or var (not let)",_cursor)
		return null
	result.mutable = token.text=="var"
	_cursor = token.span.end.index
	_whitespace()
	if not _at("<"):
		file.fail("Expected layout root tag",_cursor)
		return null
	result.root = _component(0)
	if result.root==null: return null
	result.span = file.span(start,_cursor)
	return result
