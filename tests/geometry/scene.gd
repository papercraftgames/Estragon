extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var host=load("res://examples/geometry/generated/Geometry.gd").new()
    root.add_child(host)
    var probe=preload("game.gd").new()
    var result=await probe.run(host)
    host.free()
    print("LAYOUT02A_GAME_ASSERTIONS ",result.checks," failed=",not result.ok)
    if result.ok: print("LAYOUT02A_GAME_OK")
    quit(0 if result.ok else 1)
