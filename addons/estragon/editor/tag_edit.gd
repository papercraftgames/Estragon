@tool
extends RefCounted
## One retained pre-edit pair; no signals, parsing subsystem or deferred writes.
const Context = preload("lexical_context.gd")
const Profile = preload("profile.tres")
var snapshot := ""
var pair: Dictionary = {}
static func offset(code: CodeEdit, row: int, column: int) -> int:
	var result := column
	for line in range(row): result += code.get_line(line).length()+1
	return result
static func point(text: String, index: int) -> Vector2i:
	var prefix := text.left(index)
	return Vector2i(prefix.count("\n"),prefix.length()-prefix.rfind("\n")-1)
func clear() -> void:
	snapshot = ""
	pair.clear()
func candidate(code: CodeEdit, lexical: RefCounted) -> bool:
	var row := code.get_selection_from_line() if code.has_selection() else code.get_caret_line()
	var last := code.get_selection_to_line() if code.has_selection() else row
	if row!=last: return false
	var from := code.get_selection_from_column() if code.has_selection() else code.get_caret_column()
	var to := code.get_selection_to_column() if code.has_selection() else from
	var text := code.text
	if snapshot==text and not pair.is_empty():
		var base := offset(code,row,0)
		if base+from>=pair.active.x and base+to<=pair.active.y: return true
	lexical.update(text)
	for token in lexical.line(row).tokens:
		if token.kind=="tag" and token.text not in ["<","</",">","/>"] and from>=token.start and to<=token.end: return true
	return false
func target(text: String, from: int, to: int) -> Dictionary:
	if snapshot==text and not pair.is_empty() and from>=pair.active.x and to<=pair.active.y: return pair.duplicate()
	clear()
	if Profile.is_enabled(): Profile.add("tag.pair_scan")
	for item in Context.new().paired_names(text):
		for side in ["first","second"]:
			var span: Vector2i = item[side]
			if from>=span.x and to<=span.y:
				return {"active":span,"other":item.second if side=="first" else item.first}
	return {}
func plan(text: String, from: int, to: int, inserted: String) -> Dictionary:
	var selected := target(text,from,to)
	if selected.is_empty() or inserted.contains("\n"): clear(); return {}
	var active: Vector2i = selected.active
	var other: Vector2i = selected.other
	var name := text.substr(active.x,from-active.x)+inserted+text.substr(to,active.y-to)
	# Empty is a retained intermediate name, never copied into its partner.
	if not name.is_empty() and not Context.valid_tag_name(name): clear(); return {}
	var delta := inserted.length()-(to-from)
	active.y += delta
	if other.x>from: other += Vector2i(delta,delta)
	var result := {"from":from,"to":to,"insert":inserted,"active":active,"other":other,"name":name}
	return result
static func replace(code: CodeEdit, from: int, to: int, value: String) -> void:
	var text := code.text
	var start := point(text,from)
	var end := point(text,to)
	code.deselect()
	if from!=to: code.remove_text(start.x,start.y,end.x,end.y)
	code.set_caret_line(start.x,false)
	code.set_caret_column(start.y,false)
	if not value.is_empty(): code.insert_text_at_caret(value)
func mirror(code: CodeEdit, edit: Dictionary) -> void:
	var active: Vector2i = edit.active
	var other: Vector2i = edit.other
	if not edit.name.is_empty():
		var caret := offset(code,code.get_caret_line(),code.get_caret_column())
		var vertical := code.scroll_vertical
		var horizontal := code.scroll_horizontal
		var delta: int = edit.name.length()-(other.y-other.x)
		replace(code,other.x,other.y,edit.name)
		if other.x<active.x:
			active += Vector2i(delta,delta)
			caret += delta
		other.y = other.x+edit.name.length()
		var position := point(code.text,caret)
		code.set_caret_line(position.x,false)
		code.set_caret_column(position.y,false)
		code.scroll_vertical = vertical
		code.scroll_horizontal = horizontal
	pair = {"active":active,"other":other}
	snapshot = code.text
