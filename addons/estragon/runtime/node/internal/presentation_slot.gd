@tool
extends Node2D
## Keeps the native logical frame, sibling slot and ancestor visibility.
var layout: WeakRef

func _notification(what: int) -> void:
	if layout == null: return
	var coordinator = layout.get_ref()
	if coordinator == null: return
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		get_global_transform()
		coordinator.transform_changed()
	elif what in [NOTIFICATION_DISABLED, NOTIFICATION_ENABLED]:
		var root = coordinator.scope_root()
		if root!=null: root._invalidated()
	elif what == 12: # MOVED_IN_PARENT on 4.0.
		coordinator.order_moved()
