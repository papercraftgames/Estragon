extends SceneTree
const Probe = preload("recipe_probe.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var probe := Probe.new()
	var result: bool = await probe.run(self,true)
	if result: print("LAYOUT03_RECIPES_OK")
	quit(0 if result else 1)
