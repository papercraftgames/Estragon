extends RefCounted
const Hosts=preload("res://addons/estragon/runtime/node/internal/composition_hosts.tres")
var checks:=0
var ok:=true
func check(value: bool,label: String):
    checks+=1
    ok=ok and value
    print("LAYOUT02A_GAME ",label,": ",value)
func frames(host):
    for i in range(8): await host.get_tree().process_frame
func click(host,point: Vector2):
    for pressed in [true,false]:
        var event=InputEventMouseButton.new()
        event.position=point
        event.global_position=point
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=pressed
        Input.parse_input_event(event)
        await frames(host)
func capture(host,name):
    await host.get_tree().process_frame
    await RenderingServer.frame_post_draw
    check(host.get_viewport().get_texture().get_image().save_png("res://"+name+".png")==OK,"rendered "+name)
func run(host) -> Dictionary:
    await frames(host)
    var neutral=host.get_node("UI/Neutral")
    var row=host.get_node("UI/Row")
    var badge=row.get_node("Badge")
    var button=badge.get_node("Button")
    var input=row.get_node("Editor")
    var native=input.get_focus_control()
    var id=button.get_instance_id()
    check(neutral.direction=="none" and neutral.get_node("Overlap").position==Vector2(92,42),"neutral overlap uses content origin once")
    check(Hosts.find(badge).model.position_owned==Vector3(1,1,0) and button.position==Vector2.ZERO,"transparent root forwards independent geometry once")
    check(input.position.x==100,"detached main coordinate takes no gap or slot")
    input.grab_focus()
    native.caret_column=3
    host.toggle_mode()
    await frames(host)
    check(button.get_instance_id()==id and input.get_focus_control()==native and input.has_focus() and native.caret_column==3,"auto reset preserves native identity/caret/focus")
    check(input.position.x==220,"restored main auto reclaims real row slot")
    host.toggle_mode()
    host.move_badge()
    await frames(host)
    check(badge.position.x==220 and button.get_instance_id()==id,"retained explicit local update")
    var column=host.get_node("UI/Column")
    check(column.get_node("Cross").position.x==100 and column.get_node("Next").position.y==48,"cross-authored VBox item retains Y flow")
    var grid=host.get_node("UI/Grid")
    check(grid.layout.model.flow_indices==[0,1] and grid.get_node("Partial").position.x==30,"partial Grid reservation and parent-relative coordinate")
    var overlap=neutral.get_node("Overlap")
    var events:Array=[]
    overlap.pressed.connect(func():events.append(true))
    await click(host,overlap.global_position+Vector2(30,18))
    check(events.size()==1,"actual native pointer hits neutral positioned button once")
    host.resize_panel()
    await frames(host)
    check(neutral.layout_size==Vector2(440,130),"reactive both-axis resize")
    await capture(host,"geometry-wide")
    var scroll=host.get_node("UI/Scroll")
    var pinned=scroll.get_layout_child("Pinned")
    var pinned_events:Array=[]
    pinned.pressed.connect(func():pinned_events.append(true))
    await click(host,pinned.global_position+Vector2(20,20))
    check(pinned_events.size()==1,"mixed app-positioned subtree receives input outside the scroll clip")
    scroll.scroll_offset=scroll.scroll_range
    await frames(host)
    check(absf(pinned.global_position.x-80)<0.02,"mixed application X remains pinned as local Y scrolls")
    await click(host,pinned.global_position+Vector2(20,20))
    check(pinned_events.size()==2,"same app-positioned button still receives input after its local axis scrolls")
    var range_before=scroll.scroll_range
    var fixed_x=pinned.global_position.x
    scroll.scroll_offset=Vector2(40,scroll.scroll_range.y)
    await frames(host)
    check(absf(pinned.global_position.x-fixed_x)<0.02 and scroll.scroll_range==range_before,"scroll pin does not feed back into range")
    var hud=host.get_node("UI/HUD")
    host.get_window().size=Vector2i(700,900)
    await frames(host)
    check(absf(hud.global_position.x-host.get_node("UI").layout_size.x*0.75)<0.02,"application point follows resized Entry border box")
    check(absf(hud.layout_size.x-host.get_node("UI").layout_size.x*0.2)<0.02,"application scalar size follows same app reference")
    await capture(host,"geometry-resized")
    var counts=[neutral.layout.model.measure_count,neutral.layout.model.arrange_count,host.get_node("UI").layout.flush_count]
    await frames(host)
    check(counts==[neutral.layout.model.measure_count,neutral.layout.model.arrange_count,host.get_node("UI").layout.flush_count],"settled tree does no layout work")
    check(overlap.owner==null and badge.owner==null,"generated ownership remains transient")
    return {"ok":ok,"checks":checks}
