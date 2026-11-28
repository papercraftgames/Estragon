@tool
extends RefCounted
## Per-property authoring authority; no scene/transform implementation here.
const EDGES := ["left","right","top","bottom"]
const COORDINATES := ["x","y","left","right","top","bottom"]
const STARTS := [["x","left"],["y","top"]]
const ENDS := ["right","bottom"]
const FIELDS := ["x","y","left","right","top","bottom","width","height","grow","stretch","align_self"]
const TRANSLATION := ["position","global_position","transform","global_transform"]
const PLACEMENT := ["area","row","column","row_span","column_span"]
const Length=preload("length.gd")
static func marked(script, marker: String = "ESTRAGON_GEOMETRY_2D") -> bool:
	while script is Script:
		if script.get_script_constant_map().get(marker,false): return true
		script = script.get_base_script()
	return false
static func active(value) -> bool:
	var parsed:=Length.parse(value,"position")
	return not parsed.has("error") and parsed.unit!="auto"
static func start(values: Dictionary, axis: int) -> String:
	for key in STARTS[axis]:
		if active(values.get(key,"auto")): return key
	return STARTS[axis][0]
static func field(values: Dictionary, axis: int) -> String:
	return start(values,axis) if active(values.get(start(values,axis),"auto")) else ENDS[axis]
static func paired(values: Dictionary, axis: int) -> bool:
	return active(values.get(start(values,axis),"auto")) and active(values.get(ENDS[axis],"auto"))
static func application(values: Dictionary) -> Vector2:
	var result:=Vector2.ZERO
	for axis in range(2):
		for key in STARTS[axis]+[ENDS[axis]]:
			var spec:=Length.parse(values.get(key,"auto"),"position")
			if not spec.has("error") and spec.get("application",false): result[axis]=1
	return result
static func owned(values: Dictionary) -> Vector3:
	var result=Vector3.ZERO
	for axis in range(2):
		for key in STARTS[axis]+[ENDS[axis]]:
			if active(values.get(key,"auto")): result[axis]=1
	return result
static func detached(values: Dictionary) -> bool: return owned(values)==Vector3(1,1,0)
static func error(values: Dictionary, placement: Dictionary = {}, entry: bool = false) -> Dictionary:
	for key in COORDINATES:
		var parsed=Length.parse(values.get(key,"auto"),"position")
		if parsed.has("error"): return {"field":key,"error":parsed.error}
	for axis in range(2):
		var keys: Array=STARTS[axis]
		if active(values.get(keys[0],"auto")) and active(values.get(keys[1],"auto")): return {"field":keys[1],"error":"duplicate start authority: "+keys[0]+" and "+keys[1]}
		if paired(values,axis):
			var size_key: String=["width","height"][axis]
			if active(values.get(size_key,"auto")): return {"field":size_key,"error":"opposing edges require auto size"}
			var first:=Length.parse(values[start(values,axis)],"position")
			var last:=Length.parse(values[ENDS[axis]],"position")
			if first.get("application",false)!=last.get("application",false): return {"field":ENDS[axis],"error":"opposing edges require the same reference space"}
	if entry:
		for key in EDGES:
			if active(values.get(key,"auto")): return {"field":key,"error":"edge anchors are unsupported on independent Entry roots"}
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
	var main:=0 if direction=="row" else 1
	for axis in range(2):
		if not paired(values,axis): continue
		var growth: bool=direction in ["row","column"] and axis==main and values.get("grow",0)>0
		var cross: bool=(direction not in ["row","column"] or axis!=main) and (values.get("stretch",0)!=0 or values.get("align_self","auto")=="stretch")
		if growth or cross: return {"field":"grow" if growth else "stretch","error":"opposing edges own size allocation"}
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
