@tool
extends RefCounted
## Collect only literal presentation operands identified by the existing frontend.
## The fingerprint leaves every other authored byte, including calls and keys,
## in the comparison. This data is transient and never enters generated Scripts.
const Model = preload("model.gd")
const Visual = preload("../runtime/node/internal/visual_style_2d.gd")
const Length = preload("../runtime/node/internal/length.gd")
const WIDGETS := ["text.gd","input.gd","button.gd","rect.gd","box.gd","hbox.gd","vbox.gd","estragon_2d.gd"]
const SIZES := ["width","height","padding","gap","border_width"]

static func collect(file, node: Model.Component, sites: Array[Dictionary]) -> void:
	var script := node.runtime_script
	var library := (Visual as Script).resource_path.get_base_dir().get_base_dir()
	if script.get_base_dir()!=library or not script.get_file() in WIDGETS or node.preset!=null: return
	for attribute in node.attributes:
		if attribute.kind=="spread": return
	for attribute in node.attributes:
		if attribute.kind!="property": continue
		var name := attribute.name
		var value = _value(file,attribute.value)
		if value==null or not _valid(name,value,script.get_file()): continue
		sites.append({"span":attribute.value.span,"name":name,"script":script,"value":value,
			"site":"%s:%d:%d"%[file.name,node.span.start.line,node.span.start.column]})

static func _value(file, value: Model.SyntaxNode):
	if value is Model.Literal: return value.value
	if value is Model.GdExpression and value.parts.size()==1 and value.parts[0] is Model.Code:
		var text: String = file.slice(value.parts[0].span).strip_edges()
		if text.is_valid_int(): return int(text)
		if text.is_valid_float(): return float(text)
	return null

static func _valid(name: String, value, widget: String) -> bool:
	if name=="text": return widget in ["text.gd","button.gd"] and value is String
	if name=="placeholder": return widget=="input.gd" and value is String
	if name=="font_size": return widget in ["text.gd","button.gd","input.gd"] and value is int and value>0 and value<=512
	if name in ["background_color","border_color"]: return value is String and not Visual.parse_color(value).has("error")
	if name not in SIZES: return false
	if value is String and not value.ends_with("px"): return false
	if not typeof(value) in [TYPE_INT,TYPE_FLOAT,TYPE_STRING]: return false
	var parsed := Length.parse(value,"extent")
	return not parsed.has("error") and parsed.value>=0.0 and parsed.value<=100000.0

static func describe(file, sites: Array[Dictionary], code: String) -> Dictionary:
	sites.sort_custom(func(a,b): return a.span.start.index<b.span.start.index)
	var shape: Array = []
	var cursor := 0
	for site in sites:
		var span: Model.Span = site.span
		shape.append([file.text.substr(cursor,span.start.index-cursor),site.script,site.name,typeof(site.value)])
		cursor = span.end.index
		site.erase("span")
	shape.append(file.text.substr(cursor))
	return {"shape":JSON.stringify(shape).sha256_text(),"sites":sites,"code":code.sha256_text()}
