@tool
extends RefCounted
## Sole length grammar, property domains, conversion and dependency contract.
## Numeric values preserve native units; explicit pixel/reference strings use
## pixels_per_unit in 3D. Percent uses the containing layout content axis;
## independent 2D Entries receive their visible viewport as that context.
const VisualStyle = preload("visual_style_2d.gd")
const LIMIT := 1.0e12
const FACTORS := {"":1.0,"px":1.0,"in":96.0,"cm":96.0/2.54,"mm":96.0/25.4,"q":96.0/101.6,"pt":96.0/72.0,"pc":16.0}
const MAXIMUMS := ["max_width","max_height"]
const MINIMUMS := ["min_width","min_height"]
const DIMENSIONS := ["width","height","depth"]
const BORDER_EDGES := ["border_top_width","border_right_width","border_bottom_width","border_left_width"]
const OFFSETS := ["x","y","z"]
const ANCHORS := ["top","right","bottom","left"]
const SCROLLBAR_SIZES := ["scrollbar_size","vertical_scrollbar_width","horizontal_scrollbar_height"]
const EDGES := ["padding","padding_top","padding_right","padding_bottom","padding_left","margin","margin_top","margin_right","margin_bottom","margin_left"]
var specs: Dictionary = {}
var application_enabled := true
func _init(allow_application: bool = true) -> void:
	application_enabled = allow_application
var parse_count := 0
static func domain(name: String, script = null) -> String:
	if script!=null and VisualStyle.marked(script,"ESTRAGON_LENGTHS") and not VisualStyle.marked(script,"ESTRAGON_MINIMUMS_2D"):
		var spatial := domain(name)
		return "spatial:"+spatial if not spatial.is_empty() else ""
	if name in ANCHORS: return "position"
	if name in SCROLLBAR_SIZES: return "inset" if name=="scrollbar_size" else "edge"
	if name in VisualStyle.RADII: return "inset" if name=="corner_radius" else "edge"
	if name in ["row_gap","column_gap"]: return "edge"
	if name=="padding" and VisualStyle.marked(script,"ESTRAGON_BUTTON_STYLE"): return "edge"
	if name in DIMENSIONS: return "extent"
	if name in MINIMUMS or name in MAXIMUMS: return "edge"
	if name=="border_width": return "inset"
	if name in BORDER_EDGES: return "edge"
	if name in OFFSETS: return "position" if name in ["x","y"] and (script==null or VisualStyle.marked(script,"ESTRAGON_MINIMUMS_2D")) else "offset"
	if name in EDGES: return "edge" if name.contains("_") else "inset"
	return "inset" if name=="gap" else ""
static func registered(type, name: String) -> bool:
	if domain(name).is_empty() or not type is Script: return false
	if name in ANCHORS: return VisualStyle.marked(type,"ESTRAGON_GEOMETRY_2D")
	if name in SCROLLBAR_SIZES: return VisualStyle.marked(type,"ESTRAGON_SCROLL_2D")
	if name in VisualStyle.RADII: return VisualStyle.supported(type)
	if (name in MINIMUMS or name in MAXIMUMS) and not VisualStyle.marked(type,"ESTRAGON_MINIMUMS_2D"): return false
	if name in ["row_gap","column_gap"] and not VisualStyle.marked(type,"ESTRAGON_GAPS_2D"): return false
	if name=="border_width" or name in BORDER_EDGES:
		if not VisualStyle.supported(type): return false
	while type != null:
		# A declared native bridge marker avoids loading either adapter here.
		if type.get_script_constant_map().get("ESTRAGON_LENGTHS",false): return true
		type = type.get_base_script()
	return false
static func parse(value, kind: String) -> Dictionary:
	if kind.begins_with("spatial:"):
		if value is String and value.strip_edges().begins_with("@"): return {"error":"Application Lengths are unsupported in 3D"}
		kind=kind.trim_prefix("spatial:")
		if kind=="position": kind="offset"
	if typeof(value) in [TYPE_INT,TYPE_FLOAT]:
		var number := float(value)
		if not is_finite(number) or absf(number)>LIMIT or number<0 and kind not in ["offset","position"]: return {"error":"Expected a finite nonnegative length (negative offsets are allowed)"}
		return {"unit":"native","value":number}
	if not value is String: return {"error":"Length requires int, float or a unit string"}
	var text: String = value.strip_edges()
	var application := text.begins_with("@")
	if application: text = text.substr(1)
	if text=="auto" and not application:
		return {"unit":"auto","value":0.0} if kind in ["extent","edge","position"] else {"error":"auto is only valid for dimensions and unset inset edges"}
	# This is a scalar value grammar, never a mixed Gogo/GGX syntax parser.
	var matcher := RegEx.new()
	matcher.compile("^([+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?)(px|%|vw|vh|vmin|vmax|in|cm|mm|q|pt|pc)?$")
	var found := matcher.search(text)
	if found==null: return {"error":"Invalid length: use a number, px, %, vw/vh/vmin/vmax, in/cm/mm/q/pt/pc or eligible auto; font units and calc are unsupported"}
	var number := float(found.get_string(1))
	var unit := found.get_string(2)
	if not is_finite(number) or absf(number)>LIMIT or number<0 and kind not in ["offset","position"]: return {"error":"Length is negative, nonfinite or outside the supported range"}
	if FACTORS.has(unit) and absf(number*FACTORS[unit])>LIMIT: return {"error":"Converted length exceeds supported range"}
	return {"unit":unit,"value":number,"application":application}
static func valid(value, kind: String) -> bool:
	return not parse(value,kind).has("error")
func assign(name: String, value, kind: String = "") -> bool:
	if kind.is_empty(): kind = domain(name)
	if not application_enabled and kind=="position": kind = "offset"
	var parsed := parse(value,kind)
	if not parsed.has("error") and parsed.get("application",false) and not application_enabled: parsed = {"error":"Application lengths require a 2D Entry scope; 3D is unsupported"}
	parse_count += 1
	if parsed.has("error"):
		push_error("Estragon length '"+name+"': "+parsed.error)
		return false
	specs[name] = parsed
	return true
static func resolve(spec: Dictionary, reference: float, viewport: Vector2, pixels_per_unit: float = 1.0, application_reference: float = -1.0) -> float:
	if spec.get("application",false): reference = application_reference
	var unit: String = spec.unit
	var value: float = spec.value
	if unit=="auto": return -1.0
	if unit=="native": return clampf(value/pixels_per_unit,-LIMIT,LIMIT)
	if unit=="%": return clampf(value*maxf(0,reference)/100.0,-LIMIT,LIMIT)
	var pixels: float
	match unit:
		"vw": pixels = viewport.x*value/100.0
		"vh": pixels = viewport.y*value/100.0
		"vmin": pixels = minf(viewport.x,viewport.y)*value/100.0
		"vmax": pixels = maxf(viewport.x,viewport.y)*value/100.0
		_: pixels = value*FACTORS[unit]
	return clampf(pixels/pixels_per_unit,-LIMIT,LIMIT)
static func dependencies(specs: Dictionary, stack_axis: int) -> Array:
	var parent_axes := Vector3.ZERO
	var viewport_axes := Vector2.ZERO
	var application_axes := Vector3.ZERO
	for name in specs:
		var unit: String = specs[name].unit
		if unit=="%":
			if specs[name].get("application",false): continue
			if name in SCROLLBAR_SIZES: continue # Own pre-gutter content, not parent.
			if name in ["width","min_width","max_width","x","left","right","column_gap","margin_left","margin_right","padding_left","padding_right","border_left_width","border_right_width"]: parent_axes.x = 1
			elif name in ["height","min_height","max_height","y","top","bottom","row_gap","margin_top","margin_bottom","padding_top","padding_bottom","border_top_width","border_bottom_width"]: parent_axes.y = 1
			elif name in ["depth","z"]: parent_axes.z = 1
			elif name=="gap":
				parent_axes[stack_axis] = 1
				if specs.has("row_gap") or specs.has("column_gap"):
					parent_axes.x = 1
					parent_axes.y = 1
			else: parent_axes = Vector3(1,1,parent_axes.z)
		elif unit=="vw": viewport_axes.x = 1
		elif unit=="vh": viewport_axes.y = 1
		elif unit in ["vmin","vmax"]: viewport_axes = Vector2.ONE
	for name in specs:
		if specs[name].get("application",false) and specs[name].unit=="%":
			if name in ["width","min_width","max_width","x","left","right","column_gap","margin_left","margin_right","padding_left","padding_right","border_left_width","border_right_width","vertical_scrollbar_width"]: application_axes.x = 1
			elif name in ["height","min_height","max_height","y","top","bottom","row_gap","margin_top","margin_bottom","padding_top","padding_bottom","border_top_width","border_bottom_width","horizontal_scrollbar_height"]: application_axes.y = 1
			else: application_axes = Vector3(1,1,0)
	return [parent_axes,viewport_axes,application_axes]
static func properties(names: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for name in names: result.append({"name":name,"type":TYPE_NIL,"usage":PROPERTY_USAGE_DEFAULT|PROPERTY_USAGE_NIL_IS_VARIANT})
	return result
