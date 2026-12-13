@tool
extends RefCounted
## Static native Node property/signal contracts; no SceneTree or editor dependency.
const Element = preload("../runtime/composition/element.gd")
const Binding = preload("../runtime/composition/binding.gd")
const Model = preload("model.gd")
const Source = preload("source.gd")
const Resolver = preload("native/resolver.gd")
const GridDefinition = preload("../runtime/node/internal/grid_definition.gd")
const GeometryContract = preload("../runtime/node/internal/geometry_contract.gd")
const StackContract = preload("../runtime/node/internal/stack_contract.gd")
const VisualStyle = preload("../runtime/node/internal/visual_style_2d.gd")
const Length = preload("../runtime/node/internal/length.gd")
const NativeAttributes = preload("../runtime/composition/native_attributes.gd")
const Lexer = preload("lexer.gd")
var file: Source
var resolver
var current_module
var native_contracts: Dictionary = {}
var authored_scope
var local_handlers: Dictionary = {}
var island_depth := 0
func _init(source: Source, lexical = null) -> void:
	file = source
	resolver = Resolver.new(source)
	authored_scope = lexical
func validate(module: Model.Module) -> void:
	current_module = module
	resolver.scan(module)
	if file.project!=null and file.project.source_only and authored_scope!=null:
		var tokens: Array = authored_scope.tokens
		for index in range(tokens.size()-2):
			if tokens[index].text=="func" and tokens[index].span.start.column==1 and tokens[index+1].kind=="identifier":
				local_handlers[tokens[index+1].text] = Resolver.parameter_bounds(tokens,index+2)
	for part in module.parts: _node(part)
func _node(node: Model.SyntaxNode) -> void:
	if not file.diagnostics.is_empty(): return
	if node is Model.GdExpression:
		island_depth += 1
		for part in node.parts: _node(part)
		island_depth -= 1
	elif node is Model.Component: _component(node)
	elif node is Model.Layout:
		for binding in node.bindings:
			for group in binding.groups:
				var component := Model.Component.new()
				component.name = group.name
				component.name_span = group.name_span
				component.span = group.span
				component.preset = binding
				component.attributes = group.attributes
				_component(component)
func _error(message: String, span: Model.Span) -> void:
	file.fail(message,span.start.index,span.end.index)

# Native reflection is immutable for this frontend invocation. Caller-local
# Gogo metadata is layered above the cached native property/signal lists.
func _native_contract(native: String, script_type: Script) -> Dictionary:
	var key := [native,script_type]
	if native_contracts.has(key): return native_contracts[key]
	var profile = file.project.profiler if file.project!=null else null
	var started := Time.get_ticks_usec() if profile!=null else 0
	var properties: Dictionary = {}
	var signals: Dictionary = {}
	for property in ClassDB.class_get_property_list(native): properties[property.name] = property
	for event in ClassDB.class_get_signal_list(native): signals[event.name] = event
	var script := script_type
	while script != null:
		for property in script.get_script_property_list():
			if not properties.has(property.name): properties[property.name] = property
		for event in script.get_script_signal_list():
			if not signals.has(event.name): signals[event.name] = resolver.signal_contract(script,event)
		script = script.get_base_script()
	if profile!=null: profile.elapsed("validator.native_reflection",started)
	var contract := {"properties":properties,"signals":signals}
	native_contracts[key] = contract
	return contract

func _component(node: Model.Component) -> void:
	var resolved: Dictionary = node.preset.resolved if node.preset!=null else resolver.resolve(node.name, node.name_span)
	if resolved.is_empty(): return
	node.runtime_class = resolved.get("project_alias",resolved.get("runtime_alias",resolved.get("native_alias",node.name)))
	if resolved.script!=null: node.runtime_script = resolved.script.resource_path
	var contract := _native_contract(resolved.native,resolved.script)
	var properties: Dictionary = contract.properties
	var signals: Dictionary = contract.signals
	if not resolved.get("properties",{}).is_empty():
		properties = properties.duplicate()
		properties.merge(resolved.properties,true)
	if not resolved.get("signals",{}).is_empty():
		signals = signals.duplicate()
		signals.merge(resolved.signals,true)
	if VisualStyle.marked(resolved.script,"ESTRAGON_OPTION") and not node.attributes.any(func(attribute): return attribute.name=="value" or attribute.kind=="spread"):
		_error("Option requires a nonempty String value identifier",node.name_span)
		return
	if VisualStyle.marked(resolved.script,"ESTRAGON_SELECT"):
		_static_option_identities(node,{})
		if not file.diagnostics.is_empty(): return
	if VisualStyle.marked(resolved.script,"ESTRAGON_RADIO") and not node.attributes.any(func(attribute): return attribute.name=="value" or attribute.kind=="spread"):
		_error("Radio requires a nonempty String value identifier",node.name_span)
		return
	if VisualStyle.marked(resolved.script,"ESTRAGON_RADIO_GROUP"):
		_static_radio_identities(node,{})
		if not file.diagnostics.is_empty(): return
	if preload("../runtime/node/internal/numeric_contract.gd").marked(resolved.script):
		_numeric_literals(node,resolved.script)
		if not file.diagnostics.is_empty(): return
	var stack_direction := StackContract.initial(resolved.script)
	for attribute in node.attributes:
		if attribute.name=="direction": stack_direction = str(attribute.value.value) if attribute.value is Model.Literal else StackContract.preset(resolved.script)
	if VisualStyle.rect_conflict(resolved.script,node.attributes.map(func(item): return item.name)):
		_error("Rect fill and background_color conflict; author only the canonical background_color or legacy fill",node.name_span)
		return
	if GeometryContract.marked(resolved.script) and not node.attributes.any(func(attribute): return attribute.kind=="spread"):
		var values := {}
		var placement := {}
		for attribute in node.attributes:
			if attribute.name in GeometryContract.TRANSLATION: values[attribute.name] = null
			if attribute.name in GeometryContract.PLACEMENT: placement[attribute.name] = null
			if attribute.value is Model.Literal: values[attribute.name] = attribute.value.value
			elif attribute.value is Model.GdExpression:
				var tokens := _expression_tokens(attribute.value)
				if tokens.size()==1:
					var text: String = tokens[0].text
					if text in ["true","false"]: values[attribute.name] = text=="true"
					elif text.is_valid_int(): values[attribute.name] = int(text)
					elif text.is_valid_float(): values[attribute.name] = float(text)
		var problem := GeometryContract.error(values,placement,GeometryContract.marked(resolved.script,"ESTRAGON_ENTRY_2D"))
		if not problem.is_empty():
			for attribute in node.attributes:
				if attribute.name==problem.field:
					_error(problem.error,attribute.name_span)
					return
	var seen: Dictionary = {}
	var expanded := node.attributes.any(func(item): return item.kind=="spread")
	for attribute in node.attributes:
		if attribute.kind=="spread":
			attribute.type_name = "Variant"
			_node(attribute.value)
			continue
		var name := attribute.name
		var untyped: bool = properties.get(name,{}).get("source_untyped",false)
		if name=="value" and (VisualStyle.marked(resolved.script,"ESTRAGON_RADIO") or VisualStyle.marked(resolved.script,"ESTRAGON_OPTION")) and attribute.value is Model.Literal and str(attribute.value.value).is_empty():
			_error("Radio requires a nonempty String value identifier",attribute.value.span)
			return
		if VisualStyle.marked(resolved.script,"ESTRAGON_SCROLL_2D") and name in ["scroll_range","content_extent"]:
			_error("Read-only scrolling measurement: "+name,attribute.name_span)
			return
		if VisualStyle.property(name) and VisualStyle.has_api(resolved.script) and not VisualStyle.supported(resolved.script):
			_error("Shared visual styling is unsupported on this participant",attribute.name_span)
			return
		if seen.has(name):
			_error("Duplicate Node property or signal " + name, attribute.name_span)
			return
		seen[name] = true
		if name=="id":
			attribute.kind = "component-id"
			attribute.type_name = "String"
			continue
		if attribute.kind=="boolean-shorthand":
			if untyped:
				file.analysis_notes.inferred_component_contract = true
				attribute.type_name = "Variant"
				continue
			if name=="key" or signals.has(name) or not properties.has(name) or properties[name].type!=TYPE_BOOL or not NativeAttributes.writable(resolved.native,resolved.script,name,properties[name]):
				_error("Valueless attribute requires a writable native Bool property: "+name,attribute.name_span)
				return
			attribute.type_name = "bool"
			continue
		if name.begins_with("bind:"):
			_error("Authored bind:* syntax was removed; use value={direct.observable.path}",attribute.name_span)
			if not file.diagnostics.is_empty(): return
			continue
		if name=="key":
			attribute.kind = "key"
			attribute.type_name = "Variant"
			if attribute.value is Model.Literal:
				if str(attribute.value.value).is_empty(): _error("GGX key must be an integer or nonempty String",attribute.value.span)
			else: _key_expression(attribute.value)
			continue
		if signals.has(name):
			attribute.kind = "signal"
			attribute.type_name = "Callable"
			if not attribute.value is Model.GdExpression:
				_error("Node signals require a named handler/Callable expression", attribute.value.span)
				return
			var lexer := Lexer.new(file)
			var index: int = attribute.value.span.start.index + 1
			while index < attribute.value.span.end.index - 1:
				var token := lexer.next_token(index)
				if token == null: return
				if token.kind == "identifier" and token.text == "func":
					_error("Inline anonymous GGX handlers are not supported; use a named handler/Callable", token.span)
					return
				index = token.span.end.index
			_handler_signature(attribute.value,signals[name])
			if not file.diagnostics.is_empty(): return
		elif name in GridDefinition.PLACEMENT and not properties.has(name):
			attribute.kind = "placement"
			attribute.type_name = "String" if attribute.value is Model.Literal and name=="area" else "Variant"
		elif properties.has(name) and NativeAttributes.writable(resolved.native,resolved.script,name,properties[name]):
			if untyped: file.analysis_notes.inferred_component_contract = true
			attribute.type_name = "Variant" if Length.registered(resolved.script,name) or VisualStyle.registered(resolved.script,name) else _native_type(properties[name],resolved.native)
			if attribute.type_name.is_empty():
				_error("Unsupported Node property metadata: " + name, attribute.name_span)
				return
		else:
			_error("Removed layout API "+name+": use unit dimensions, grow and stretch" if name in ["flex","fill_width","fill_height","viewport_width_scale","viewport_height_scale"] else "Unknown, read-only or reserved Node property/signal " + name, attribute.name_span)
			return
		_implicit_binding(attribute,properties,signals,resolved.script)
		if not expanded and StackContract.registered(resolved.script) and attribute.value is Model.Literal:
			var message := StackContract.error(name,attribute.value.value,stack_direction,StackContract.preset(resolved.script),StackContract.grid_capable(resolved.script))
			if not message.is_empty():
				_error(message,attribute.value.span)
				return
		if not expanded and GridDefinition.marked(resolved.script) and attribute.value is Model.Literal:
			if stack_direction=="grid" and name in ["horizontal_align","vertical_align"] and attribute.value.value not in ["start","center","end","stretch"]:
				_error("Grid per-cell "+name+" requires start/center/end/stretch",attribute.value.span)
				return
			if name=="template":
				var parsed := GridDefinition.resolve(null,null,[],str(attribute.value.value))
				if parsed.has("error"):
					_error("Grid template: "+parsed.error,attribute.value.span)
					return
		if name=="align_self" and StackContract.self_registered(resolved.script) and attribute.value is Model.Literal:
			var message := StackContract.error(name,attribute.value.value,"")
			if not message.is_empty():
				_error(message,attribute.value.span)
				return
		if stack_direction=="grid" and GridDefinition.marked(resolved.script) and name in ["horizontal_align","vertical_align"] and attribute.value is Model.Literal and attribute.value.value not in ["start","center","end","stretch"]:
			_error("Grid "+name+" requires start, center, end or stretch",attribute.value.span)
			return
		var is_color := VisualStyle.registered(resolved.script,name)
		if VisualStyle.supported(resolved.script) and name=="background_texture_mode" and attribute.value is Model.Literal:
			var message := VisualStyle.surface_error(name,attribute.value.value)
			if not message.is_empty():
				_error(message,attribute.value.span)
				return
		if is_color:
			_color(attribute)
			if not file.diagnostics.is_empty(): return
		var is_length := Length.registered(resolved.script,name)
		if is_length:
			_length(attribute,Length.domain(name,resolved.script))
			if not file.diagnostics.is_empty(): return
		if attribute.value is Model.Literal:
			if is_length or is_color:
				attribute.value.kind = "string-literal"
				continue
			if attribute.type_name not in ["String", "StringName"] and not untyped:
				_error("Typed Node values require {GDScript expressions}; only strings may be quoted", attribute.value.span)
				return
			attribute.value.kind = "string-literal"
			attribute.value.type_name = "String" if untyped else attribute.type_name
		else:
			_node(attribute.value)
	var has_literal := node.children.any(func(child): return child is Model.Literal and not str(child.value).strip_edges().is_empty())
	var has_expression := node.children.any(func(child): return child is Model.GdExpression)
	var text_eligible: bool = properties.has("text") and properties.text.type==TYPE_STRING and NativeAttributes.writable(resolved.native,resolved.script,"text",properties.text)
	if has_literal or text_eligible and has_expression:
		if not text_eligible:
			_error("Literal text requires a writable String text property",node.children[0].span)
			return
		if seen.has("text"):
			_error("Text body conflicts with explicit text property",node.name_span)
			return
		for index in range(node.children.size()):
			var child = node.children[index]
			if child is Model.Component:
				_error("Text body cannot mix nested Element children; use a layout container",child.span)
				return
			if child is Model.Literal:
				var raw: String = str(child.value)
				child.value = _body_whitespace(raw)
				if raw.contains("\n"):
					var lines := raw.split("\n")
					if index>0 and node.children[index-1] is Model.GdExpression and lines[0].strip_edges().is_empty() and not str(child.value).is_empty(): child.value = " "+child.value
					if index<node.children.size()-1 and node.children[index+1] is Model.GdExpression and lines[-1].strip_edges().is_empty() and (not str(child.value).is_empty() or index>0 and node.children[index-1] is Model.GdExpression): child.value += " "
				child.kind = "string-literal"
			else:
				_node(child)
				var tokens := _expression_tokens(child)
				if tokens.size()==1 and (tokens[0].kind=="number" or tokens[0].text in ["true","false","null","NAN","INF"]):
					_error("Text body expression requires String; use explicit str(value)",child.span)
					return
				if child.parts.any(func(part): return part is Model.Component):
					_error("Text body expressions require String, not Element children",child.span)
					return
			node.text_body.append(child)
		node.children.clear()
	else:
		for index in range(node.children.size()-1,-1,-1):
			if node.children[index] is Model.Literal: node.children.remove_at(index)
	var sibling_names := {}
	for child in node.children:
		if child is Model.GdExpression:
			_node(child)
			_child_expression(child)
			continue
		if not child is Model.Component:
			_error("Node GGX children must be newly declared Node elements; expression adoption is unsupported", child.span)
			return
		_node(child)
		if child.preset==null and not GridDefinition.marked(resolved.script):
			for attribute in child.attributes:
				if attribute.kind=="placement":
					_error("GGX placement "+attribute.name+" requires a Grid parent",attribute.name_span)
					return
		if child is Model.Component and not child.attributes.any(func(item): return item.kind=="spread"):
			for attribute in child.attributes:
				if attribute.name=="name" and attribute.value is Model.Literal:
					var name: String = str(attribute.value.value)
					if sibling_names.has(name):
						_error("Duplicate declared sibling name "+name,attribute.value.span)
						return
					sibling_names[name] = true
	_static_keys(node.children,{})

func _handler_signature(expression: Model.GdExpression, event: Dictionary) -> void:
	if local_handlers.is_empty() or not (event.has("args") or event.has("arity")): return
	var tokens := _expression_tokens(expression)
	var explicit_self: bool = tokens.size()==3 and tokens[0].text=="self" and tokens[1].text=="."
	if not explicit_self and (tokens.size()!=1 or island_depth>0): return
	var name: String = tokens[-1].text
	var bounds: Dictionary = local_handlers.get(name,{})
	if bounds.is_empty(): return
	var offset: int = expression.span.start.index
	# Only certify a handler in a top-level method. A nested class or field
	# initializer can have a different receiver with the same method name.
	var in_method := false
	for token in authored_scope.tokens:
		if token.span.start.index>=offset: break
		if token.span.start.column==1: in_method = token.text=="func"
	if not in_method: return
	if not explicit_self:
		var scope: int = authored_scope._scope(offset)
		while scope>0:
			for preset in current_module.presets:
				if preset.name==name and preset.scope==scope and preset.visible<=offset: return
			for symbol in authored_scope.symbols:
				if symbol.name==name and symbol.scope==scope and symbol.span.start.index<offset: return
			scope = authored_scope.scopes[scope].parent
	var emitted: int = event.arity if event.has("arity") else event.args.size()
	if emitted<bounds.minimum or emitted>bounds.maximum:
		_error("Callable arity does not match signal %s (%d emitted, handler accepts %d–%d)" %
			[event.name,emitted,bounds.minimum,bounds.maximum],expression.span)

# Inspect only statically simultaneous children. A conditional expression's
# alternatives are validated at runtime; it must not create false duplicates.
func _static_keys(children: Array, keys: Dictionary) -> void:
	for child in children:
		if child is Model.Component:
			for attribute in child.attributes:
				if attribute.kind!="key": continue
				var literal = null
				if attribute.value is Model.Literal: literal = "s:"+str(attribute.value.value)
				else:
					var text: String = file.slice(attribute.value.span).substr(1).trim_suffix("}").strip_edges()
					if text.is_valid_int(): literal = "i:"+str(int(text))
					else:
						var tokens := _expression_tokens(attribute.value)
						if tokens.size()==1 and tokens[0].kind=="string" and not tokens[0].text.contains("\\"):
							var value: String = tokens[0].text
							var delimiter := 3 if value.begins_with(value[0].repeat(3)) else 1
							literal = "s:"+value.substr(delimiter,value.length()-delimiter*2)
				if literal==null: continue
				if keys.has(literal):
					_error("Duplicate declared sibling key "+str(literal),attribute.value.span)
					return
				keys[literal] = true
		elif child is Model.GdExpression:
			var conditional := false
			var lexer := Lexer.new(file)
			for part in child.parts:
				if not part is Model.Code: continue
				var cursor: int = part.span.start.index
				while cursor<part.span.end.index:
					var token = lexer.next_token(cursor)
					if token==null: return
					cursor = token.span.end.index
					if token.kind=="identifier" and token.text=="if": conditional = true
			if not conditional: _static_keys(child.parts,keys)

func _key_expression(expression) -> void:
	var tokens := _expression_tokens(expression)
	if tokens.is_empty(): return
	# Token kinds keep strings/comments containing constructor-looking text
	# ordinary values; never classify source by substring replacement.
	var first: String = tokens[0].text
	var invalid := false
	if tokens.size()==1:
		invalid = first in ["<element>","null","true","false",'""',"''",'""""""',"''''''"] or tokens[0].kind=="number" and first.is_valid_float() and not first.is_valid_int()
	elif tokens.size()==2 and first in ["+","-"] and tokens[1].kind=="number":
		invalid = tokens[1].text.is_valid_float() and not tokens[1].text.is_valid_int()
	elif first in ["[","{","&","<element>"]: invalid = true
	elif tokens.size()>1 and tokens[1].text=="(" and _direct_call(tokens,1):
		invalid = first in ["bool","float","StringName","Vector2","Vector3","Color","Dictionary","NodePath"]
	elif tokens.size()>3 and tokens[1].text=="." and tokens[2].text=="new" and tokens[3].text=="(" and _direct_call(tokens,3): invalid = true
	if invalid: _error("GGX key must be an integer or nonempty String",expression.span)
func _direct_call(tokens: Array, start: int) -> bool:
	var depth := 0
	for index in range(start,tokens.size()):
		if tokens[index].text=="(": depth += 1
		elif tokens[index].text==")":
			depth -= 1
			if depth==0: return index==tokens.size()-1
	return false
func _expression_tokens(expression) -> Array:
	var tokens: Array = []
	var lexer := Lexer.new(file)
	for part in expression.parts:
		if part is Model.Component:
			tokens.append({"text":"<element>","kind":"element","span":part.span})
			continue
		var cursor: int = part.span.start.index
		while cursor < part.span.end.index:
			var token = lexer.next_token(cursor)
			if token==null: return []
			cursor = token.span.end.index
			if token.kind not in ["whitespace","comment","newline","continuation"]: tokens.append({"text":token.text,"kind":token.kind,"span":token.span})
	return tokens
func _child_expression(expression) -> void:
	_child_result(_expression_tokens(expression),expression.span)
func _child_result(tokens: Array, span) -> void:
	# Result alternatives are descriptions/null/sequences; the condition remains
	# normal native GDScript. This closes the Variant ternary loophole where
	# Godot defers an int/Object conversion until gameplay.
	if tokens.size()==1 and tokens[0].text in ["<element>","null"]: return
	var depth := 0
	var conditional := -1
	var alternative := -1
	var outer_close := -1
	for index in range(tokens.size()):
		var value: String = tokens[index].text
		if value in ["(","[","{"]: depth += 1
		elif value in [")","]","}"]:
			depth -= 1
			if depth==0 and outer_close<0: outer_close = index
		elif depth==0:
			if value=="if" and conditional<0: conditional = index
			elif value=="else" and conditional>=0:
				alternative = index
				break
	if not tokens.is_empty() and tokens[0].text=="(" and outer_close==tokens.size()-1:
		_child_result(tokens.slice(1,tokens.size()-1),span)
		return
	if conditional>0 and alternative>conditional+1 and alternative<tokens.size()-1:
		_child_result(tokens.slice(0,conditional),span)
		_child_result(tokens.slice(alternative+1),span)
		return
	if tokens.size()>=2 and tokens[0].text=="[" and outer_close==tokens.size()-1:
		var begin := 1
		depth = 0
		for index in range(1,tokens.size()-1):
			var value: String = tokens[index].text
			if value in ["(","[","{"]: depth += 1
			elif value in [")","]","}"]: depth -= 1
			elif value=="," and depth==0:
				_child_result(tokens.slice(begin,index),span)
				begin = index+1
		if begin<tokens.size()-1: _child_result(tokens.slice(begin,tokens.size()-1),span)
		return
	# Unknown native expressions (locals, typed helper returns, Array.map) are
	# runtime-validated as a complete desired tree. Obvious scalar/newly-created Node
	# leaves fail at their authored span, including conditional alternatives.
	if not tokens.is_empty():
		var first: String = tokens[0].text
		var constructor: bool = tokens.size()>3 and tokens[1].text=="." and tokens[2].text=="new" and tokens[3].text=="(" and _direct_call(tokens,3)
		var scalar_call: bool = tokens.size()>1 and tokens[1].text=="(" and _direct_call(tokens,1) and first in ["int","float","bool","String","StringName","Vector2","Vector3","Color","Dictionary","NodePath"]
		if tokens[0].kind=="identifier" and first not in ["true","false"] and not scalar_call and (not constructor or resolver.aliases.get(first,"")==(Element as Script).resource_path):
			return
	_error("GGX children require Element, null, nested Arrays or borrowed scene children; scalars/newly constructed Nodes reject",tokens[0].span if not tokens.is_empty() else span)

static func _native_type(property: Dictionary, native: String = "") -> String:
	if property.type == TYPE_OBJECT:
		var type: String = str(property.get("class_name", ""))
		if "," in type: return _native_object_union(property,native,type.split(","))
		return type if not type.is_empty() else "Object"
	if property.type == TYPE_NIL: return "Variant"
	# Names are stable Variant types, not an engine-version-specific type_string API.
	return {TYPE_BOOL:"bool", TYPE_INT:"int", TYPE_FLOAT:"float", TYPE_STRING:"String", TYPE_STRING_NAME:"StringName", TYPE_VECTOR2:"Vector2", TYPE_VECTOR2I:"Vector2i", TYPE_RECT2:"Rect2", TYPE_RECT2I:"Rect2i", TYPE_VECTOR3:"Vector3", TYPE_VECTOR3I:"Vector3i", TYPE_TRANSFORM2D:"Transform2D", TYPE_VECTOR4:"Vector4", TYPE_VECTOR4I:"Vector4i", TYPE_PLANE:"Plane", TYPE_QUATERNION:"Quaternion", TYPE_AABB:"AABB", TYPE_BASIS:"Basis", TYPE_TRANSFORM3D:"Transform3D", TYPE_PROJECTION:"Projection", TYPE_COLOR:"Color", TYPE_NODE_PATH:"NodePath", TYPE_RID:"RID", TYPE_CALLABLE:"Callable", TYPE_SIGNAL:"Signal", TYPE_DICTIONARY:"Dictionary", TYPE_ARRAY:"Array", TYPE_PACKED_BYTE_ARRAY:"PackedByteArray", TYPE_PACKED_INT32_ARRAY:"PackedInt32Array", TYPE_PACKED_INT64_ARRAY:"PackedInt64Array", TYPE_PACKED_FLOAT32_ARRAY:"PackedFloat32Array", TYPE_PACKED_FLOAT64_ARRAY:"PackedFloat64Array", TYPE_PACKED_STRING_ARRAY:"PackedStringArray", TYPE_PACKED_VECTOR2_ARRAY:"PackedVector2Array", TYPE_PACKED_VECTOR3_ARRAY:"PackedVector3Array", TYPE_PACKED_COLOR_ARRAY:"PackedColorArray"}.get(property.type, "")

# ClassDB can put an Inspector list of Resource types into class_name.
# Use the setter's actual parameter when available. Godot 4.0 exposes the
# listed classes and their hierarchy but has no property-to-setter lookup.
static func _native_object_union(property: Dictionary, native: String, alternatives: PackedStringArray) -> String:
	if not native.is_empty() and ClassDB.has_method("class_get_property_setter"):
		var setter: String = ClassDB.call("class_get_property_setter",native,property.name)
		if not setter.is_empty():
			for method in ClassDB.class_get_method_list(native):
				if method.name != setter or method.args.size() != 1: continue
				var parameter: Dictionary = method.args[0]
				var type: String = str(parameter.get("class_name",""))
				if parameter.type == TYPE_OBJECT and ClassDB.class_exists(type): return type
				break
	var common := alternatives[0].strip_edges()
	for alternative in alternatives:
		var type := alternative.strip_edges()
		if not ClassDB.class_exists(type): return "Object"
		while not common.is_empty() and not ClassDB.is_parent_class(type,common):
			common = ClassDB.get_parent_class(common)
	return common if not common.is_empty() else "Object"

func _implicit_binding(attribute, properties: Dictionary, signals: Dictionary, script) -> void:
	if attribute.name!="value" or not attribute.value is Model.GdExpression: return
	if not properties.has("value") or properties.value.type not in [TYPE_BOOL,TYPE_STRING,TYPE_FLOAT,TYPE_INT] or int(properties.value.usage)&PROPERTY_USAGE_READ_ONLY: return
	var kind: int = properties.value.type
	if not properties.value.get("source_bindable",false) and not Binding.declared(script,"value",kind): return
	var args: Array = signals.get("value_changed",{}).get("args",[])
	if args.size()!=2 or args.any(func(arg): return arg.type!=kind): return
	var tokens := _expression_tokens(attribute.value)
	if tokens.size()<3 or tokens.size()%2!=1: return
	var names: Array = []
	for index in range(tokens.size()):
		if index%2==1 and tokens[index].text!="." or index%2==0 and tokens[index].kind!="identifier": return
		if index%2==0: names.append(tokens[index].text)
	attribute.kind = "binding"
	attribute.type_name = "Variant"
	attribute.binding_path = names
	attribute.binding_type = {TYPE_BOOL:"bool",TYPE_STRING:"String",TYPE_FLOAT:"float",TYPE_INT:"int"}[kind]

func _length(attribute, domain: String) -> void:
	var value = attribute.value
	if value is Model.Literal:
		var parsed := Length.parse(value.value,domain)
		if parsed.has("error"): _error(parsed.error,value.span)
		return
	var tokens := _expression_tokens(value)
	var text := ""
	if tokens.size()==1: text = tokens[0].text
	elif tokens.size()==2 and tokens[0].text in ["+","-"] and tokens[1].kind=="number": text = tokens[0].text+tokens[1].text
	if tokens.size()==1 and tokens[0].kind=="string":
		var parsed := Length.parse(text.substr(1,text.length()-2).c_unescape(),domain)
		if parsed.has("error"): _error(parsed.error,value.span)
	elif text in ["true","false","null"]:
		_error("Length requires int, float or a unit string",value.span)
	elif text in ["NAN","INF","-INF","+INF"]:
		_error("Length must be finite",value.span)
	elif text.is_valid_float():
		var parsed := Length.parse(float(text),domain)
		if parsed.has("error"): _error(parsed.error,value.span)

func _color(attribute) -> void:
	var value = attribute.value
	if value is Model.Literal:
		var parsed := VisualStyle.parse_color(value.value)
		if parsed.has("error"): _error(parsed.error,value.span)
		return
	var tokens := _expression_tokens(value)
	if tokens.size()==1 and tokens[0].kind=="string":
		var parsed := VisualStyle.parse_color(tokens[0].text.substr(1,tokens[0].text.length()-2).c_unescape())
		if parsed.has("error"): _error(parsed.error,value.span)
	elif tokens.size()==1 and (tokens[0].kind=="number" or tokens[0].text in ["true","false","null","NAN","INF"]):
		_error("Style color requires a native Color or validated hex/transparent string",value.span)

# JSX-like source line folding; inline spaces/Unicode remain ordinary String bytes.
func _body_whitespace(value: String) -> String:
	if not value.contains("\n") and not value.contains("\r"): return value
	var lines := value.replace("\r\n","\n").replace("\r","\n").replace("\t"," ").split("\n")
	var words: Array[String] = []
	for index in range(lines.size()):
		var line: String = lines[index]
		if index>0: line = line.strip_edges(true,false)
		if index<lines.size()-1: line = line.strip_edges(false,true)
		if not line.is_empty(): words.append(line)
	return " ".join(words)

func _static_radio_identities(node: Model.Component, identities: Dictionary) -> void:
	# Only unconditional native descendants. Dynamic islands/conditional branches
	# are checked together by the desired-description transaction at runtime.
	for child in node.children:
		if not child is Model.Component: continue
		var resolved: Dictionary = resolver.resolve(child.name,child.name_span)
		if resolved.is_empty(): return
		if VisualStyle.marked(resolved.script,"ESTRAGON_RADIO_GROUP"): continue
		if VisualStyle.marked(resolved.script,"ESTRAGON_RADIO"):
			if child.attributes.any(func(attribute): return attribute.kind=="spread"): continue
			for attribute in child.attributes:
				if attribute.name!="value" or not attribute.value is Model.Literal: continue
				var identity = attribute.value.value
				if identities.has(identity):
					_error("Duplicate Radio option identifier "+str(identity),attribute.value.span)
					return
				identities[identity] = true
		else: _static_radio_identities(child,identities)

func _static_option_identities(node: Model.Component, identities: Dictionary) -> void:
	# Only unconditional native descendants. Dynamic islands/conditional branches
	# are checked together by the desired-description transaction at runtime.
	for child in node.children:
		if not child is Model.Component: continue
		var resolved: Dictionary = resolver.resolve(child.name,child.name_span)
		if resolved.is_empty(): return
		if VisualStyle.marked(resolved.script,"ESTRAGON_SELECT"): continue
		if VisualStyle.marked(resolved.script,"ESTRAGON_OPTION"):
			if child.attributes.any(func(attribute): return attribute.kind=="spread"): continue
			for attribute in child.attributes:
				if attribute.name!="value" or not attribute.value is Model.Literal: continue
				var identity = attribute.value.value
				if identities.has(identity):
					_error("Duplicate Option option identifier "+str(identity),attribute.value.span)
					return
				identities[identity] = true
		else: _static_option_identities(child,identities)

func _numeric_literals(node: Model.Component, script) -> void:
	if node.attributes.any(func(attribute): return attribute.kind=="spread"): return
	var contract = preload("../runtime/node/internal/numeric_contract.gd")
	var integral: bool = contract.integer(script)
	var config: Dictionary = contract.defaults(integral)
	var unknown := {}
	var spans := {}
	for attribute in node.attributes:
		if attribute.name=="orientation" and attribute.value is Model.Literal and attribute.value.value not in ["horizontal","vertical"]:
			_error("Slider orientation requires horizontal or vertical",attribute.value.span)
			return
		if attribute.name not in contract.FIELDS: continue
		spans[attribute.name] = attribute.value.span
		if not attribute.value is Model.GdExpression: continue
		var tokens := _expression_tokens(attribute.value)
		var text := ""
		if tokens.size()==1: text = tokens[0].text
		elif tokens.size()==2 and tokens[0].text in ["+","-"] and tokens[1].kind=="number": text = tokens[0].text+tokens[1].text
		if text.is_valid_int(): config[attribute.name] = int(text)
		elif text.is_valid_float(): config[attribute.name] = float(text)
		elif text in ["NAN","INF","-INF"]: config[attribute.name] = NAN if text=="NAN" else INF
		else: unknown[attribute.name] = true
	# Validate each known field even when other values are dynamic.
	for field in spans:
		if unknown.has(field): continue
		var test: Dictionary = contract.defaults(integral)
		test[field] = config[field]
		if field=="min_value": test.max_value = maxi(config[field],100) if integral else maxf(float(config[field]),100.0)
		if field=="max_value": test.min_value = mini(config[field],0) if integral else minf(float(config[field]),0.0)
		var parsed: Dictionary = contract.configuration(test,integral,false)
		if parsed.has("error"):
			_error("Numeric "+field+": "+parsed.error,spans[field])
			return
	if unknown.has("min_value") or unknown.has("max_value") or unknown.has("step"): return
	var result: Dictionary = contract.configuration(config,integral,spans.has("value") and not unknown.has("value"))
	if result.has("error"): _error("Numeric "+result.field+": "+result.error,spans.get(result.field,node.name_span))
