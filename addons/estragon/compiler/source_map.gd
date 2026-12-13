@tool
extends RefCounted
## Version-1 range maps, shared by native generation and diagnostic consumers.
const Model = preload("model.gd")
const Source = preload("source.gd")
var source: Source
var code: String
var segments: Array[Dictionary] = []
var _pieces: PackedStringArray = []
var _length: int = 0
var diagnostic_locations: Array = []
# In-memory native validation context. The serialized v1 map stays unchanged.
var factories: Dictionary = {}

func _init(file: Source) -> void:
	source = file

func append(text: String, original: Model.Span = null, copied: bool = false) -> void:
	if not copied and "\u0001" in text: text = _record_locations(text)
	if original != null and not text.is_empty():
		segments.append({"from": _length, "to": _length + text.length(), "original": original, "kind": "copied" if copied else "generated"})
	_pieces.append(text)
	_length += text.length()

func _record_locations(text: String) -> String:
	var result := ""
	var cursor := 0
	while true:
		var first := text.find("\u0001",cursor)
		if first < 0: return result+text.substr(cursor)
		var last := text.find("\u0002",first+1)
		result += text.substr(cursor,first-cursor)
		diagnostic_locations.append([_length+result.length(),last-first-1])
		result += text.substr(first+1,last-first-1)
		cursor = last+1
	return result

func semantic_code() -> String:
	var result := PackedStringArray()
	var cursor := 0
	for location in diagnostic_locations:
		result.append(code.substr(cursor,location[0]-cursor))
		result.append('""'+" ".repeat(location[1]-2))
		cursor = location[0]+location[1]
	result.append(code.substr(cursor))
	return "".join(result)

func finish() -> void:
	code = "".join(_pieces)
	var generated := Source.new(code)
	for segment in segments:
		segment.generated = generated.span(segment.from, segment.to)
	_pieces.clear()

func original_position(line: int, column: int = 1) -> Model.Position:
	var generated := Source.new(code)
	var offset := generated.offset(line, column)
	var selected: Dictionary = {}
	for segment in segments:
		if segment.generated.start.offset <= offset and offset < segment.generated.end.offset:
			selected = segment
			break
	if selected.is_empty():
		for segment in segments:
			if segment.generated.start.line <= line and line <= segment.generated.end.line:
				selected = segment
				break
	if selected.is_empty(): return null
	if selected.kind == "generated": return selected.original.start
	var delta: int = clampi(offset - selected.generated.start.offset, 0, selected.original.end.offset - selected.original.start.offset)
	return source.position(source.index_at_offset(selected.original.start.offset + delta))

## Native Logger supplies a generated line but no column. Use copied text
## when it has one authored line and fall back to the enclosing generated span.
func original_line_span(line: int, include_generated := true) -> Model.Span:
	var generated := Source.new(code)
	var first := generated.line_start(line)
	var last := generated.line_start(line + 1)
	while last > first and code[last-1] in ["\r","\n"]: last -= 1
	var copied: Model.Span
	var enclosing: Model.Span
	for segment in segments:
		if segment.to <= first: continue
		if segment.from >= last: break
		var original: Model.Span = segment.original
		if segment.kind == "copied":
			var part := source.span(original.start.index + maxi(first - segment.from,0),original.start.index + mini(last,segment.to) - segment.from)
			if copied != null and copied.start.line != part.start.line:
				return enclosing if include_generated else null
			copied = part if copied == null else source.span(mini(copied.start.index,part.start.index),maxi(copied.end.index,part.end.index))
		else:
			enclosing = original if enclosing == null else source.span(mini(enclosing.start.index,original.start.index),maxi(enclosing.end.index,original.end.index))
	return copied if copied != null else (enclosing if include_generated else null)

static func _point(point: Model.Position) -> Dictionary:
	return {"offset": point.offset, "line": point.line, "column": point.column}

static func _span(span: Model.Span) -> Dictionary:
	return {"start": _point(span.start), "end": _point(span.end)}

func to_dictionary() -> Dictionary:
	var ranges: Array[Dictionary] = []
	for segment in segments:
		ranges.append({"generated": _span(segment.generated), "original": _span(segment.original), "kind": segment.kind})
	return {"format": "estragon.gogo.source-map", "version": 1, "sourceName": source.name, "sourceContent": source.text, "generatedHash": code.sha256_text(), "segments": ranges}

func serialize() -> String:
	return JSON.stringify(to_dictionary()) + "\n"

## Add compiler-owned prologues without losing the copied ranges on either side.
func insert_generated(insertions: Array) -> void:
	if insertions.is_empty(): return
	insertions.sort_custom(func(a, b): return a.at < b.at)
	var before := code
	var previous := segments
	_length = 0
	segments = []
	var cursor := 0
	var index := 0
	for edit in insertions + [{"at":before.length(), "text":"", "original":null}]:
		_pieces.append(before.substr(cursor,edit.at-cursor))
		var shift := _length-cursor
		while index < previous.size() and previous[index].from < edit.at:
			var range_entry: Dictionary = previous[index]
			var first: int = maxi(cursor,range_entry.from)
			var last: int = mini(edit.at,range_entry.to)
			if first < last:
				var original: Model.Span = range_entry.original
				if range_entry.kind == "copied":
					original = source.span(original.start.index+first-range_entry.from,original.start.index+last-range_entry.from)
				segments.append({"from":first+shift,"to":last+shift,"original":original,"kind":range_entry.kind})
			if range_entry.to > edit.at: break
			index += 1
		_length += edit.at-cursor
		append(edit.text,edit.original)
		cursor = edit.get("skip",edit.at)
	finish()
