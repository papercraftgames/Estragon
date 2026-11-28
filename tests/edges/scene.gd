extends SceneTree
func _initialize():run.call_deferred()
func run():
    var host=load("res://examples/edges/generated/Edges.gd").new()
    root.add_child(host)
    var result=await preload("game.gd").new().run(host)
    host.free()
    print("LAYOUT02B_GAME_ASSERTIONS ",result.checks," failed=",not result.ok)
    if result.ok:print("LAYOUT02B_GAME_OK")
    quit(0 if result.ok else 1)
