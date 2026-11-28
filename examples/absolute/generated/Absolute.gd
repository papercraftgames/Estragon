extends Node2D
const Element=preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry=preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const Box=preload("../../../addons/estragon/runtime/node/box.gd")
const Grid=preload("../../../addons/estragon/runtime/node/grid.gd")
const Text=preload("../../../addons/estragon/runtime/node/text.gd")
const _GogoImport_0=preload("../../../addons/estragon/runtime/node/button.gd")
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

signal offset_changed(previous: float, value: float)
var offset: float=110.0:
    set(_gogo_incoming_offset):
        if is_same(offset, _gogo_incoming_offset): return
        var _gogo_previous_offset: float = offset
        offset = _gogo_incoming_offset
        offset_changed.emit(_gogo_previous_offset, _gogo_incoming_offset)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"offset_changed")
        return offset

signal override_props_changed(previous: Dictionary, value: Dictionary)
var override_props: Dictionary={"absolute":true}:
    set(_gogo_incoming_override_props):
        if is_same(override_props, _gogo_incoming_override_props): return
        var _gogo_previous_override_props: Dictionary = override_props
        override_props = _gogo_incoming_override_props
        override_props_changed.emit(_gogo_previous_override_props, _gogo_incoming_override_props)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"override_props_changed")
        return override_props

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

func toggle_mode() -> void: floating=not floating
func move_badge() -> void: offset=150.0 if offset==110.0 else 110.0
func resize_panel() -> void: wide=not wide
func build_view() -> Element:
    return _GogoFactories_0._gogo_build_0(
        (Color("#202428")),
        (toggle_mode),
        (move_badge),
        (resize_panel),
        (440 if self.wide else 360),
        (140 if self.wide else 100),
        (self.floating),
        (self.offset),
        (preload("../../../addons/estragon/runtime/composition/element.gd").snapshot(self.override_props)),
        (2),
        (["1fr"]),
        (Color.BLACK),
        (Color.BLACK),
        (Color.BLACK)
    )

const _GOGO_DATA_TYPES_8b83f02eff7a9114 = {"floating": TYPE_BOOL,"offset": TYPE_FLOAT,"override_props": TYPE_DICTIONARY,"wide": TYPE_BOOL,}

const _GOGO_RENDER_FUNCTIONS_8b83f02eff7a9114 = {
"ordinary": ["toggle_mode", "move_badge", "resize_panel"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_8b83f02eff7a9114 = {
"floating": "bool",
"offset": "float",
"override_props": "Dictionary",
"wide": "bool"
}

const _GogoProject_0 = preload("Badge.gd")

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)


class _GogoFactories_0:
    const _GogoElement_0 = preload("../../../addons/estragon/runtime/composition/element.gd")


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
        _gogo_value_11: Color,
        _gogo_value_12: Color,
        _gogo_value_13: Color
    ) -> _GogoElement_0:
        var _gogo_element_1 := _GogoElement_0.new(Text, {"text": "Absolute positioning", "color": _gogo_value_0}, {}, [], "examples/absolute/Absolute.gogo:18:9", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_3 := _GogoElement_0.new(_GogoImport_0, {"name": "Toggle", "text": "Toggle flow"}, {"pressed": _gogo_value_1}, [], "examples/absolute/Absolute.gogo:20:13", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_0.new(_GogoImport_0, {"name": "Move", "text": "Move badge"}, {"pressed": _gogo_value_2}, [], "examples/absolute/Absolute.gogo:21:13", null, false)
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_0.new(_GogoImport_0, {"name": "Resize", "text": "Resize panel"}, {"pressed": _gogo_value_3}, [], "examples/absolute/Absolute.gogo:22:13", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_2 := _GogoElement_0.new(Box, {"name": "Controls", "gap": "8px"}, {}, [_gogo_element_3, _gogo_element_4, _gogo_element_5], "examples/absolute/Absolute.gogo:19:9", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_7 := _GogoElement_0.new(_GogoImport_0, {"name": "FlowA", "text": "Flow A", "width": "80px", "height": "32px"}, {}, [], "examples/absolute/Absolute.gogo:25:13", null, false)
        _gogo_element_7.resolve_bindings()
        var _gogo_element_8 := _GogoElement_0.new(_GogoProject_0, {"name": "Badge", "floating": _gogo_value_6, "offset": _gogo_value_7}, {}, [], "examples/absolute/Absolute.gogo:26:13", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_9 := _GogoElement_0.new(_GogoImport_0, {"name": "FlowB", "text": "Flow B", "width": "80px", "height": "32px"}, {}, [], "examples/absolute/Absolute.gogo:27:13", null, false)
        _gogo_element_9.resolve_bindings()
        var _gogo_element_10 := _GogoElement_0.new(_GogoImport_0, {}, {}, [], "examples/absolute/Absolute.gogo:28:13", null, false)
        _gogo_element_10.expand([["name", "Probe", "examples/absolute/Absolute.gogo:28:21"], ["x", "10px", "examples/absolute/Absolute.gogo:28:34"], ["y", "50px", "examples/absolute/Absolute.gogo:28:43"], ["height", "32px", "examples/absolute/Absolute.gogo:28:52"], ["text", "Overlay", "examples/absolute/Absolute.gogo:28:66"], [null, _gogo_value_8, "examples/absolute/Absolute.gogo:28:81"]])
        _gogo_element_10.resolve_bindings()
        var _gogo_element_6 := _GogoElement_0.new(Box, {"name": "Panel", "width": _gogo_value_4, "height": _gogo_value_5, "padding": "12px", "border_width": "2px", "border_color": "#808890", "background_color": "#e0e4e8", "gap": "10px"}, {}, [_gogo_element_7, _gogo_element_8, _gogo_element_9, _gogo_element_10], "examples/absolute/Absolute.gogo:24:9", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_12 := _GogoElement_0.new(Text, {"text": "Cell A", "color": _gogo_value_11}, {}, [], "examples/absolute/Absolute.gogo:31:13", null, false)
        _gogo_element_12.resolve_bindings()
        var _gogo_element_13 := _GogoElement_0.new(Text, {"text": "Cell B", "color": _gogo_value_12}, {}, [], "examples/absolute/Absolute.gogo:31:55", null, false)
        _gogo_element_13.resolve_bindings()
        var _gogo_element_14 := _GogoElement_0.new(_GogoImport_0, {"name": "Overlay", "absolute": true, "x": "50%", "y": "50%", "width": "100px", "height": "30px", "text": "Grid"}, {}, [], "examples/absolute/Absolute.gogo:32:13", null, false)
        _gogo_element_14.resolve_bindings()
        var _gogo_element_11 := _GogoElement_0.new(Grid, {"name": "Grid", "width": "360px", "height": "90px", "columns": _gogo_value_9, "rows": _gogo_value_10, "gap": "8px", "padding": "10px", "border_width": "2px", "border_color": "#808890"}, {}, [_gogo_element_12, _gogo_element_13, _gogo_element_14], "examples/absolute/Absolute.gogo:30:9", null, false)
        _gogo_element_11.resolve_bindings()
        var _gogo_element_16 := _GogoElement_0.new(Text, {"text": "Scroll to the floating button", "color": _gogo_value_13}, {}, [], "examples/absolute/Absolute.gogo:35:13", null, false)
        _gogo_element_16.resolve_bindings()
        var _gogo_element_17 := _GogoElement_0.new(_GogoImport_0, {"name": "Floating", "absolute": true, "x": "300px", "y": "180px", "width": "110px", "height": "32px", "text": "Scroll"}, {}, [], "examples/absolute/Absolute.gogo:36:13", null, false)
        _gogo_element_17.resolve_bindings()
        var _gogo_element_15 := _GogoElement_0.new(Box, {"name": "Scroll", "width": "260px", "height": "120px", "horizontal_scroll": true, "vertical_scroll": true, "clip_content": true, "padding": "10px", "border_width": "2px", "border_color": "#808890"}, {}, [_gogo_element_16, _gogo_element_17], "examples/absolute/Absolute.gogo:34:9", null, false)
        _gogo_element_15.resolve_bindings()
        var _gogo_element_18 := _GogoElement_0.new(_GogoImport_0, {"name": "HUD", "absolute": true, "x": "75%", "y": "18px", "text": "Local HUD"}, {}, [], "examples/absolute/Absolute.gogo:38:9", null, false)
        _gogo_element_18.resolve_bindings()
        var _gogo_element_0 := _GogoElement_0.new(Entry, {"name": "UI", "width": "100%", "height": "100%", "direction": "column", "padding": "16px", "gap": "12px", "background_color": "#f2f3f4"}, {}, [_gogo_element_1, _gogo_element_2, _gogo_element_6, _gogo_element_11, _gogo_element_15, _gogo_element_18], "examples/absolute/Absolute.gogo:17:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
