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

static func collect(file, node: Model.Component, sites: Array[Dictionary]) -> bool:
	var script := node.runtime_script
	var library := (Visual as Script).resource_path.get_base_dir().get_base_dir()
	if script.get_base_dir()!=library or not script.get_file() in WIDGETS or node.preset!=null: return false
	for attribute in node.attributes:
		if attribute.kind=="spread": return false
	var location := "%s:%d:%d"%[file.name,node.span.start.line,node.span.start.column]
	for attribute in node.attributes:
		if attribute.kind!="property": continue
		var name := attribute.name
		var value = _value(file,attribute.value)
		if value==null or not _valid(name,value,script.get_file()): continue
		sites.append({"span":attribute.value.span,"name":name,"script":script,"value":value,
			"site":location})
	var rows := _text_rows(file,node,library)
	if rows.is_empty(): return false
	var span = file.span(node.children.front().span.start.index,node.children.back().span.end.index)
	sites.append({"span":span,"name":"@rows","script":script,"value":rows,"site":location})
	return true

static func _text_rows(file, node: Model.Component, library: String) -> Array:
	if not node.runtime_script.get_file() in ["box.gd","hbox.gd","vbox.gd","estragon_2d.gd"]: return []
	var rows: Array = []
	var keys := {}
	var names := {}
	for child in node.children:
		if not child is Model.Component or child.runtime_script!=library.path_join("text.gd") or child.preset!=null or not child.children.is_empty() or not child.text_body.is_empty(): return []
		var props := {}
		var key := ""
		for attribute in child.attributes:
			var value = _value(file,attribute.value)
			if attribute.kind=="key" and value is String:
				key = value
			elif attribute.kind=="property" and attribute.name=="name" and value is String and value.validate_node_name()==value:
				props.name = value
			elif attribute.kind=="property" and value!=null and _valid(attribute.name,value,"text.gd"):
				props[attribute.name] = value
			else: return []
		if key.is_empty() or keys.has(key) or props.get("name","").is_empty() or names.has(props.name): return []
		keys[key] = true
		names[props.name] = true
		rows.append([key,props])
	return rows

static func _value(file, value: Model.SyntaxNode):
	if value is Model.Literal: return value.value
	if value is Model.GdExpression and value.parts.size()==1 and value.parts[0] is Model.Code:
		var text: String = file.slice(value.parts[0].span).strip_edges()
		if text.is_valid_int(): return int(text)
		if text.is_valid_float(): return float(text)
		if text.begins_with('"') and text.ends_with('"'):
			var json := JSON.new()
			if json.parse(text)==OK and json.data is String: return json.data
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
