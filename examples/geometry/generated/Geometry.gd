extends Node2D
const Element=preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry=preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const Box=preload("../../../addons/estragon/runtime/node/box.gd")
const HBox=preload("../../../addons/estragon/runtime/node/hbox.gd")
const VBox=preload("../../../addons/estragon/runtime/node/vbox.gd")
const Grid=preload("../../../addons/estragon/runtime/node/grid.gd")
const Text=preload("../../../addons/estragon/runtime/node/text.gd")
const Rect=preload("../../../addons/estragon/runtime/node/rect.gd")
const _GogoImport_0=preload("../../../addons/estragon/runtime/node/button.gd")
const _GogoImport_1=preload("../../../addons/estragon/runtime/node/input.gd")
const Badge=preload("Badge.gd")
signal floating_changed(previous: bool, value: bool)
var floating: bool=true:
    set(_gogo_incoming_floating):
        if is_same(floating, _gogo_incoming_floating): return
        var _gogo_previous_floating: bool = floating
        floating = _gogo_incoming_floating
        floating_changed.emit(_gogo_previous_floating, _gogo_incoming_floating)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"floating_changed")
        return floating

signal wide_changed(previous: bool, value: bool)
var wide: bool=false:
    set(_gogo_incoming_wide):
        if is_same(wide, _gogo_incoming_wide): return
        var _gogo_previous_wide: bool = wide
        wide = _gogo_incoming_wide
        wide_changed.emit(_gogo_previous_wide, _gogo_incoming_wide)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"wide_changed")
        return wide

signal offset_changed(previous: float, value: float)
var offset: float=150.0:
    set(_gogo_incoming_offset):
        if is_same(offset, _gogo_incoming_offset): return
        var _gogo_previous_offset: float = offset
        offset = _gogo_incoming_offset
        offset_changed.emit(_gogo_previous_offset, _gogo_incoming_offset)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"offset_changed")
        return offset

signal caption_changed(previous: String, value: String)
var caption: String="Retained input":
    set(_gogo_incoming_caption):
        if is_same(caption, _gogo_incoming_caption): return
        var _gogo_previous_caption: String = caption
        caption = _gogo_incoming_caption
        caption_changed.emit(_gogo_previous_caption, _gogo_incoming_caption)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"caption_changed")
        return caption

signal overrides_changed(previous: Dictionary, value: Dictionary)
var overrides: Dictionary={}:
    set(_gogo_incoming_overrides):
        if is_same(overrides, _gogo_incoming_overrides): return
        var _gogo_previous_overrides: Dictionary = overrides
        overrides = _gogo_incoming_overrides
        overrides_changed.emit(_gogo_previous_overrides, _gogo_incoming_overrides)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"overrides_changed")
        return overrides

func toggle_mode() -> void: floating=not floating
func move_badge() -> void: offset=210.0 if offset==150.0 else 150.0
func resize_panel() -> void: wide=not wide
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (Color.BLACK),
        (toggle_mode),
        (move_badge),
        (resize_panel),
        (440 if self.wide else 360),
        (130 if self.wide else 100),
        (self.floating),
        (self.offset),
        (preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root if _gogo_root != null else null, "caption", func(_gogo_source, _gogo_edit: String): _gogo_source.caption = _gogo_edit, "self.caption", (self.caption) if self != null else null, TYPE_STRING)),
        (preload("../../../addons/estragon/runtime/composition/element.gd").snapshot(self.overrides)),
        (2),
        (["1fr"])
    )

const _GOGO_DATA_TYPES_e8f89f7cbee09682 = {"floating": TYPE_BOOL,"wide": TYPE_BOOL,"offset": TYPE_FLOAT,"caption": TYPE_STRING,"overrides": TYPE_DICTIONARY,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_e8f89f7cbee09682 = {
"ordinary": ["toggle_mode", "move_badge", "resize_panel"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_e8f89f7cbee09682 = {
"caption": "String",
"floating": "bool",
"offset": "float",
"overrides": "Dictionary",
"wide": "bool"
}

const _GogoProject_0 = preload("Badge.gd")

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_e8f89f7cbee09682 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: Color,
        _gogo_value_1: Callable,
        _gogo_value_2: Callable,
        _gogo_value_3: Callable,
        _gogo_value_4: Variant,
        _gogo_value_5: Variant,
        _gogo_value_6: bool,
        _gogo_value_7: float,
        _gogo_value_8: Variant,
        _gogo_value_9: Variant,
        _gogo_value_10: Variant,
        _gogo_value_11: Variant
    ) -> _GogoElement_e8f89f7cbee09682:
        var _gogo_element_1 := _GogoElement_e8f89f7cbee09682.new(Text, {"text": "Independent geometry and application space", "color": _gogo_value_0}, {}, [], "examples/geometry/Geometry.gogo:23:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_3 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Toggle", "text": "Auto / explicit"}, {"pressed": _gogo_value_1}, [], "examples/geometry/Geometry.gogo:25:13", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Move", "text": "Move"}, {"pressed": _gogo_value_2}, [], "examples/geometry/Geometry.gogo:26:13", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Resize", "text": "Resize"}, {"pressed": _gogo_value_3}, [], "examples/geometry/Geometry.gogo:27:13", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_2 := _GogoElement_e8f89f7cbee09682.new(HBox, {"gap": "8px"}, {}, [_gogo_element_3, _gogo_element_4, _gogo_element_5], "examples/geometry/Geometry.gogo:24:9", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_7 := _GogoElement_e8f89f7cbee09682.new(Rect, {"x": "20px", "y": "10px", "width": "120px", "height": "55px", "background_color": "#bcc4cc"}, {}, [], "examples/geometry/Geometry.gogo:30:13", null, false)
        _gogo_element_7.resolve_bindings()
        var _gogo_element_8 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Overlap", "x": "80px", "y": "30px", "width": "120px", "height": "40px", "text": "Overlap"}, {}, [], "examples/geometry/Geometry.gogo:31:13", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_6 := _GogoElement_e8f89f7cbee09682.new(Box, {"name": "Neutral", "width": _gogo_value_4, "height": _gogo_value_5, "padding": "10px", "border_width": "2px", "border_color": "#808890"}, {}, [_gogo_element_7, _gogo_element_8], "examples/geometry/Geometry.gogo:29:9", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_10 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "A", "width": "80px", "text": "A"}, {}, [], "examples/geometry/Geometry.gogo:34:13", null, false)
        _gogo_element_10.resolve_bindings()
        var _gogo_element_11 := _GogoElement_e8f89f7cbee09682.new(_GogoProject_0, {"name": "Badge", "floating": _gogo_value_6, "offset": _gogo_value_7}, {}, [], "examples/geometry/Geometry.gogo:35:13", null, false)
        _gogo_element_11.resolve_bindings()
        var _gogo_element_12 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_1, {"name": "Editor", "width": "180px", "value": _gogo_value_8}, {}, [], "examples/geometry/Geometry.gogo:36:13", null, false)
        _gogo_element_12.origins["value"] = "examples/geometry/Geometry.gogo:36:48"
        _gogo_element_12.resolve_bindings()
        var _gogo_element_9 := _GogoElement_e8f89f7cbee09682.new(HBox, {"name": "Row", "width": "440px", "height": "70px", "padding": "10px", "gap": "10px"}, {}, [_gogo_element_10, _gogo_element_11, _gogo_element_12], "examples/geometry/Geometry.gogo:33:9", null, false)
        _gogo_element_9.resolve_bindings()
        var _gogo_element_14 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {}, {}, [], "examples/geometry/Geometry.gogo:39:13", null, false)
        _gogo_element_14.expand([["name", "Cross", "examples/geometry/Geometry.gogo:39:21"], ["x", "100px", "examples/geometry/Geometry.gogo:39:34"], ["width", "130px", "examples/geometry/Geometry.gogo:39:44"], ["height", "40px", "examples/geometry/Geometry.gogo:39:58"], ["text", "Local X", "examples/geometry/Geometry.gogo:39:72"], [null, _gogo_value_9, "examples/geometry/Geometry.gogo:39:87"]])
        _gogo_element_14.resolve_bindings()
        var _gogo_element_15 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Next", "width": "130px", "height": "40px", "text": "Next row"}, {}, [], "examples/geometry/Geometry.gogo:40:13", null, false)
        _gogo_element_15.resolve_bindings()
        var _gogo_element_13 := _GogoElement_e8f89f7cbee09682.new(VBox, {"name": "Column", "width": "440px", "height": "100px", "gap": "8px"}, {}, [_gogo_element_14, _gogo_element_15], "examples/geometry/Geometry.gogo:38:9", null, false)
        _gogo_element_13.resolve_bindings()
        var _gogo_element_17 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"width": "120px", "text": "Line A"}, {}, [], "examples/geometry/Geometry.gogo:43:13", null, false)
        _gogo_element_17.resolve_bindings()
        var _gogo_element_18 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"y": "12px", "width": "120px", "text": "Own Y"}, {}, [], "examples/geometry/Geometry.gogo:43:50", null, false)
        _gogo_element_18.resolve_bindings()
        var _gogo_element_19 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"width": "120px", "text": "Line B"}, {}, [], "examples/geometry/Geometry.gogo:43:95", null, false)
        _gogo_element_19.resolve_bindings()
        var _gogo_element_16 := _GogoElement_e8f89f7cbee09682.new(Box, {"name": "Wrap", "direction": "row", "wrap": true, "width": "280px", "column_gap": "8px", "row_gap": "8px"}, {}, [_gogo_element_17, _gogo_element_18, _gogo_element_19], "examples/geometry/Geometry.gogo:42:9", null, false)
        _gogo_element_16.resolve_bindings()
        var _gogo_element_21 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Partial", "x": "20px", "height": "40px", "text": "Cell Y"}, {}, [], "examples/geometry/Geometry.gogo:46:13", null, false)
        _gogo_element_21.resolve_bindings()
        var _gogo_element_22 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Cell", "height": "40px", "text": "Cell"}, {}, [], "examples/geometry/Geometry.gogo:47:13", null, false)
        _gogo_element_22.resolve_bindings()
        var _gogo_element_23 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Overlay", "x": "50%", "y": "40px", "width": "120px", "height": "40px", "text": "No cell"}, {}, [], "examples/geometry/Geometry.gogo:48:13", null, false)
        _gogo_element_23.resolve_bindings()
        var _gogo_element_20 := _GogoElement_e8f89f7cbee09682.new(Grid, {"name": "Grid", "width": "360px", "height": "80px", "columns": _gogo_value_10, "rows": _gogo_value_11, "padding": "10px", "column_gap": "8px"}, {}, [_gogo_element_21, _gogo_element_22, _gogo_element_23], "examples/geometry/Geometry.gogo:45:9", null, false)
        _gogo_element_20.resolve_bindings()
        var _gogo_element_25 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Local", "x": "320px", "y": "200px", "width": "110px", "height": "40px", "text": "Local"}, {}, [], "examples/geometry/Geometry.gogo:51:13", null, false)
        _gogo_element_25.resolve_bindings()
        var _gogo_element_26 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "Pinned", "x": "@80px", "y": "200px", "width": "110px", "height": "40px", "text": "App X"}, {}, [], "examples/geometry/Geometry.gogo:52:13", null, false)
        _gogo_element_26.resolve_bindings()
        var _gogo_element_24 := _GogoElement_e8f89f7cbee09682.new(Box, {"name": "Scroll", "width": "280px", "height": "120px", "horizontal_scroll": true, "vertical_scroll": true, "clip_content": true, "padding": "10px", "border_width": "2px", "border_color": "#808890"}, {}, [_gogo_element_25, _gogo_element_26], "examples/geometry/Geometry.gogo:50:9", null, false)
        _gogo_element_24.resolve_bindings()
        var _gogo_element_27 := _GogoElement_e8f89f7cbee09682.new(_GogoImport_0, {"name": "HUD", "x": "@75%", "y": "@12px", "width": "@20%", "text": "App HUD"}, {}, [], "examples/geometry/Geometry.gogo:54:9", null, false)
        _gogo_element_27.resolve_bindings()
        var _gogo_element_0 := _GogoElement_e8f89f7cbee09682.new(Entry, {"name": "UI", "direction": "column", "width": "100%", "height": "100%", "padding": "16px", "gap": "10px", "background_color": "#f2f3f4"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_6, _gogo_element_9, _gogo_element_13, _gogo_element_16, _gogo_element_20, _gogo_element_24, _gogo_element_27], "examples/geometry/Geometry.gogo:22:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
