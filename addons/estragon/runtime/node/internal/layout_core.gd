@tool
extends RefCounted
const StackPolicy = preload("stack_policy.gd")
const WrapPolicy = preload("wrap_policy.gd")
const GridDefinition = preload("grid_definition.gd")
const GridPolicy = preload("grid_policy.gd")
const Length = preload("length.gd")
const Geometry=preload("geometry_contract.gd")
const ScrollbarGeometry = preload("scrollbar_geometry.gd")
const Profile = preload("../../composition/profile.tres")
## Shared B2/C1 mathematical row layout. No Nodes, rendering or SceneTree dependencies.
signal invalidated
signal placed(offset)
signal arranged(size)
signal grid_omissions(areas)
signal intrinsic_requested(content_width)
var width_dependent := false
var length_specs: Dictionary = {}
var grow: float = 0.0
var stretch: int = 0
var align_self := "auto"
var pixels_per_unit: float = 1.0
var length_offset := Vector3.ZERO
var viewport_size := Vector2.ZERO
var parent_reference := Vector3(-1,-1,-1)
# Width/height percentages alone use this parent-policy budget. Other Length
# domains retain parent_reference; spatial coordinators keep their old contract.
var dimension_reference := Vector3(-1,-1,-1)
var dimension_budget_enabled := true
var _dimension_axes := Vector3.ZERO
var _budget_context: Array = []
var _budget := Vector3(-1,-1,-1)
var dimension_budget_count := 0
var resolution_count := 0
var _length_context: Array = []
var _parent_axes := Vector3.ZERO
var _viewport_axes := Vector2.ZERO
var _forward_context: Array = []
var _reported_unanchored := false
var _reported_full_percent := false
var _reported_fixed_growth := false
var available_capacity := Vector3(-1,-1,-1)
var measurement_allocation := Vector3(-1,-1,-1)
var requested := Vector3(-1, -1, -1)
var placement: Dictionary = {}
var grid_config: Dictionary = {}
var grid_definition: Dictionary = {}
var active_grid: Dictionary = {}
var _recipe_extent := -INF
var _had_grid_omissions := false
var policy_result: Dictionary = {}
var strategy := "stack"
# Viewport decoration; never replaces Stack/Wrap/Grid.
var scroll_axes := Vector2.ZERO
var scroll_geometry: Dictionary = {}
var clips_content := false
var align_content := "start"
var physical_gaps := Vector2.ZERO
var gap: float = 0.0
var center: bool = false
var axis: int = 0
var fill := Vector3.ZERO
var intrinsic := Vector3.ZERO
# Native Control minimums constrain assigned slots, never read back from size.
var allocation_minimum := Vector3.ZERO
# Authored border-box floors are independent of native adapter minimums.
var authored_maximum := Vector3(-1,-1,-1)
var _reported_max_conflict := false
var authored_minimum := Vector3.ZERO
var padding := Vector4.ZERO # left, top, right, bottom; border-box insets
var border := Vector4.ZERO # inside the border-box, before padding
var margin := Vector4.ZERO # outside own geometry; consumed by the parent
var transparent: bool = false # composition proxy forwards one root slot
var alignment: Array = ["start","start","start"]
# Parent-owned border-box placements; no Node references or additive offsets.
var slots: Array = []
var children: Array = []
# Policies receive flow items; retained indices remain authoritative externally.
var end_owned:=Vector3.ZERO
var pair_owned:=Vector3.ZERO
var edge_start:=Vector3.ZERO
var edge_end:=Vector3.ZERO
var edge_extent:=Vector3(-1,-1,-1)
var application_basis:=Vector2.ONE
var position_owned := Vector3.ZERO
var application_position := Vector3.ZERO
var application_reference := Vector3(-1,-1,-1)
var application_final := Vector3(-1,-1,-1)
var application_detached := Vector3.ZERO
var application_root := false
var _application_axes := Vector3.ZERO
var application_style_axes := Vector3.ZERO
var application_branch_axes := Vector3.ZERO
var _application_policy_axes := Vector3.ZERO
var application_tracks := false
var flow_indices: Array = []
var flow_slots: Dictionary = {}

var _local_bounds := Vector3.ZERO # independent positioned containment, before final references
var natural_extent := Vector3.ZERO
var measured := Vector3.ZERO
# -1 is an unavailable/cyclic reference axis, distinct from an arranged zero.
var content_reference := Vector3(-1,-1,-1)
var _external_axes := Vector3.ZERO
var size := Vector3.ZERO
var offset := Vector3.ZERO
var measure_count: int = 0
var arrange_count: int = 0
var _measure_dirty: bool = true
var _arrange_dirty: bool = true
var _parent: WeakRef
var _parent_index := -1

var default_padding := Vector4.ZERO

func set_geometry(owned: Vector3, app: Vector3) -> void:
	if position_owned==owned and application_position==app: return
	position_owned = owned
	application_position = app
	var parent = _parent.get_ref() if _parent!=null else null
	if parent!=null: parent._refresh_flow()
	invalidate()

func positioned(index: int) -> bool:
	return dimension_budget_enabled and index<2 and position_owned[index]>0

func participates(child) -> bool:
	if not dimension_budget_enabled: return true
	if strategy in ["grid","none"]: return not (child.positioned(0) and child.positioned(1))
	return not child.positioned(axis)

func set_application(reference: Vector3, final_extent: Vector3, detached: Vector3 = Vector3.ZERO) -> void:
	if application_reference==reference and application_final==final_extent and application_detached==detached: return
	var before := application_reference
	var before_final := application_final
	application_reference = reference
	application_final = final_extent
	application_detached = detached
	if before*application_branch_axes!=reference*application_branch_axes or before_final*application_branch_axes!=final_extent*application_branch_axes:
		_length_context = []
		_measure_dirty = true
		_arrange_dirty = true

func _prepare_child(child, basis: Vector3, budget: Vector3, final_content: Vector3 = Vector3(-1,-1,-1)) -> void:
	var reference := basis
	var dimensions := budget
	var app := application_reference
	if application_root:
		for index in range(2): app[index] = constrain(requested)[index] if requested[index]>=0 else -1
	var detached := application_detached
	for index in range(2):
		if child.positioned(index):
			reference[index] = final_content[index] if final_content[index]>=0 else basis[index]
			dimensions[index] = reference[index]
			if child.application_position[index]>0: detached[index] = 1
		if detached[index]>0 and application_final[index]>=0: app[index] = application_final[index]
	child.set_application(app,application_final,detached)
	child.prepare(reference,viewport_size,dimensions)
	child.prepare_edges(reference)

# Derived sizes are allocations, separate from authored targets and natural floors.
func prepare_edges(content: Vector3) -> void:
	if transparent and children.size()==1:
		children[0].application_basis=application_basis
		children[0].prepare_edges(content)
		edge_extent=children[0].edge_extent
		return
	var next:=Vector3(-1,-1,-1)
	for index in range(2):
		if pair_owned[index]==0: continue
		var reference: float=application_reference[index] if application_position[index]>0 else content[index]
		var divisor: float=application_basis[index] if application_position[index]>0 else 1.0
		if reference<0 or divisor<=0: continue # No parent-derived intrinsic allocation.
		next[index]=maxf(0,(maxf(0,reference)-edge_start[index]-edge_end[index]-leading(margin)[index]-trailing(margin)[index])/divisor)
	if next==edge_extent: return
	edge_extent=next
	_measure_dirty=true
	_arrange_dirty=true

func _refresh_flow() -> void:
	flow_indices.clear()
	flow_slots.clear()
	for index in range(children.size()):
		if not participates(children[index]): continue
		flow_slots[index] = flow_indices.size()
		flow_indices.append(index)
	grid_definition = {}

func is_layout_dirty() -> bool:
	return _measure_dirty or _arrange_dirty

func set_lengths(specs: Dictionary, growth: float, cross: int, scale: float, stack_axis: int, padding_fallback: Vector4 = Vector4.ZERO) -> void:
	if default_padding==padding_fallback and length_specs==specs and grow==growth and stretch==cross and pixels_per_unit==scale and axis==stack_axis: return
	default_padding = padding_fallback
	length_specs = specs.duplicate(true)
	if dimension_budget_enabled:
		var owned := Vector3.ZERO
		var app := Vector3.ZERO
		end_owned=Vector3.ZERO
		pair_owned=Vector3.ZERO
		for index in range(2):
			var start_name: String=["x","y"][index]
			var alias: String=["left","top"][index]
			var end_name: String=["right","bottom"][index]
			var spec: Dictionary=specs.get(start_name,{"unit":"auto"})
			if spec.unit=="auto": spec=specs.get(alias,{"unit":"auto"})
			var last: Dictionary=specs.get(end_name,{"unit":"auto"})
			var first: bool=spec.unit!="auto"
			end_owned[index]=1 if last.unit!="auto" else 0
			pair_owned[index]=1 if first and end_owned[index]>0 else 0
			owned[index]=1 if first or end_owned[index]>0 else 0
			app[index]=1 if spec.get("application",false) or last.get("application",false) else 0
		set_geometry(owned,app)
	grow = growth
	stretch = cross
	pixels_per_unit = scale
	var dependencies := Length.dependencies(length_specs,stack_axis)
	_parent_axes = dependencies[0]
	_viewport_axes = dependencies[1]
	_application_axes = dependencies[2]+application_style_axes+_application_policy_axes
	_dimension_axes = Vector3.ZERO
	for index in range(2):
		if length_specs.get(["width","height"][index],{}).get("unit","")=="%" and not length_specs[["width","height"][index]].get("application",false): _dimension_axes[index] = 1
	_length_context = []
	invalidate()

func set_placement(value: Dictionary) -> void:
	if placement==value: return
	placement = value.duplicate(true)
	invalidate()

func set_strategy(value: String, content_alignment: String = "start", config: Dictionary = {}) -> void:
	if strategy==value and align_content==content_alignment and grid_config==config: return
	grid_config = config.duplicate(true)
	_application_policy_axes=Vector3.ZERO
	application_tracks=false
	if value=="grid":
		var parsed:=GridDefinition.configuration(config,[])
		if not parsed.has("error"):
			for definition in GridDefinition.definitions(parsed):
				for index in range(2):
					for track in definition.columns if index==0 else definition.rows:
						application_tracks=application_tracks or track.get("application",false)
						if track.get("application",false) and track.unit=="%": _application_policy_axes[index]=1
	_application_axes=Length.dependencies(length_specs,axis)[2]+application_style_axes+_application_policy_axes
	grid_definition = {}
	strategy = value
	_refresh_flow()
	align_content = content_alignment
	invalidate()

func set_scroll_axes(value: Vector2) -> void:
	if scroll_axes==value: return
	scroll_axes = value
	invalidate()

func set_policy(values: Array) -> void:
	if alignment==values: return
	alignment = values.duplicate()
	invalidate()

func set_align_self(value: String) -> void:
	if align_self==value: return
	align_self = value
	invalidate()

func set_application_styles(axes: Vector3) -> void:
	if application_style_axes==axes: return
	application_style_axes=axes
	_application_axes=Length.dependencies(length_specs,axis)[2]+axes+_application_policy_axes
	invalidate()

func _length(name: String, axis_index: int, fallback: float) -> float:
	if not length_specs.has(name): return fallback
	var spec: Dictionary = length_specs[name]
	var reference: float = dimension_reference[axis_index] if name in ["width","height"] and spec.unit=="%" else parent_reference[axis_index]
	return Length.resolve(spec,reference,viewport_size,pixels_per_unit,application_reference[axis_index])

func _warn_unanchored() -> void:
	if _reported_unanchored: return
	for index in range(2):
		if _application_axes[index]>0 and application_reference[index]<0:
			_reported_unanchored=true
			push_warning("Estragon application percentage has no authoritative Entry axis and resolves to zero")
			return
	for index in range(3):
		if _parent_axes[index]>0 and parent_reference[index]<0:
			_reported_unanchored = true
			push_warning("Estragon percentage has no definite containing content axis and resolves to zero; give the containing auto layout axis an independent extent or grow allocation; independent 2D Entries use their visible viewport")
			return

func _edges(prefix: String) -> Vector4:
	var result := Vector4.ZERO
	var names := ["left","top","right","bottom"]
	for edge in range(4):
		var index: int = edge%2
		var key: String = prefix+"_"+names[edge]+("_width" if prefix=="border" else "")
		var value := _length(key,index,-1)
		var uniform := _length("border_width" if prefix=="border" else prefix,index,0)
		if prefix=="padding" and uniform<0: uniform = default_padding[edge]
		result[edge] = uniform if value<0 else value
	return result

# Resolve specs only on a changed parent/viewport/spec context. No property
# writeback, parsing in arrange, subscriptions per length, or frame polling.
func prepare(reference: Vector3, viewport: Vector2, dimensions: Variant = null) -> void:
	var budget: Vector3 = reference if dimensions==null else dimensions
	if transparent and _forward_context!=[reference,viewport,budget] or viewport_size!=viewport and not children.is_empty():
		_measure_dirty = true
		_arrange_dirty = true
	_forward_context = [reference,viewport,budget] if transparent else []
	for index in range(3):
		if parent_reference[index]!=reference[index] and measurement_allocation[index]>=0:
			measurement_allocation[index] = -1
			_measure_dirty = true
	parent_reference = reference
	dimension_reference = budget
	viewport_size = viewport
	var context := [reference*_parent_axes,viewport*_viewport_axes,budget*_dimension_axes,application_reference*_application_axes]
	if _length_context==context: return
	_length_context = context
	if dimension_budget_enabled: measurement_allocation = Vector3(-1,-1,-1)
	resolution_count += 1
	var before := [requested,gap,physical_gaps,padding,border,margin,length_offset,edge_start,edge_end,authored_minimum,authored_maximum]
	if not length_specs.is_empty():
		for index in range(3):
			requested[index] = _length(["width","height","depth"][index],index,requested[index])
			length_offset[index] = _length(["x","y","z"][index],index,0)
			if dimension_budget_enabled and index<2:
				var direct: Dictionary=length_specs.get(["x","y"][index],{"unit":"auto"})
				if direct.unit=="auto": length_offset[index]=_length(["left","top"][index],index,0)
				edge_start[index]=length_offset[index]
				edge_end[index]=_length(["right","bottom"][index],index,0)
			if dimension_budget_enabled and index<2 and not positioned(index): length_offset[index] = 0
		authored_minimum = Vector3(maxf(0,_length("min_width",0,0)),maxf(0,_length("min_height",1,0)),0)
		authored_maximum = Vector3(_length("max_width",0,-1),_length("max_height",1,-1),-1)
		gap = _length("gap",axis,0)
		physical_gaps = Vector2(_length("column_gap",0,-1),_length("row_gap",1,-1))
		for index in range(2):
			if physical_gaps[index]<0: physical_gaps[index] = _length("gap",index,0)
		padding = _edges("padding")
		border = _edges("border")
		margin = _edges("margin")
	if before!=[requested,gap,physical_gaps,padding,border,margin,length_offset,edge_start,edge_end,authored_minimum,authored_maximum]:
		_measure_dirty = true
		_arrange_dirty = true

func minimum() -> Vector3:
	var result := authored_minimum
	var inherited: Vector3 = children[0].minimum() if transparent and children.size()==1 else Vector3.ZERO
	for index in range(3): result[index] = maxf(result[index],maxf(allocation_minimum[index],inherited[index]))
	return result

func maximum() -> Vector3:
	if transparent and children.size()==1: return children[0].maximum()
	return authored_maximum

func constrain(extent: Vector3) -> Vector3:
	var floor := minimum()
	var cap := maximum()
	for index in range(3):
		if cap[index]>=0:
			if floor[index]>cap[index] and not _reported_max_conflict and not transparent:
				_reported_max_conflict = true
				push_warning("Estragon minimum exceeds maximum; minimum/native floor wins")
			extent[index] = minf(extent[index],cap[index])
		extent[index] = maxf(extent[index],floor[index])
	return extent

func _inner_basis() -> Vector3:
	var basis := Vector3(-1,-1,-1)
	for index in range(3):
		var allocated: float = constrain(requested)[index] if requested[index]>=0 else (edge_extent[index] if edge_extent[index]>=0 else measurement_allocation[index])
		if allocated>=0: basis[index] = maxf(0,maxf(allocated,minimum()[index])-leading(padding+border)[index]-trailing(padding+border)[index])
	return basis

func _content_basis() -> Vector3:
	var basis := _inner_basis()
	var strips := ScrollbarGeometry.thickness(Vector2(basis.x,basis.y),scroll_axes,length_specs,viewport_size,Vector2(application_reference.x,application_reference.y))
	for index in range(2):
		if basis[index]>=0: basis[index] = maxf(0,basis[index]-strips[index])
	return basis

static func valid_extent(value: Vector3) -> bool:
	for axis in range(3):
		if not is_finite(value[axis]) or value[axis] < 0 and value[axis] != -1: return false
	return true

func configure(extent: Vector3, spacing: float, centered: bool, stack_axis: int = 0, fills: Vector3 = Vector3.ZERO, content: Vector3 = Vector3.ZERO, inner: Vector4 = Vector4.ZERO, outer: Vector4 = Vector4.ZERO, passthrough: bool = false) -> Error:
	if not valid_extent(extent) or not is_finite(spacing) or spacing < 0 or stack_axis < 0 or stack_axis > 2: return ERR_INVALID_PARAMETER
	for index in range(3):
		if fills[index] not in [0.0,1.0] or not is_finite(content[index]) or content[index] < 0: return ERR_INVALID_PARAMETER
	for edge in range(4):
		if not is_finite(inner[edge]) or inner[edge] < 0 or not is_finite(outer[edge]) or outer[edge] < 0: return ERR_INVALID_PARAMETER
	if requested == extent and gap == spacing and center == centered and axis == stack_axis and fill == fills and intrinsic == content and padding == inner and margin == outer and transparent == passthrough: return OK
	padding = inner
	margin = outer
	transparent = passthrough
	var changed_axis: bool=axis!=stack_axis
	axis = stack_axis
	if changed_axis: _refresh_flow()
	fill = fills
	intrinsic = content
	requested = extent
	gap = spacing
	if length_specs.is_empty(): physical_gaps = Vector2(spacing,spacing)
	center = centered
	invalidate()
	return OK

func set_children(values: Array) -> Error:
	var seen: Array = []
	for child in values:
		if child == null or child == self or seen.has(child): return ERR_INVALID_PARAMETER
		var ancestor = self
		while ancestor != null:
			if child == ancestor: return ERR_INVALID_PARAMETER
			ancestor = ancestor._parent.get_ref() if ancestor._parent != null else null
		if child._parent != null and child._parent.get_ref() != null and child._parent.get_ref() != self: return ERR_ALREADY_IN_USE
		seen.append(child)
	if children == values: return OK
	for child in children:
		if not values.has(child):
			child._parent = null
			child._parent_index = -1
	children = values.duplicate()
	_refresh_flow()
	for index in range(children.size()):
		children[index]._parent = weakref(self)
		children[index]._parent_index = index
	invalidate()
	return OK

func invalidate() -> void:
	application_branch_axes=_application_axes
	for child in children: application_branch_axes+=child.application_branch_axes
	if dimension_budget_enabled: measurement_allocation = Vector3(-1,-1,-1)
	_measure_dirty = true
	_arrange_dirty = true
	var parent = _parent.get_ref() if _parent != null else null
	if parent != null: parent.invalidate()
	invalidated.emit()

static func leading(edges: Vector4) -> Vector3:
	return Vector3(edges.x,edges.y,0)
static func trailing(edges: Vector4) -> Vector3:
	return Vector3(edges.z,edges.w,0)
func outer_extent() -> Vector3:
	return leading(margin)+trailing(margin)

# A wrapping item's intrinsic main floor is its largest unbreakable child,
# while ordinary stack preferred sizes stay unchanged. This lets a fractional
# Grid cell assign a narrower width before the bounded cross remeasurement.
func track_contribution() -> Vector3:
	if transparent and children.size()==1: return children[0].track_contribution()
	var result := measured
	if width_dependent and requested.x<0:
		result.x = maxf(minimum().x,leading(padding+border).x+trailing(padding+border).x)
	elif strategy=="wrap" and scroll_axes[axis]==0 and requested[axis]<0:
		result[axis] = intrinsic[axis]
		for child in _flow_children(): result[axis] = maxf(result[axis],maxf(child.measured[axis],child.minimum()[axis])+child.outer_extent()[axis])
		result[axis] = maxf(result[axis],_local_bounds[axis])
		result[axis] += leading(padding+border)[axis]+trailing(padding+border)[axis]
	elif strategy=="stack" and not flow_indices.is_empty():
		var natural := Vector3.ZERO
		for child in children:
			var contribution: Vector3 = child.track_contribution()+child.outer_extent()
			for index in range(3):
				if child.positioned(index): continue
				if index==axis: natural[index] += contribution[index]
				else: natural[index] = maxf(natural[index],contribution[index])
		natural[axis] += _main_gap()*maxi(0,flow_indices.size()-1)
		for index in range(3):
			if requested[index]<0 and (index>1 or scroll_axes[index]==0): result[index] = maxf(_local_bounds[index],maxf(intrinsic[index],natural[index]))+leading(padding+border)[index]+trailing(padding+border)[index]
	return constrain(result)

func _flow_children() -> Array:
	var result: Array = []
	for index in flow_indices: result.append(children[index])
	return result

func _items() -> Array:
	var items: Array = []
	for child in _flow_children():
		items.append({"preferred":child.measured,"contribution":child.track_contribution(),"scroll_floor":child.scroll_track_floor(),"minimum":child.minimum(),"maximum":child.maximum(),"requested":child.requested,"grow":child.grow,"stretch":child.stretch,"align_self":child.align_self,"fill":child.fill,"outer":child.outer_extent(),"leading":leading(child.margin),"placement":child.placement,"positioned":child.position_owned})
	return items

func scroll_track_floor() -> Vector3:
	if transparent and children.size()==1: return children[0].scroll_track_floor()
	var result := Vector3(-1,-1,-1)
	for index in range(2):
		if scroll_axes[index]>0 and requested[index]<0:
			result[index] = maxf(minimum()[index],intrinsic[index]+leading(padding+border)[index]+trailing(padding+border)[index])
	return result

func _prepare_grid() -> void:
	var placements: Array = []
	for child in _flow_children(): placements.append(child.placement)
	if grid_definition.get("source_placements",[])!=placements or grid_definition.is_empty():
		grid_definition = GridDefinition.configuration(grid_config,placements)
		_recipe_extent = -INF
		grid_definition.source_placements = placements.duplicate(true)
		if grid_definition.has("error"): push_error("Estragon Grid: "+grid_definition.error+"; previous native slots retained")

func _select_grid(reference: Vector3) -> void:
	var extent: float = reference[grid_definition.recipe_axis] if grid_definition.has("recipe_axis") else -1.0
	if extent==_recipe_extent: return
	_recipe_extent = extent
	active_grid = GridDefinition.select(grid_definition,reference)

func dimension_budget(reference: Vector3, recipe_basis = null) -> Vector3:
	if not dimension_budget_enabled or transparent or strategy in ["wrap","none"]: return reference
	var result := reference
	var counts := Vector2i.ONE
	if strategy=="grid":
		_prepare_grid()
		if grid_definition.has("error"): return reference
		_select_grid(reference if recipe_basis==null else recipe_basis)
		counts = Vector2i(active_grid.columns.size(),active_grid.rows.size())
	elif axis<2: counts[axis] = flow_indices.size()
	var context := [reference,physical_gaps,counts]
	if _budget_context==context: return _budget
	_budget_context = context
	dimension_budget_count += 1
	for index in range(2):
		if reference[index]>=0: result[index] = maxf(0,reference[index]-physical_gaps[index]*maxi(0,counts[index]-1))
	_budget = result
	return result

func _main_gap() -> float:
	return physical_gaps[axis] if axis<2 else gap

func _grid(items: Array, content: Vector3, recipe_basis = null) -> Dictionary:
	_prepare_grid()
	if grid_definition.has("error"):
		# Native children may exceed an explicitly bounded grid after direct edits.
		# Reject the layout as a whole, preserving the previous allocated slots.
		return {"error":grid_definition.error,"extent":measured,"slots":slots}
	_select_grid(content if recipe_basis==null else recipe_basis)
	if not _reported_unanchored:
		for index in range(2):
			for track in active_grid.columns if index==0 else active_grid.rows:
				if track.unit=="%" and content[index]<0:
					_reported_unanchored = true
					push_warning("Estragon Grid percentage track has no definite content reference and resolves to zero")
	return GridPolicy.layout(items,active_grid,content,physical_gaps,alignment,viewport_size,Vector2(application_reference.x,application_reference.y))

# Allocation-dependent measurement is a bounded second pass in this same core.
# Only independently assigned axes may supply a basis; auto cycles stay absent.
func _uses_capacity(index: int) -> bool:
	if requested[index]>=0 or index<2 and scroll_axes[index]>0: return false
	if width_dependent and index==0: return true
	if strategy=="wrap" and index==axis: return true
	for child in _flow_children():
		if child._uses_capacity(index): return true
	return false

func set_capacity(value: Vector3) -> void:
	if not transparent:
		if strategy=="wrap":
			if requested[axis]>=0: return
			var main: float = value[axis]
			value = Vector3(-1,-1,-1)
			value[axis] = main
		elif children.is_empty() and not width_dependent: return
		else:
			for index in range(3):
				if requested[index]>=0: value[index] = -1
	if available_capacity==value: return
	var dependent := false
	for index in range(2):
		if available_capacity[index]!=value[index] and measurement_allocation[index]<0 and _uses_capacity(index): dependent = true
	available_capacity = value
	if dependent:
		_measure_dirty = true
		_arrange_dirty = true
	if transparent and children.size()==1: children[0].set_capacity(value)

func _capacity_basis(basis: Vector3) -> Vector3:
	# A natural wrapper forwards a ceiling without making its auto dimensions
	# percentage/grow references. Scrolling leaves its content axis unbounded.
	var ceiling := constrain(available_capacity)-leading(padding+border)-trailing(padding+border)
	var inner := Vector2(ceiling.x if available_capacity.x>=0 else -1,ceiling.y if available_capacity.y>=0 else -1)
	var strips := ScrollbarGeometry.thickness(inner,scroll_axes,length_specs,viewport_size,Vector2(application_reference.x,application_reference.y))
	for index in range(2):
		if scroll_axes[index]>0: basis[index] = -1
		elif basis[index]<0 and available_capacity[index]>=0: basis[index] = maxf(0,ceiling[index]-strips[index])
	return basis

func _wrap_basis() -> Vector3:
	var basis := _content_basis()
	if axis<2 and scroll_axes[axis]>0: basis[axis] = -1
	if strategy=="wrap" and scroll_axes[axis]==0 and requested[axis]<0 and basis[axis]<0 and available_capacity[axis]>=0:
		basis[axis] = maxf(0,available_capacity[axis]-leading(padding+border)[axis]-trailing(padding+border)[axis])
	var cap := maximum()
	if strategy=="wrap" and scroll_axes[axis]==0 and cap[axis]>=0:
		var available := maxf(0,maxf(cap[axis],minimum()[axis])-leading(padding+border)[axis]-trailing(padding+border)[axis])
		basis[axis] = minf(basis[axis],available) if basis[axis]>=0 else available
	return basis

func measure_allocated(extent: Vector3, authority: Vector3) -> void:
	if transparent and children.size()==1:
		set_capacity(extent)
		children[0].measure_allocated(extent,authority)
		_measure_dirty = true
	elif width_dependent or strategy in ["wrap","grid"] or scroll_axes!=Vector2.ZERO or dimension_budget_enabled and not children.is_empty():
		set_capacity(extent)
		var next := Vector3(-1,-1,-1)
		for index in range(2):
			if requested[index]<0 and authority[index]>0: next[index] = extent[index]
		if next==measurement_allocation and not _measure_dirty: return
		measurement_allocation = next
		_measure_dirty = true
	else: return
	var preferred := measured
	measure()
	# Allocated axes are not a new intrinsic growth basis. Only the dependent
	# unallocated (e.g. wrapped cross) axes feed back into this bounded pass.
	if dimension_budget_enabled:
		for index in range(2):
			if requested[index]<0 and authority[index]>0: measured[index] = preferred[index]

func _clear_allocation(authority: Vector3) -> void:
	# Remove lost track/stretch authority before natural measurement chooses
	# new slots; otherwise an old slot can become its own auto-track floor.
	if transparent and children.size()==1:
		children[0]._clear_allocation(authority)
		if children[0]._measure_dirty: _measure_dirty = true
	for index in range(2):
		if authority[index]==0 and measurement_allocation[index]>=0:
			measurement_allocation[index] = -1
			_measure_dirty = true
			_arrange_dirty = true

func overflow_extent() -> Vector3:
	# Ancestors see the clipped participant's viewport, not its hidden content.
	if clips_content or scroll_axes!=Vector2.ZERO: return size
	# The containing parent consumes the forwarded root margin. Transparent
	# overflow must not add the same trailing margin inside the proxy too.
	if transparent and children.size()==1: return children[0].overflow_extent()
	var result := size
	for index in range(3): result[index] = maxf(result[index],natural_extent[index])
	for child in children:
		if _grid_omits(child): continue
		var extent: Vector3 = child.offset+child.overflow_extent()+trailing(child.margin)
		for index in range(3):
			if index<2 and child.application_position[index]>0: continue
			result[index] = maxf(result[index],extent[index])
	return result

func _slots(items: Array, content: Vector3, definite: Vector3) -> Array:
	if strategy=="none": return _neutral_slots(items,content)
	if strategy=="grid": return _grid(items,content).slots
	if strategy=="wrap": return WrapPolicy.layout(items,content,axis,physical_gaps,alignment,align_content,Vector2(definite.x,definite.y)).slots
	return StackPolicy.slots(items,content,axis,_main_gap(),alignment)

func _grid_track_definite(item_index: int, axis_index: int, basis: Vector3) -> bool:
	# measure()/arrange() refresh placements once before walking child slots.
	# Do not rescan every sibling for each child's two authority checks.
	if grid_definition.is_empty():
		_prepare_grid()
		_select_grid(basis)
	item_index = flow_slots.get(item_index,-1)
	if grid_definition.has("error") or item_index<0 or item_index>=active_grid.get("placements",[]).size(): return false
	var rect = active_grid.placements[item_index]
	if rect==null: return false
	var tracks: Array = active_grid.columns if axis_index==0 else active_grid.rows
	var start: int = rect.column if axis_index==0 else rect.row
	var span: int = rect.column_span if axis_index==0 else rect.row_span
	for index in range(start,start+span):
		var unit: String = tracks[index].unit
		if unit=="auto" or unit in ["fr","%"] and basis[axis_index]<0: return false
	return true

func _neutral_slots(items: Array, content: Vector3) -> Array:
	var result: Array = []
	for item in items:
		var extent: Vector3 = item.preferred
		var position: Vector3 = item.leading
		for index in range(2):
			if item.positioned[index]>0: continue
			if item.requested[index]<0 and StackPolicy.cross_alignment(item,alignment[index],index)=="stretch" and content[index]>=0: extent[index] = maxf(item.minimum[index],content[index]-item.outer[index])
			extent = StackPolicy.limit_extent(extent,item)
			position[index] += maxf(0,content[index]-extent[index]-item.outer[index])*StackPolicy.factor(StackPolicy.cross_alignment(item,alignment[index],index))
		result.append({"position":position,"extent":extent})
	return result

func _authority(child, item: Dictionary, basis: Vector3, item_index: int = -1) -> Vector3:
	var authority := Vector3.ZERO
	for index in range(3):
		if child.requested[index]>=0 or index<2 and scroll_axes[index]>0: continue
		if strategy=="grid":
			# A fixed track is definite even in an auto Grid. Conversely, an
			# auto track remains content-derived inside a definite-height Grid;
			# its dependent cross contribution must survive remeasurement.
			if index<2 and alignment[index]=="stretch" and _grid_track_definite(item_index,index,basis): authority[index] = 1
		elif basis[index]<0: continue
		elif strategy=="none":
			if not child.positioned(index) and StackPolicy.cross_alignment(item,alignment[index],index)=="stretch": authority[index] = 1
		elif index==axis:
			if not child.positioned(index) and (child.grow>0 or child.fill[index]>0): authority[index] = 1
		elif StackPolicy.cross_alignment(item,alignment[index],index)=="stretch": authority[index] = 1
	return authority

func measure() -> Vector3:
	if transparent and children.size()==1:
		var child = children[0]
		child.set_application(application_reference,application_final,application_detached)
		child.application_basis=application_basis
		child.prepare(parent_reference,viewport_size,dimension_reference)
		child.set_capacity(available_capacity)
		if child._measure_dirty: _measure_dirty=true
		if child._arrange_dirty: _arrange_dirty=true
		child.prepare_edges(parent_reference)
		end_owned=child.end_owned
		pair_owned=child.pair_owned
		edge_start=child.edge_start
		edge_end=child.edge_end
		edge_extent=child.edge_extent
		child.measure()
		if child.requested!=requested or child.grow!=grow or child.stretch!=stretch or child.align_self!=align_self or child.margin!=margin or child.fill!=fill or child.length_offset!=length_offset or child.position_owned!=position_owned or child.application_position!=application_position:
			requested = child.requested
			grow = child.grow
			stretch = child.stretch
			align_self = child.align_self
			fill = child.fill
			margin = child.margin
			length_offset = child.length_offset
			set_geometry(child.position_owned,child.application_position)
			_measure_dirty = true
	if not _measure_dirty: return measured
	measure_count += 1
	if Profile.is_enabled(): Profile.add("layout_measures")
	var independent_allocations := {}
	if not transparent:
		var basis := _content_basis()
		var budget := dimension_budget(basis)
		for child_index in range(children.size()):
			var child = children[child_index]
			_prepare_child(child,basis,budget)
			var capacity := _capacity_basis(basis)
			for index in range(3):
				if capacity[index]>=0: capacity[index] = maxf(0,capacity[index]-child.outer_extent()[index])
			child.set_capacity(capacity)
			child._clear_allocation(_authority(child,{"align_self":child.align_self,"stretch":child.stretch,"fill":child.fill},basis,child_index))
			child.measure()
		if basis.x>=0 or basis.y>=0 or strategy=="grid":
			var items := _items()
			var definite := Vector3(1 if basis.x>=0 else 0,1 if basis.y>=0 else 0,1 if basis.z>=0 else 0)
			var allocations := _slots(items,basis,definite)
			if allocations.size()==flow_indices.size():
				for slot_index in range(flow_indices.size()):
					if allocations[slot_index].is_empty(): continue
					var index: int = flow_indices[slot_index]
					var authority := _authority(children[index],items[slot_index],basis,index)
					children[index].measure_allocated(allocations[slot_index].extent,authority)
					if strategy=="grid" and children[index].position_owned!=Vector3.ZERO:
						# Independent cells constrain preference without changing tracks.
						var fixed := Vector3(-1,-1,-1)
						var extent: Vector3 = children[index].constrain(allocations[slot_index].extent)
						for cross in range(2):
							if authority[cross]>0 and children[index].pair_owned[cross]==0: fixed[cross] = extent[cross]
						independent_allocations[index] = fixed
	if not transparent: _measure_local_bounds(independent_allocations)
	if width_dependent:
		var width := _capacity_basis(_content_basis()).x
		var cap := maximum().x
		if cap>=0:
			cap = maxf(0,maxf(cap,minimum().x)-leading(padding+border).x-trailing(padding+border).x)
			width = minf(width,cap) if width>=0 else cap
		intrinsic_requested.emit(width)
	var natural := _natural_size()
	if not transparent:
		var provisional := natural
		for index in range(3):
			if requested[index]>=0: provisional[index]=requested[index]
		provisional=constrain(provisional)
		if application_root: application_final=provisional
		var final_content := provisional-leading(padding+border)-trailing(padding+border)
		var strips := ScrollbarGeometry.thickness(Vector2(final_content.x,final_content.y),scroll_axes,length_specs,viewport_size,Vector2(application_reference.x,application_reference.y))
		final_content-=Vector3(strips.x,strips.y,0)
		var basis := _content_basis()
		var budget := dimension_budget(basis)
		for child in children:
			if _grid_omits(child) or child.position_owned==Vector3.ZERO and child.application_branch_axes==Vector3.ZERO: continue
			_prepare_child(child,basis,budget,final_content)
			child.measure()
		natural=_natural_size()

	natural_extent = natural
	measured = natural
	for axis in range(3):
		if edge_extent[axis]>=0: measured[axis]=edge_extent[axis]
		if requested[axis] >= 0: measured[axis] = requested[axis]
	measured = constrain(measured)
	_measure_dirty = false
	return measured

# A paired/stretch allocation never becomes its own intrinsic floor. Transparent
# hosts expose their root's preference, rather than its forwarded allocated size.
func _natural_preference() -> Vector3:
	if transparent and children.size()==1: return children[0]._natural_preference()
	var result := measured
	for index in range(3):
		if edge_extent[index]>=0 and requested[index]<0: result[index] = natural_extent[index]
	return constrain(result)

func _grid_omits(child) -> bool:
	return strategy=="grid" and active_grid.get("omitted",{}).has(child.placement.get("area"))

func _measure_local_bounds(independent_allocations: Dictionary) -> void:
	_local_bounds = Vector3.ZERO
	if not dimension_budget_enabled: return
	for child_index in range(children.size()):
		var child = children[child_index]
		if _grid_omits(child): continue
		if not (child.positioned(0) and child.application_position.x==0 or child.positioned(1) and child.application_position.y==0): continue
		var preferred: Vector3 = child._natural_preference()
		var fixed: Vector3 = independent_allocations.get(child_index,Vector3(-1,-1,-1))
		for index in range(2):
			if fixed[index]>=0: preferred[index] = fixed[index]
		preferred += child.outer_extent()
		for index in range(2):
			if not child.positioned(index) or child.application_position[index]>0: continue
			# Values here have only independent references. Freeze before the
			# final-content pass resolves local percentages and paired allocations.
			var start: float = child.edge_start[index] if child.end_owned[index]==0 or child.pair_owned[index]>0 else 0.0
			var end: float = child.edge_end[index] if child.end_owned[index]>0 else 0.0
			_local_bounds[index] = maxf(_local_bounds[index],maxf(0,start+preferred[index]+end))

func _natural_size() -> Vector3:
	var natural := Vector3.ZERO
	for child in children:
		var child_size: Vector3 = child.measure()
		if not transparent: child_size += child.outer_extent()
		for index in range(3):
			if not transparent and child.positioned(index): continue
			if index == axis and strategy not in ["grid","none"]: natural[index] += child_size[index]
			else: natural[index] = maxf(natural[index],child_size[index])
	if strategy not in ["grid","none"] and flow_indices.size() > 1: natural[axis] += _main_gap() * (flow_indices.size() - 1)
	if strategy=="wrap" and not transparent:
		var basis := _wrap_basis()
		natural = WrapPolicy.layout(_items(),basis,axis,physical_gaps,alignment,align_content,Vector2(1 if basis.x>=0 else 0,1 if basis.y>=0 else 0)).extent
		if basis[axis]>=0 and requested[axis]<0: natural[axis] = minf(basis[axis],natural[axis])
	if strategy=="grid" and not transparent:
		natural = _grid(_items(),_content_basis()).extent
	if strategy in ["grid","wrap"]:
		for child in children:
			if participates(child): continue
			for index in range(2):
				if not child.positioned(index): natural[index] = maxf(natural[index],child.measured[index]+child.outer_extent()[index])
	for index in range(3): natural[index] = maxf(natural[index],maxf(intrinsic[index],_local_bounds[index] if not transparent else 0))
	if not transparent: natural += leading(padding+border)+trailing(padding+border)
	return natural

# An auto axis cannot be a reference to its own descendants. Fill allocations
# ignore this model's intrinsic extent and can inherit an independent basis.
func independent_axis(index: int, allow_scroll_cap := true) -> bool:
	if requested[index] >= 0 or edge_extent[index]>=0 or _external_axes[index] > 0: return true
	if allow_scroll_cap and index<2 and scroll_axes[index]>0 and maximum()[index]>=0: return true
	var parent = _parent.get_ref() if _parent != null else null
	if parent == null: return false
	var allocated := not positioned(index) and (grow>0 or fill[index]>0)
	if index!=parent.axis or parent.strategy=="none": allocated = StackPolicy.cross_alignment({"align_self":align_self,"stretch":stretch,"fill":fill},parent.alignment[index],index)=="stretch"
	if index<2 and parent.scroll_axes[index]>0: return false
	if parent.strategy=="grid" and index<2:
		return parent.alignment[index]=="stretch" and parent._grid_track_definite(_parent_index,index,parent.content_reference)
	return parent.independent_axis(index) if requested[index] < 0 and allocated else false

func arrange(available: Vector3, external_axes: Vector3 = Vector3.ZERO) -> void:
	for index in range(2):
		if edge_extent[index]>=0: available[index]=edge_extent[index]
	available = constrain(available)
	_external_axes = external_axes
	_warn_unanchored()
	var content := available-leading(padding+border)-trailing(padding+border)
	for index in range(3): content[index] = maxf(0,content[index])
	var origin := leading(padding+border)
	scroll_geometry = ScrollbarGeometry.snapshot(Rect2(Vector2(origin.x,origin.y),Vector2(content.x,content.y)),ScrollbarGeometry.border_inner(Vector2(available.x,available.y),border),scroll_axes,length_specs,viewport_size,Vector2(application_reference.x,application_reference.y))
	content.x = scroll_geometry.viewport.size.x
	content.y = scroll_geometry.viewport.size.y
	var reference := Vector3(-1,-1,-1)
	for index in range(3):
		content[index] = maxf(0,content[index])
		if independent_axis(index): reference[index] = content[index]
	if application_root: application_final = available
	var changed: bool = reference != content_reference
	if not _arrange_dirty and size == available and not changed: return
	content_reference = reference
	measure()
	arrange_count += 1
	if Profile.is_enabled(): Profile.add("layout_arranges")
	size = available
	# Clear before callbacks so a signal-triggered change queues a genuine
	# follow-up instead of being overwritten when this pass finishes.
	_arrange_dirty = false
	if transparent:
		for child in children:
			if child.offset != Vector3.ZERO or child.arrange_count == 0:
				child.offset = Vector3.ZERO
				child.placed.emit(Vector3.ZERO)
			child.viewport_size = viewport_size
			# Forward actual allocation authority through transparent hosts. Their
			# internal X axis must not reinterpret the outer Box's grow axis.
			var authority := Vector3.ZERO
			for index in range(3):
				if independent_axis(index): authority[index] = 1
			child.arrange(available,authority)
		arranged.emit(size)
		return
	if not _reported_fixed_growth and grow>0 and _parent!=null and _parent.get_ref()!=null:
		var containing = _parent.get_ref()
		while containing.transparent and containing._parent!=null and containing._parent.get_ref()!=null: containing = containing._parent.get_ref()
		var main: int = containing.axis
		if requested[main]>=0:
			_reported_fixed_growth = true
			push_warning("Estragon explicit main-axis dimension overrides grow; use auto height/width on a remaining-space Spacer")
	# Assigned content is authoritative, including grow allocations. Resolve the
	# immediate children against this box before measuring their slots.
	var recipe_basis := reference
	if strategy=="grid" and grid_config.get("responsive",{})!={}:
		for index in range(2):
			# A scroll maximum can bound percentage layout without supplying
			# independent allocation. Keep intrinsic recipe selection stable.
			if not independent_axis(index,false): recipe_basis[index] = -1
	var budget := dimension_budget(reference,recipe_basis)
	for child in children:
		_prepare_child(child,reference,budget,content)
		child.measure()
	if not _reported_full_percent and flow_indices.size()>1:
		var main_name: String = ["width","height","depth"][axis]
		for child in _flow_children():
			var spec: Dictionary = child.length_specs.get(main_name,{})
			if spec.get("unit","")=="%" and spec.get("value",0)>=100:
				_reported_full_percent = true
				push_warning("Estragon "+main_name+"=100% consumes the full definite parent "+("dimension budget" if dimension_budget_enabled and strategy!="wrap" and axis<2 else "content axis")+", not remaining space; siblings may overflow. Use an auto-sized Spacer with grow=1 for remaining space")
				break
	var layout_content := content
	for index in range(2):
		if scroll_axes[index]>0: layout_content[index] = maxf(content[index],natural_extent[index]-leading(padding+border)[index]-trailing(padding+border)[index])
	var items := _items()
	var policy := alignment.duplicate()
	if center: policy[axis] = "center"
	if strategy=="none":
		slots = _neutral_slots(items,layout_content)
	elif strategy=="wrap":
		var wrap_basis := _wrap_basis()
		slots = WrapPolicy.layout(items,layout_content,axis,physical_gaps,policy,align_content,Vector2(1 if reference.x>=0 or axis==0 and wrap_basis.x>=0 else 0,1 if reference.y>=0 or axis==1 and wrap_basis.y>=0 else 0)).slots
	else:
		slots = StackPolicy.slots(items,layout_content,axis,_main_gap(),policy)
	if strategy=="grid":
		policy_result = _grid(items,reference,recipe_basis)
		if policy_result.has("error"): return
		slots = policy_result.slots
	var omitted: Dictionary = active_grid.get("omitted",{}) if strategy=="grid" else {}
	if not omitted.is_empty() or _had_grid_omissions:
		_had_grid_omissions = not omitted.is_empty()
		grid_omissions.emit(omitted)
	var allocated_slots := slots
	slots = []
	for index in range(children.size()):
		var child = children[index]
		var slot_index: int = flow_slots.get(index,-1)
		var slot: Dictionary
		if _grid_omits(child):
			slots.append({})
			continue
		if slot_index>=0: slot = allocated_slots[slot_index].duplicate()
		else:
			child._clear_allocation(Vector3.ZERO)
			child.set_capacity(content-child.outer_extent())
			child.measure()
			slot = {"position":leading(child.margin),"extent":child.measured}
			for cross in range(2):
				if cross==axis and strategy!="none" or child.positioned(cross): continue
				var own := {"align_self":child.align_self,"stretch":child.stretch,"fill":child.fill}
				var align := StackPolicy.cross_alignment(own,policy[cross],cross)
				if child.requested[cross]<0 and align=="stretch": slot.extent[cross] = maxf(child.minimum()[cross],content[cross]-child.outer_extent()[cross])
				slot.position[cross] += maxf(0,content[cross]-slot.extent[cross]-child.outer_extent()[cross])*StackPolicy.factor(align)
		for dimension in range(2):
			if child.edge_extent[dimension]>=0: slot.extent[dimension]=child.constrain(child.edge_extent)[dimension]
		var next: Vector3 = origin+slot.position
		for dimension in range(3):
			if child.positioned(dimension): next[dimension] = child.length_offset[dimension]+leading(child.margin)[dimension]+(0 if child.application_position[dimension]>0 else origin[dimension])
			elif not dimension_budget_enabled: next[dimension] += child.length_offset[dimension]
		for dimension in range(2):
			if child.end_owned[dimension]>0 and child.pair_owned[dimension]==0 and child.application_position[dimension]==0: next[dimension]=origin[dimension]+content[dimension]-child.edge_end[dimension]-trailing(child.margin)[dimension]-child.constrain(slot.extent)[dimension]
		slots.append(slot)
		var moved: bool=child.offset!=next or child.arrange_count==0
		child.offset=next
		var authority := Vector3.ZERO
		for cross in range(3):
			if strategy=="grid" and cross<2 and policy[cross]=="stretch" and child.requested[cross]<0 and _grid_track_definite(index,cross,reference): authority[cross] = 1
			elif strategy!="grid" and (cross!=axis or strategy=="none") and StackPolicy.cross_alignment({"align_self":child.align_self,"stretch":child.stretch,"fill":child.fill},policy[cross],cross)=="stretch" and child.requested[cross]<0 and independent_axis(cross): authority[cross] = 1
		for scrolling_axis in range(2):
			if scroll_axes[scrolling_axis]>0:
				authority[scrolling_axis] = 1 if independent_axis(scrolling_axis) and child.requested[scrolling_axis]<0 and (child.grow>0 or child.fill[scrolling_axis]>0) else 0
		child.arrange(slot.extent,authority)
		if moved: child.placed.emit(next)
	arranged.emit(size)

func content_extent() -> Vector2:
	var extent := Vector3.ZERO
	for child in children:
		if _grid_omits(child): continue
		var end: Vector3 = child.offset+child.overflow_extent()+trailing(child.margin)-leading(padding+border)
		for index in range(2):
			if child.application_position[index]==0: extent[index] = maxf(extent[index],end[index])
	return Vector2(extent.x,extent.y)
