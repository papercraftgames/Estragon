@tool
class_name EstragonText
extends "component_2d.gd"
## Godot TextParagraph owns shaping, fallback, bidi and line breaking.
@export var text: String = "":
	set(value):
		if text == value: return
		text = value
		_content_changed()
@export var font: Font = ThemeDB.fallback_font:
	set(value):
		if value == null or value == font: return
		_disconnect_font()
		font = value
		_connect_font()
		_content_changed()
@export var font_size: int = 20:
	set(value):
		if value <= 0 or value == font_size: return
		font_size = value
		_content_changed()
@export var color := Color.WHITE:
	set(value):
		if color == value: return
		color = value
		queue_redraw()
@export_enum("Off", "Arbitrary", "Word", "Word Smart") var autowrap_mode: int = TextServer.AUTOWRAP_OFF:
	set(value):
		if value not in [0,1,2,3] or value == autowrap_mode: return
		autowrap_mode = value
		_content_changed()
@export_enum("Auto:0", "Left-to-right:1", "Right-to-left:2") var text_direction: int = TextServer.DIRECTION_AUTO:
	set(value):
		if value not in [0,1,2] or value == text_direction: return
		text_direction = value
		_content_changed()
@export var language: String = "":
	set(value):
		if language == value: return
		language = value
		_content_changed()
@export_enum("Left", "Center", "Right", "Fill") var horizontal_alignment: int = HORIZONTAL_ALIGNMENT_LEFT:
	set(value):
		if value not in [0,1,2,3] or value == horizontal_alignment: return
		horizontal_alignment = value
		_content_changed()
@export var localize: bool = true:
	set(value):
		if localize == value: return
		localize = value
		_content_changed()
# Keep the natural paragraph and the last constrained paragraph. Draw reuses
# measured native data; unrelated layout/draw invalidations never reshape text.
var _natural: TextParagraph
var _constrained: TextParagraph
var _paragraph_width := -1.0
var _shape_count := 0
var _reflow_count := 0

func _enter_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	_connect_font()
	# Detached resources/locales may have changed while unsubscribed.
	_content_changed()
	super._enter_tree()
func _exit_tree() -> void:
	if PresentationHosts.in_presentation_move(self): return
	_disconnect_font()
	super._exit_tree()
func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_TRANSLATION_CHANGED: _content_changed()
func _connect_font() -> void:
	if is_inside_tree() and font != null and not font.changed.is_connected(_content_changed): font.changed.connect(_content_changed)
func _disconnect_font() -> void:
	if font != null and font.changed.is_connected(_content_changed): font.changed.disconnect(_content_changed)
func _content_changed() -> void:
	_natural = null
	_constrained = null
	_paragraph_width = -1
	_changed()
	queue_redraw()
func get_display_text() -> String:
	return tr(text) if localize else text
func _make_paragraph() -> TextParagraph:
	var paragraph := TextParagraph.new()
	paragraph.direction = text_direction
	paragraph.alignment = horizontal_alignment
	paragraph.break_flags = TextServer.BREAK_MANDATORY
	if autowrap_mode == TextServer.AUTOWRAP_ARBITRARY: paragraph.break_flags |= TextServer.BREAK_GRAPHEME_BOUND
	elif autowrap_mode == TextServer.AUTOWRAP_WORD: paragraph.break_flags |= TextServer.BREAK_WORD_BOUND
	elif autowrap_mode == TextServer.AUTOWRAP_WORD_SMART: paragraph.break_flags |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(get_display_text(),font,font_size,language if not language.is_empty() else TranslationServer.get_locale())
	_shape_count += 1
	return paragraph
func _paragraph(width: float = -1) -> TextParagraph:
	if _natural == null: _natural = _make_paragraph()
	if width < 0: return _natural
	if _constrained == null: _constrained = _make_paragraph()
	if width != _paragraph_width:
		# TextParagraph treats negative as unbounded. A zero content rectangle
		# still has a finite intrinsic height but is never painted.
		_constrained.width = maxf(0,width)
		_paragraph_width = width
		_reflow_count += 1
	return _constrained
func _paragraph_size(paragraph: TextParagraph) -> Vector2:
	return Vector2(0,font.get_height(font_size)) if get_display_text().is_empty() else paragraph.get_size()
func _measure_label() -> Vector2:
	return _paragraph_size(_paragraph())
func _label_inset() -> float:
	return 0.0
func _measure_native() -> Vector2:
	return _measure_label()
func _measure_constrained_native(width: float) -> Vector2:
	var natural := _measure_native()
	if autowrap_mode == TextServer.AUTOWRAP_OFF or width < 0 or text.is_empty(): return natural
	var label := _paragraph_size(_paragraph(maxf(0,width-_label_inset())))
	return Vector2(label.x+_label_inset(),maxf(label.y,_label_min_height()))
func _label_min_height() -> float:
	return 0.0
func _layout_options() -> Dictionary:
	var options := super._layout_options()
	options["width_dependent"] = autowrap_mode != TextServer.AUTOWRAP_OFF
	return options
func apply_layout_size(size: Vector3) -> void:
	super.apply_layout_size(size)
	queue_redraw()
func _draw_label(offset: Vector2 = Vector2.ZERO, tint: Color = Color.WHITE) -> void:
	var width := maxf(0,get_content_rect().size.x-_label_inset())
	_paragraph(width if autowrap_mode != TextServer.AUTOWRAP_OFF or horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT else -1).draw(get_canvas_item(),offset,color*tint)
func _draw_label_size() -> Vector2:
	return _paragraph_size(_paragraph(maxf(0,get_content_rect().size.x-_label_inset()) if autowrap_mode != TextServer.AUTOWRAP_OFF else -1))
func get_text_layout_stats() -> Dictionary:
	return {"shapes":_shape_count,"reflows":_reflow_count}
func get_label_origin() -> Vector2:
	return get_content_rect().position
func _draw() -> void:
	if get_content_rect().size.x <= 0 or get_content_rect().size.y <= 0: return
	_draw_label(get_label_origin())
