extends RefCounted
var checks:=0
var ok:=true
func check(value:bool,label:String):
    checks+=1
    ok=ok and value
    print("LAYOUT02B_GAME ",label,": ",value)
func frames(host):
    for i in range(8): await host.get_tree().process_frame
func click(node):
    for down in [true,false]:
        var event=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.position=node.global_position+Vector2(20,20)
        event.pressed=down
        Input.parse_input_event(event)
        await frames(node)
func capture(host,name):
    await host.get_tree().process_frame
    await RenderingServer.frame_post_draw
    check(host.get_viewport().get_texture().get_image().save_png("res://"+name+".png")==OK,"native capture "+name)
func run(host)->Dictionary:
    await frames(host)
    var panel=host.get_node("UI/Panel")
    var settings=panel.get_node("Settings")
    var id=settings.get_instance_id()
    var input=panel.get_node("Fill/Editor")
    input.grab_focus()
    input.get_focus_control().caret_column=3
    check(settings.position.x+settings.layout_size.x==375 and settings.position.y==37,"intrinsic end-only actual local trailing edge")
    host.rename()
    await frames(host)
    check(settings.position.x+settings.layout_size.x==375 and settings.get_instance_id()==id,"changing intrinsic label pins same edge and Node")
    check(input.has_focus() and input.get_focus_control().caret_column==3,"intrinsic edge update retains native editor caret/focus")
    var fill=panel.get_node("Fill")
    check(fill.position==Vector2(45,105) and fill.layout_size==Vector2(330,60) and input.layout_size.x==312,"opposing edges allocate descendant width and content once")
    var badge=host.get_node("UI/BadgePanel/Badge")
    var button=badge.get_node("Button")
    check(absf(badge.position.x+button.layout_size.x+3-396)<0.02 and button.position==Vector2.ZERO,"transparent Gogo root forwards trailing geometry once")
    await click(settings)
    check(host.clicks==1,"actual native hit at computed end anchor fires once")
    host.reset_edges()
    await frames(host)
    check(settings.position==Vector2(25,25) and settings.get_instance_id()==id,"reset edges returns native component to neutral flow")
    host.reset_edges()
    host.resize_panel()
    await frames(host)
    check(settings.position.x+settings.layout_size.x==475 and fill.layout_size==Vector2(430,120),"parent two-axis resize updates end and pair allocations")
    await capture(host,"edges-wide")
    var scroll=host.get_node("UI/Scroll")
    var pinned=scroll.get_layout_child("Pinned")
    scroll.scroll_offset=scroll.scroll_range
    await frames(host)
    check(absf(pinned.global_position.x-80)<0.02,"mixed app start/local bottom scroll remains pinned on app axis")
    var previous=scroll.scroll_range
    scroll.scroll_offset=Vector2(30,scroll.scroll_range.y)
    await frames(host)
    check(scroll.scroll_range==previous,"edge scroll compensation does not expand range")
    host.get_window().size=Vector2i(700,900)
    await frames(host)
    var help=host.get_node("UI/Help")
    check(absf(help.global_position.x+help.layout_size.x-684)<0.02 and absf(help.global_position.y+help.layout_size.y-884)<0.02,"application right/bottom follow resized Entry")
    await click(help)
    check(host.clicks==2,"native app end hit follows resized final size")
    await capture(host,"edges-resized")
    var counters=[host.get_node("UI").layout.flush_count,panel.layout.model.measure_count,panel.layout.model.arrange_count]
    await frames(host)
    check(counters==[host.get_node("UI").layout.flush_count,panel.layout.model.measure_count,panel.layout.model.arrange_count],"settled edge gallery does no repeat layout")
    check(settings.owner==null and badge.owner==null,"managed anchored ownership stays transient")
    var natural=host.get_node("UI/Natural")
    var natural_button=natural.get_node("NaturalButton")
    var natural_fill=natural.get_node("NaturalFill")
    var identities=[natural.get_instance_id(),natural_button.get_instance_id(),natural_fill.get_instance_id()]
    check(natural.width=="100%" and natural.height=="auto" and natural.layout_size==Vector2(host.get_node("UI").layout_size.x-32,50),"#241 authored no-height width100% gallery contains local children")
    check(natural_button.layout_size==Vector2(80,30) and natural_button.position==Vector2(natural.layout_size.x-100,10) and natural_fill.position==Vector2(10,5) and natural_fill.layout_size.y==30,"#241 actual trailing and four-edge geometry without artificial parent height")
    await click(natural_button)
    check(host.clicks==3 and natural_button.has_focus(),"#241 real native pointer and focus in naturally sized gallery")
    host.natural_content=false
    await frames(host)
    check(natural.layout_size.y==40 and natural_fill.layout_size.y==20 and natural_button.has_focus(),"#241 removed paired content releases old allocation with focus retained")
    host.natural_app=true
    await frames(host)
    check(natural.layout_size.y==20 and absf(natural_button.global_position.y+30-884)<0.02,"#241 switching only bottom to app excludes only its natural Y contribution")
    host.natural_app=false
    await frames(host)
    check(natural.layout_size.y==40 and natural_button.position.y==0,"#241 local bottom restores auto-height contribution")
    host.natural_content=true
    await frames(host)
    check(natural.layout_size.y==50 and natural_fill.layout_size.y==30 and natural_button.has_focus() and identities==[natural.get_instance_id(),natural_button.get_instance_id(),natural_fill.get_instance_id()],"#241 reactive restoration retains all native identities and focus")
    var quiet=[natural.layout.model.measure_count,natural.layout.model.arrange_count,host.get_node("UI").layout.flush_count]
    await frames(host)
    check(quiet==[natural.layout.model.measure_count,natural.layout.model.arrange_count,host.get_node("UI").layout.flush_count],"#241 restored natural gallery stays idle")
    await capture(host,"edges-containment")
    return {"ok":ok,"checks":checks}
