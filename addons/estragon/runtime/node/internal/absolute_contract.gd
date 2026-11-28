@tool
extends RefCounted
## Shared final-state validation; native context is checked after attachment.
const FIELDS := ["absolute","grow","stretch","align_self"]
const TRANSLATION := ["position","global_position","transform","global_transform"]
const PLACEMENT := ["area","row","column","row_span","column_span"]
static func marked(script, marker: String = "ESTRAGON_ABSOLUTE_2D") -> bool:
	while script is Script:
		if script.get_script_constant_map().get(marker,false): return true
		script = script.get_base_script()
	return false
static func error(values: Dictionary, placement: Dictionary = {}) -> Dictionary:
	if not values.get("absolute",false) is bool: return {"field":"absolute","error":"absolute requires Bool"}
	if not values.get("absolute",false): return {}
	for key in FIELDS.slice(1):
		var fallback = "auto" if key=="align_self" else 0
		var value = values.get(key,fallback)
		var valid_type: bool = value is String if key=="align_self" else (value is float or value is int)
		if not valid_type: return {"field":key,"error":"absolute conflicts with invalid "+key}
		if value!=fallback: return {"field":key,"error":"absolute conflicts with nondefault "+key}
	for key in TRANSLATION:
		if values.has(key): return {"field":key,"error":"absolute owns layout translation; authored "+key+" conflicts"}
	if values.get("top_level",false): return {"field":"top_level","error":"absolute requires the containing layout transform"}
	for key in PLACEMENT:
		if placement.has(key): return {"field":key,"error":"absolute cannot reserve a Grid cell"}
	return {}
static func context(node: Node) -> String:
	if not node.is_inside_tree(): return ""
	if node._is_layout_entry(): return "absolute is not valid on an independent Entry"
	if node.is_set_as_top_level(): return "absolute conflicts with top_level"
	var layout = node._get_layout_coordinator()
	var parent = layout.parent_coordinator()
	if parent!=null and parent._mode==parent.Mode.COMPOSITION and not parent.model.placement.is_empty(): return "absolute managed root cannot reserve its transparent host a Grid cell"
	if parent==null or parent.scope_root()==null:
		# Editing a reusable native scene fragment does not establish its runtime
		# containing scope. Preserve authored storage until actual instantiation.
		if Engine.is_editor_hint(): return ""
		return "absolute requires an immediate 2D layout parent connected to an Entry"
	return ""
