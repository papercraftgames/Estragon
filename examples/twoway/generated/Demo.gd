
extends Node2D
const Model = preload("res://examples/twoway/generated/Model.gd")
const Element = preload("../../../addons/estragon/runtime/composition/element.gd")
const Entry = preload("../../../addons/estragon/runtime/node/estragon_2d.gd")
const Box = preload("../../../addons/estragon/runtime/node/vbox.gd")
const Toggle = preload("../../../addons/estragon/runtime/node/toggle.gd")
const Text = preload("../../../addons/estragon/runtime/node/text.gd")
const Action = preload("../../../addons/estragon/runtime/node/button.gd")
const Row = preload("res://examples/twoway/generated/Row.gd")
signal model_changed(previous: Model, value: Model)
var model: Model = preload("../../../addons/estragon/runtime/data/state.tres").value(Model.new(), Model, null, "examples/twoway/Demo.gogo:11:5"):
    set(_gogo_incoming_model):
        if is_same(model, _gogo_incoming_model): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_model): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_model: Model = model
        model = _gogo_incoming_model
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            model_changed.emit(_gogo_previous_model, _gogo_incoming_model)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"model_changed")
        return model

signal enabled_changed(previous: bool, value: bool)
var enabled: bool = false:
    set(_gogo_incoming_enabled):
        if is_same(enabled, _gogo_incoming_enabled): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_enabled): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_enabled: bool = enabled
        enabled = _gogo_incoming_enabled
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            enabled_changed.emit(_gogo_previous_enabled, _gogo_incoming_enabled)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"enabled_changed")
        return enabled

signal show_row_changed(previous: bool, value: bool)
var show_row: bool = true:
    set(_gogo_incoming_show_row):
        if is_same(show_row, _gogo_incoming_show_row): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_show_row): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_show_row: bool = show_row
        show_row = _gogo_incoming_show_row
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            show_row_changed.emit(_gogo_previous_show_row, _gogo_incoming_show_row)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"show_row_changed")
        return show_row

signal reverse_changed(previous: bool, value: bool)
var reverse: bool = false:
    set(_gogo_incoming_reverse):
        if is_same(reverse, _gogo_incoming_reverse): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_reverse): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_reverse: bool = reverse
        reverse = _gogo_incoming_reverse
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            reverse_changed.emit(_gogo_previous_reverse, _gogo_incoming_reverse)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"reverse_changed")
        return reverse

signal revision_changed(previous: int, value: int)
var revision: int = 0:
    set(_gogo_incoming_revision):
        if is_same(revision, _gogo_incoming_revision): return
        if not preload("../../../addons/estragon/runtime/data/state.tres").can_attach(self, _gogo_incoming_revision): push_error("Cyclic Gogo data assignment"); return
        var _gogo_previous_revision: int = revision
        revision = _gogo_incoming_revision
        if not preload("../../../addons/estragon/runtime/data/state.tres").initializing(self):
            preload("../../../addons/estragon/runtime/data/state.tres").refresh(self)
            revision_changed.emit(_gogo_previous_revision, _gogo_incoming_revision)
            preload("../../../addons/estragon/runtime/data/state.tres").notify(self)
    get:
        preload("../../../addons/estragon/runtime/composition/state.tres").observe(self, &"revision_changed")
        return revision

func build_view() -> Element:
    var rows: Array = [preload("../../../addons/estragon/runtime/composition/state.tres").in_slot("examples/twoway/Demo.gogo:785", 1, func(_gogo_mount_key): return _GogoFactories_0._gogo_build_0((_gogo_mount_key), (self.model))), preload("../../../addons/estragon/runtime/composition/state.tres").in_slot("examples/twoway/Demo.gogo:834", 2, func(_gogo_mount_key): return _GogoFactories_0._gogo_build_1((_gogo_mount_key), (self.model)))] if self.model != null and self.show_row else []
    if self.reverse: preload("../../../addons/estragon/runtime/composition/state.tres").method_at("examples/twoway/Demo.gogo:953", rows, "reverse", [], func(_gogo_receiver, _gogo_arguments): _gogo_receiver.reverse(), func(): rows.reverse())
    return _GogoFactories_0._gogo_build_2(
        (8.0),
        (_GogoFactories_0._gogo_build_3((preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root.model if _gogo_root != null and _gogo_root.model != null else null, "enabled", func(_gogo_source, _gogo_edit: bool): _gogo_source.enabled = _gogo_edit, "self.model.enabled", (self.model.enabled) if self != null and self.model != null else null))) if self.model != null else null),
        ("Enabled" if self.model != null and self.model.enabled else "Disabled"),
        (preload("../../../addons/estragon/runtime/composition/binding.gd").new(self, func(_gogo_root): return _gogo_root if _gogo_root != null else null, "enabled", func(_gogo_source, _gogo_edit: bool): _gogo_source.enabled = _gogo_edit, "self.enabled", (self.enabled) if self != null else null)),
        ("Revision: %d" % self.revision),
        (rows),
        (replace_model),
        (toggle_rows),
        (reverse_rows)
    )
func replace_model() -> void:
    model = preload("../../../addons/estragon/runtime/data/state.tres").value(Model.new(), Model, model, "examples/twoway/Demo.gogo:31:5")
func toggle_rows() -> void:
    show_row = not show_row
func reverse_rows() -> void:
    reverse = not reverse
func _ready() -> void:
    if OS.get_environment("ESTRAGON_TWOWAY_PROOF")=="1": _proof.call_deferred()
func _proof() -> void:
    for index in range(8): await get_tree().process_frame
    var output := FileAccess.open("res://.godot/twoway-play.json",FileAccess.WRITE)
    output.store_string(JSON.stringify({"count":revision,"text":"Revision: %d" % revision}))
    output.close()
signal _gogo_data_changed

const _GOGO_DATA_SHAPE_a30126229e4b83ef = true

func to_data():
    return preload("../../../addons/estragon/runtime/data/state.tres").to_data(self)

const _GOGO_DATA_TYPES_a30126229e4b83ef = {"model": Model,"enabled": TYPE_BOOL,"show_row": TYPE_BOOL,"reverse": TYPE_BOOL,"revision": TYPE_INT,}

signal render_complete

const _GOGO_RENDER_FUNCTIONS_a30126229e4b83ef = {
"ordinary": ["replace_model", "toggle_rows", "reverse_rows", "_ready", "_proof"],
"reactive": ["build_view"]
}
const _GOGO_BINDABLE_PROPERTIES_a30126229e4b83ef = {
"enabled": "bool",
"model": "Model",
"reverse": "bool",
"revision": "int",
"show_row": "bool"
}

const _GogoProject_0 = preload("Row.gd")

func _notification(_gogo_what: int) -> void:
    preload("../../../addons/estragon/runtime/composition/state.tres").lifecycle(self, _gogo_what)
    if _gogo_what==NOTIFICATION_PREDELETE: preload("../../../addons/estragon/runtime/data/state.tres").prune()

const _GogoElement_a30126229e4b83ef = preload("../../../addons/estragon/runtime/composition/element.gd")


class _GogoFactories_0:

    static func _gogo_build_0(_gogo_value_0: Variant, _gogo_value_1: _GogoProject_0.Model) -> _GogoElement_a30126229e4b83ef:
        var _gogo_element_0 := _GogoElement_a30126229e4b83ef.new(_GogoProject_0, {"name": "First", "model": _gogo_value_1}, {}, [], "examples/twoway/Demo.gogo:17:24", _gogo_value_0, true)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_1(_gogo_value_0: Variant, _gogo_value_1: _GogoProject_0.Model) -> _GogoElement_a30126229e4b83ef:
        var _gogo_element_0 := _GogoElement_a30126229e4b83ef.new(_GogoProject_0, {"name": "Second", "model": _gogo_value_1}, {}, [], "examples/twoway/Demo.gogo:17:73", _gogo_value_0, true)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_2(
        _gogo_value_0: Variant,
        _gogo_value_1: Variant,
        _gogo_value_2: String,
        _gogo_value_3: Variant,
        _gogo_value_4: String,
        _gogo_value_5: Variant,
        _gogo_value_6: Callable,
        _gogo_value_7: Callable,
        _gogo_value_8: Callable
    ) -> _GogoElement_a30126229e4b83ef:
        var _gogo_element_2 := _GogoElement_a30126229e4b83ef.new(Text, {"name": "Heading", "text": "Native two-way boolean input"}, {}, [], "examples/twoway/Demo.gogo:20:9", null, false)
        _gogo_element_2.resolve_bindings()
        var _gogo_element_3 := _GogoElement_a30126229e4b83ef.new(Text, {"name": "Status", "text": _gogo_value_2}, {}, [], "examples/twoway/Demo.gogo:22:9", null, false)
        _gogo_element_3.resolve_bindings()
        var _gogo_element_4 := _GogoElement_a30126229e4b83ef.new(Toggle, {"name": "HostEdit", "text": "Host flag", "value": _gogo_value_3}, {}, [], "examples/twoway/Demo.gogo:23:9", null, false)
        _gogo_element_4.origins["value"] = "examples/twoway/Demo.gogo:23:50"
        _gogo_element_4.resolve_bindings()
        var _gogo_element_5 := _GogoElement_a30126229e4b83ef.new(Text, {"name": "Revision", "text": _gogo_value_4}, {}, [], "examples/twoway/Demo.gogo:24:9", null, false)
        _gogo_element_5.resolve_bindings()
        var _gogo_element_6 := _GogoElement_a30126229e4b83ef.new(Action, {"text": "Replace model"}, {"pressed": _gogo_value_6}, [], "examples/twoway/Demo.gogo:26:9", null, false)
        _gogo_element_6.resolve_bindings()
        var _gogo_element_7 := _GogoElement_a30126229e4b83ef.new(Action, {"text": "Show / hide rows"}, {"pressed": _gogo_value_7}, [], "examples/twoway/Demo.gogo:27:9", null, false)
        _gogo_element_7.resolve_bindings()
        var _gogo_element_8 := _GogoElement_a30126229e4b83ef.new(Action, {"name": "Reverse", "text": "Reverse keys"}, {"pressed": _gogo_value_8}, [], "examples/twoway/Demo.gogo:28:9", null, false)
        _gogo_element_8.resolve_bindings()
        var _gogo_element_1 := _GogoElement_a30126229e4b83ef.new(Box, {"name": "Panel", "gap": _gogo_value_0}, {}, [_gogo_element_2, _gogo_value_1, _gogo_element_3, _gogo_element_4, _gogo_element_5, _gogo_value_5, _gogo_element_6, _gogo_element_7, _gogo_element_8], "examples/twoway/Demo.gogo:19:45", null, false)
        _gogo_element_1.resolve_bindings()
        var _gogo_element_0 := _GogoElement_a30126229e4b83ef.new(Entry, {"direction": "row", "name": "UI"}, {}, [_gogo_element_1], "examples/twoway/Demo.gogo:19:12", null, false)
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0


    static func _gogo_build_3(_gogo_value_0: Variant) -> _GogoElement_a30126229e4b83ef:
        var _gogo_element_0 := _GogoElement_a30126229e4b83ef.new(Toggle, {"name": "Edit", "text": "Model enabled", "value": _gogo_value_0}, {}, [], "examples/twoway/Demo.gogo:21:10", null, false)
        _gogo_element_0.origins["value"] = "examples/twoway/Demo.gogo:21:51"
        _gogo_element_0.resolve_bindings()
        return _gogo_element_0
