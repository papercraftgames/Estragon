@tool
extends RefCounted
## Per-property authoring authority; no scene/transform implementation here.
const FIELDS := ["x","y","width","height","grow","stretch","align_self"]
const TRANSLATION := ["position","global_position","transform","global_transform"]
const PLACEMENT := ["area","row","column","row_span","column_span"]
const Length=preload("length.gd")
static func marked(script, marker: String = "ESTRAGON_GEOMETRY_2D") -> bool:
	while script is Script:
		if script.get_script_constant_map().get(marker,false): return true
		script = script.get_base_script()
	return false
static func owned(values: Dictionary) -> Vector3:
	var result=Vector3.ZERO
	for index in range(2):
		var spec=Length.parse(values.get(["x","y"][index],"auto"),"position")
		if not spec.has("error") and spec.unit!="auto": result[index]=1
	return result
static func detached(values: Dictionary) -> bool: return owned(values)==Vector3(1,1,0)
static func error(values: Dictionary, placement: Dictionary = {}, entry: bool = false) -> Dictionary:
	for key in ["x","y"]:
		var parsed=Length.parse(values.get(key,"auto"),"position")
		if parsed.has("error"): return {"field":key,"error":parsed.error}
	var axes=owned(values)
	if axes==Vector3.ZERO or entry: return {}
	for key in TRANSLATION:
		if values.has(key): return {"field":key,"error":"authored x/y own layout translation; "+key+" conflicts"}
	if values.get("top_level",false): return {"field":"top_level","error":"authored x/y require the containing layout transform"}
	if axes==Vector3(1,1,0):
		for key in PLACEMENT:
			if placement.has(key): return {"field":key,"error":"both coordinates authored: no Grid cell may be reserved"}
	return {}
static func allocation(values: Dictionary, direction: String) -> Dictionary:
	var axes=owned(values)
	if direction in ["row","column"] and axes[0 if direction=="row" else 1]>0 and values.get("grow",0)>0:
		return {"field":"grow","error":"authored main coordinate has no flow allocation for grow"}
	if axes==Vector3(1,1,0):
		if direction=="grid" and values.get("grow",0)>0: return {"field":"grow","error":"fully positioned child has no Grid allocation for grow"}
		if values.get("stretch",0)!=0 or values.get("align_self", "auto")=="stretch": return {"field":"stretch","error":"fully positioned child has no allocation for stretch"}
	return {}
static func context(node: Node) -> String:
	if not node.is_inside_tree() or node._is_layout_entry(): return ""
	if node.is_set_as_top_level(): return "authored x/y conflict with top_level"
	var parent=node._get_layout_coordinator().parent_coordinator()
	if parent==null or parent.scope_root()==null:
		if Engine.is_editor_hint(): return ""
		return "authored layout coordinates require an immediate 2D participant parent in an Entry"
	return ""
