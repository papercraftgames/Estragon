extends Node2D
const Element=preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry=preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const Box=preload("../../../addons/estragon/runtime/node/box.gd")
const Rect=preload("../../../addons/estragon/runtime/node/rect.gd")
const _GogoImport_0=preload("../../../addons/estragon/runtime/node/button.gd")
const _GogoImport_1=preload("../../../addons/estragon/runtime/node/input.gd")
const Text=preload("../../../addons/estragon/runtime/node/text.gd")
const Badge=preload("Badge.gd")
signal long_text_changed(previous: bool, value: bool)
var long_text: bool=false:
    set(_gogo_incoming_long_text):
        if is_same(long_text, _gogo_incoming_long_text): return
        var _gogo_previous_long_text: bool = long_text
        long_text = _gogo_incoming_long_text
        long_text_changed.emit(_gogo_previous_long_text, _gogo_incoming_long_text)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"long_text_changed")
        return long_text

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

signal anchored_changed(previous: bool, value: bool)
var anchored: bool=true:
    set(_gogo_incoming_anchored):
        if is_same(anchored, _gogo_incoming_anchored): return
        var _gogo_previous_anchored: bool = anchored
        anchored = _gogo_incoming_anchored
        anchored_changed.emit(_gogo_previous_anchored, _gogo_incoming_anchored)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"anchored_changed")
        return anchored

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

signal invalid_changed(previous: Dictionary, value: Dictionary)
var invalid: Dictionary={}:
    set(_gogo_incoming_invalid):
        if is_same(invalid, _gogo_incoming_invalid): return
        var _gogo_previous_invalid: Dictionary = invalid
        invalid = _gogo_incoming_invalid
        invalid_changed.emit(_gogo_previous_invalid, _gogo_incoming_invalid)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"invalid_changed")
        return invalid

signal natural_content_changed(previous: bool, value: bool)
var natural_content: bool=true:
    set(_gogo_incoming_natural_content):
        if is_same(natural_content, _gogo_incoming_natural_content): return
        var _gogo_previous_natural_content: bool = natural_content
        natural_content = _gogo_incoming_natural_content
        natural_content_changed.emit(_gogo_previous_natural_content, _gogo_incoming_natural_content)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"natural_content_changed")
        return natural_content

signal natural_app_changed(previous: bool, value: bool)
var natural_app: bool=false:
    set(_gogo_incoming_natural_app):
        if is_same(natural_app, _gogo_incoming_natural_app): return
        var _gogo_previous_natural_app: bool = natural_app
        natural_app = _gogo_incoming_natural_app
        natural_app_changed.emit(_gogo_previous_natural_app, _gogo_incoming_natural_app)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"natural_app_changed")
        return natural_app

var clicks: int=0
func rename() -> void: long_text=not long_text
func resize_panel() -> void: wide=not wide
func reset_edges() -> void: anchored=not anchored
func pressed() -> void: clicks+=1
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (Color.BLACK),
        (rename),
        (resize_panel),
        (reset_edges),
        (520 if self.wide else 420),
        (300 if self.wide else 240),
        (20 if self.anchored else "auto"),
        (12 if self.anchored else "auto"),
        ("Settings and account" if self.long_text else "Settings"),
        (pressed),
        (preload("../../../addons/estragon/runtime/composition/element.gd").snapshot(self.invalid)),
        (Color.BLACK),
        (preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root if _gogo_root != null else null, "caption", func(_gogo_source, _gogo_edit: String): _gogo_source.caption = _gogo_edit, "self.caption", (self.caption) if self != null else null, TYPE_STRING)),
        ("Transparent longer label" if self.long_text else "Badge"),
        ("@16px" if self.natural_app else "10px"),
        (12),
        (pressed),
        (_GogoFactories_0._gogo_build_1() if self.natural_content else null),
        (pressed)
    )

const _GOGO_DATA_TYPES_1500f4f8194550e7 = {"long_text": TYPE_BOOL,"wide": TYPE_BOOL,"anchored": TYPE_BOOL,"caption": TYPE_STRING,"invalid": TYPE_DICTIONARY,"natural_content": TYPE_BOOL,"natural_app": TYPE_BOOL,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_1500f4f8194550e7 = {
"ordinary": ["rename", "resize_panel", "reset_edges", "pressed"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_1500f4f8194550e7 = {
"anchored": "bool",
"caption": "String",
"invalid": "Dictionary",
"long_text": "bool",
"natural_app": "bool",
"natural_content": "bool",
"wide": "bool"
}

const _GogoProject_0 = preload("Badge.gd")

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)

const _GogoElement_1500f4f8194550e7 = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(
        _gogo_value_0: Color,
        _gogo_value_1: Callable,
        _gogo_value_2: Callable,
        _gogo_value_3: Callable,
        _gogo_value_4: Variant,
        _gogo_value_5: Variant,
        _gogo_value_6: Variant,
        _gogo_value_7: Variant,
        _gogo_value_8: String,
        _gogo_value_9: Callable,
        _gogo_value_10: Variant,
        _gogo_value_11: Color,
        _gogo_value_12: Variant,
        _gogo_value_13: String,
        _gogo_value_14: Variant,
        _gogo_value_15: int,
        _gogo_value_16: Callable,
        _gogo_value_17: Variant,
        _gogo_value_18: Callable
    ) -> _GogoElement_1500f4f8194550e7:
        var _gogo_element_1 := _GogoElement_1500f4f8194550e7.new(Text, {"text": "Independent edge anchors", "color": _gogo_value_0}, {}, [], "examples/edges/Edges.gogo:24:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_3 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "Rename", "text": "Change label"}, {"pressed": _gogo_value_1}, [], "examples/edges/Edges.gogo:26:13", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "Resize", "text": "Resize"}, {"pressed": _gogo_value_2}, [], "examples/edges/Edges.gogo:27:13", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "Reset", "text": "Auto / edges"}, {"pressed": _gogo_value_3}, [], "examples/edges/Edges.gogo:28:13", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_2 := _GogoElement_1500f4f8194550e7.new(Box, {"direction": "row", "gap": "8px"}, {}, [_gogo_element_3, _gogo_element_4, _gogo_element_5], "examples/edges/Edges.gogo:25:9", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_7 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {}, {}, [], "examples/edges/Edges.gogo:31:13", null, false)
        _gogo_element_7.expand([["name", "Settings", "examples/edges/Edges.gogo:31:21"], ["right", _gogo_value_6, "examples/edges/Edges.gogo:31:37"], ["top", _gogo_value_7, "examples/edges/Edges.gogo:31:77"], ["text", _gogo_value_8, "examples/edges/Edges.gogo:31:115"], ["pressed", _gogo_value_9, "examples/edges/Edges.gogo:31:179"], [null, _gogo_value_10, "examples/edges/Edges.gogo:31:197"]])
        _gogo_element_7.resolve_bindings()
        var _gogo_element_8 := _GogoElement_1500f4f8194550e7.new(Text, {"name": "Status", "left": "16px", "bottom": "16px", "text": "Local left / bottom", "color": _gogo_value_11}, {}, [], "examples/edges/Edges.gogo:32:13", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_10 := _GogoElement_1500f4f8194550e7.new(_GogoImport_1, {"name": "Editor", "width": "100%", "value": _gogo_value_12}, {}, [], "examples/edges/Edges.gogo:34:17", null, false)
        _gogo_element_10.origins["value"] = "examples/edges/Edges.gogo:34:51"
        _gogo_element_10.resolve_bindings()
        var _gogo_element_9 := _GogoElement_1500f4f8194550e7.new(Box, {"name": "Fill", "left": "20px", "right": "20px", "top": "80px", "bottom": "50px", "padding": "8px", "border_width": "1px", "border_color": "#b0b8c0"}, {}, [_gogo_element_10], "examples/edges/Edges.gogo:33:13", null, false)
        _gogo_element_9.resolve_bindings()
        var _gogo_element_6 := _GogoElement_1500f4f8194550e7.new(Box, {"name": "Panel", "width": _gogo_value_4, "height": _gogo_value_5, "padding": "20px", "border_width": "5px", "border_color": "#808890"}, {}, [_gogo_element_7, _gogo_element_8, _gogo_element_9], "examples/edges/Edges.gogo:30:9", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_12 := _GogoElement_1500f4f8194550e7.new(_GogoProject_0, {"name": "Badge", "label": _gogo_value_13}, {}, [], "examples/edges/Edges.gogo:38:13", null, false)
        _gogo_element_12.resolve_bindings()
        var _gogo_element_11 := _GogoElement_1500f4f8194550e7.new(Box, {"name": "BadgePanel", "width": "420px", "height": "100px", "padding": "10px", "border_width": "2px", "border_color": "#808890"}, {}, [_gogo_element_12], "examples/edges/Edges.gogo:37:9", null, false)
        _gogo_element_11.resolve_bindings()
        var _gogo_element_14 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "Local", "right": "-180px", "bottom": "-120px", "width": "100px", "height": "40px", "text": "Local end"}, {}, [], "examples/edges/Edges.gogo:41:13", null, false)
        _gogo_element_14.resolve_bindings()
        var _gogo_element_15 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "Pinned", "left": "@80px", "bottom": "-120px", "width": "100px", "height": "40px", "text": "App / local"}, {}, [], "examples/edges/Edges.gogo:42:13", null, false)
        _gogo_element_15.resolve_bindings()
        var _gogo_element_13 := _GogoElement_1500f4f8194550e7.new(Box, {"name": "Scroll", "width": "280px", "height": "140px", "horizontal_scroll": true, "vertical_scroll": true, "clip_content": true, "border_width": "2px", "padding": "10px", "border_color": "#808890"}, {}, [_gogo_element_14, _gogo_element_15], "examples/edges/Edges.gogo:40:9", null, false)
        _gogo_element_13.resolve_bindings()
        var _gogo_element_17 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "NaturalButton", "right": "20px", "bottom": _gogo_value_14, "min_width": "80px", "min_height": "30px", "padding": "0px", "font_size": _gogo_value_15, "text": "Auto"}, {"pressed": _gogo_value_16}, [], "examples/edges/Edges.gogo:46:13", null, false)
        _gogo_element_17.resolve_bindings()
        var _gogo_element_18 := _GogoElement_1500f4f8194550e7.new(Box, {"name": "NaturalFill", "left": "10px", "right": "20px", "top": "5px", "bottom": "15px"}, {}, [_gogo_value_17], "examples/edges/Edges.gogo:47:13", null, false)
        _gogo_element_18.resolve_bindings()
        var _gogo_element_16 := _GogoElement_1500f4f8194550e7.new(Box, {"name": "Natural", "width": "100%", "background_color": "#d5e8e2"}, {}, [_gogo_element_17, _gogo_element_18], "examples/edges/Edges.gogo:45:9", null, false)
        _gogo_element_16.resolve_bindings()
        var _gogo_element_19 := _GogoElement_1500f4f8194550e7.new(_GogoImport_0, {"name": "Help", "right": "@16px", "bottom": "@16px", "text": "Application Help"}, {"pressed": _gogo_value_18}, [], "examples/edges/Edges.gogo:51:9", null, false)
        _gogo_element_19.resolve_bindings()
        var _gogo_element_0 := _GogoElement_1500f4f8194550e7.new(Entry, {"name": "UI", "width": "100%", "height": "100%", "padding": "16px", "direction": "column", "gap": "12px", "background_color": "#f2f3f4"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_6, _gogo_element_11, _gogo_element_13, _gogo_element_16, _gogo_element_19], "examples/edges/Edges.gogo:23:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_1() -> _GogoElement_1500f4f8194550e7:
        var _gogo_element_0 := _GogoElement_1500f4f8194550e7.new(Rect, {"name": "NaturalContent", "width": "80px", "height": "30px", "background_color": "#32866b"}, {}, [], "examples/edges/Edges.gogo:48:18", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
