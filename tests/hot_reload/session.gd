@tool
extends EditorDebuggerPlugin

var ready: Dictionary
var responses: Dictionary = {}

func _has_capture(prefix: String) -> bool:
	return prefix=="hot01"

func _capture(message: String, data: Array, session_id: int) -> bool:
	if data.size()!=1 or not data[0] is Dictionary: return false
	if message=="hot01:ready":
		ready = {"session":session_id,"state":data[0]}
	elif message=="hot01:result":
		responses[data[0].label] = data[0]
	else: return false
	return true
