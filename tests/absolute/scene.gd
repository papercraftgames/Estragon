extends SceneTree
const Probe=preload("res://tests/absolute/game.gd")
func _initialize(): run.call_deferred()
func run():
    var host=load("res://examples/absolute/generated/Absolute.gd").new()
    root.add_child(host)
    var probe=Probe.new()
    var result=await probe.run(host)
    host.free()
    print("LAYOUT02_GAME_ASSERTIONS ",result.checks," failed=",not result.ok)
    if result.ok: print("LAYOUT02_GAME_OK")
    quit(0 if result.ok else 1)
