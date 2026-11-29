extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var host=load("res://examples/text/generated/TextLayout.gd").new()
    root.add_child(host)
    var probe=preload("game.gd").new()
    var result=await probe.run(host)
    host.free()
    for index in range(8): await process_frame
    var state=preload("res://addons/estragon/runtime/composition/state.tres")
    var focus=preload("res://addons/estragon/runtime/node/internal/focus.tres")
    if not state.records.is_empty() or not focus.viewports.is_empty(): result.ok=false
    print("TEXT01_GRAPHICS_RESULT ",JSON.stringify(result))
    if result.ok: print("TEXT01_GRAPHICS_OK")
    quit(0 if result.ok else 1)
