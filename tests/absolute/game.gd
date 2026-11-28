extends RefCounted
const Hosts=preload("res://addons/estragon/runtime/node/internal/composition_hosts.tres")
const State=preload("res://addons/estragon/runtime/composition/state.tres")
var checks:=0
var ok:=true
func check(value: bool,label: String):
    checks+=1
    ok=ok and value
    print("LAYOUT02_GAME ",label,": ",value)
func frames(host):
    for i in range(10): await host.get_tree().process_frame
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
    var image=host.get_viewport().get_texture().get_image()
    check(image!=null and image.save_png("res://"+name+".png")==OK,"native rendered capture "+name)
func run(host) -> Dictionary:
    await frames(host)
    var panel=host.get_node("UI/Panel")
    var badge=panel.get_node("Badge")
    var button=badge.get_node("Button")
    var flow_b=panel.get_node("FlowB")
    var id=button.get_instance_id()
    check(badge.position==Vector2(124,26) and button.position==Vector2.ZERO,"transparent host forwards root offsets once")
    check(panel.layout.model.flow_indices==[0,2] and flow_b.position.x==104,"transparent absolute root absent from flow")
    check(button.owner==null and badge.owner==null,"generated Nodes have no persisted owner")
    var activations:Array=[]
    button.pressed.connect(func(): activations.append(true))
    await click(host,button.global_position+Vector2(75,12))
    check(activations.size()==1,"real native unhandled pointer hits floating button")
    var blocker=Control.new()
    blocker.position=button.global_position
    blocker.size=button.layout_size
    blocker.z_index=100
    blocker.mouse_filter=Control.MOUSE_FILTER_STOP
    host.add_child(blocker)
    await frames(host)
    await click(host,button.global_position+Vector2(75,12))
    check(activations.size()==1,"native Control GUI gets first refusal over absolute button")
    blocker.free()
    button.grab_focus()
    host.toggle_mode()
    await frames(host)
    check(button.get_instance_id()==id and button.has_focus() and not Hosts.find(badge).model.absolute,"flow transition retains native identity and focus")
    check(flow_b.position.x==204,"flow root reclaims one normal slot and gap")
    host.toggle_mode()
    host.move_badge()
    await frames(host)
    check(button.get_instance_id()==id and badge.position==Vector2(164,26) and flow_b.position.x==104,"reactive offset and mode share existing scheduler")
    host.resize_panel()
    await frames(host)
    check(panel.layout_size==Vector2(440,140) and badge.position==Vector2(164,26),"reactive resize retains local px offset")
    await capture(host,"layout02-wide")
    var probe=panel.get_node("Probe")
    var probe_id=probe.get_instance_id()
    for props in [{"absolute":1},{"grow":1.0},{"stretch":1},{"align_self":"end"},{"position":Vector2.ZERO},{"top_level":true},{"absolute":true,"area":"main"}]:
        print("LAYOUT02_EXPECTED_BEGIN")
        var invalid: Dictionary={"absolute":true}
        invalid.merge(props,true)
        host.override_props=invalid
        await frames(host)
        print("LAYOUT02_EXPECTED_END")
        check(probe.get_instance_id()==probe_id and probe.absolute and probe.grow==0 and probe.stretch==0,"atomic rejection keeps complete previous tree "+str(props))
        var runs=State.records[host.get_instance_id()].runs
        await frames(host)
        check(State.records[host.get_instance_id()].runs==runs,"invalid desired mode does not loop")
        host.override_props={"absolute":true}
        await frames(host)
    host.override_props={"absolute":false,"grow":1.0}
    await frames(host)
    check(not probe.absolute and probe.grow==1,"coherent absolute to grow flow transaction")
    host.override_props={"grow":0.0,"absolute":true}
    await frames(host)
    check(probe.absolute and probe.grow==0,"reverse attribute order coherent")
    host.override_props={"absolute":true}
    await frames(host)
    host.override_props={}
    await frames(host)
    check(not probe.absolute,"omitted previously authored absolute restores false")
    host.override_props={"absolute":true}
    await frames(host)
    host.override_props={"absolute":true,"grow":0}
    await frames(host)
    var quiet=[probe.layout.model.measure_count,probe.layout.model.arrange_count]
    host.override_props={"absolute":true,"grow":0}
    await frames(host)
    check(quiet==[probe.layout.model.measure_count,probe.layout.model.arrange_count],"same numeric zero grow leaves absolute mode and layout quiet")
    var scroll=host.get_node("UI/Scroll")
    var floating=scroll.get_layout_child("Floating")
    scroll.scroll_offset=scroll.scroll_range
    await frames(host)
    floating.grab_focus()
    await frames(host)
    check(floating.has_focus(),"absolute scrolling target can receive native focus")
    scroll.scroll_offset=Vector2.ZERO
    await frames(host)
    check(not floating.has_focus(),"fully clipped absolute target releases focus")
    scroll.scroll_offset=scroll.scroll_range
    await frames(host)
    var scroll_clicks:Array=[]
    floating.pressed.connect(func(): scroll_clicks.append(true))
    await click(host,floating.global_position+Vector2(20,12))
    check(scroll_clicks.size()==1,"scrolled absolute remains interactive in clip")
    host.resize_panel()
    await frames(host)
    await capture(host,"layout02-default")
    host.get_window().size=Vector2i(680,600)
    await frames(host)
    var hud=host.get_node("UI/HUD")
    var content=host.get_node("UI").layout_size-Vector2(32,32)
    check(is_equal_approx(hud.position.x,16+content.x*0.75),"viewport Entry HUD follows final resized content")
    await capture(host,"layout02-resized")
    var count=panel.layout.model.arrange_count
    await frames(host)
    check(panel.layout.model.arrange_count==count,"idle native geometry remains quiet")
    return {"ok":ok,"checks":checks}
