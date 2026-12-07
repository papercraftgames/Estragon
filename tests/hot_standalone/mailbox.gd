extends RefCounted
## Fixture-only IPC inside a private disposable directory; no SDK transport.
const LIMIT := 300000
var directory := OS.get_environment("HOT02_MAILBOX")

func read(name: String) -> Variant:
	var file := FileAccess.open(directory.path_join(name), FileAccess.READ)
	if file == null or file.get_length() > LIMIT:
		return null
	var value: Variant = file.get_var(false)
	file.close()
	return value

func write(name: String, value: Variant) -> void:
	var path := directory.path_join(name)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	file.store_var(value, false)
	file.close()
	assert(DirAccess.rename_absolute(path + ".tmp", path) == OK)

func json(name: String, value: Variant) -> void:
	var path := directory.path_join(name)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()
	assert(DirAccess.rename_absolute(path + ".tmp", path) == OK)

func command(name: String) -> String:
	var path := directory.path_join(name)
	if not FileAccess.file_exists(path):
		return ""
	var value := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	return value
