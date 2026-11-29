extends RefCounted
const State=preload("res://addons/estragon/runtime/composition/state.tres")
const Focus=preload("res://addons/estragon/runtime/node/internal/focus.tres")
var checks:=0
var ok:=true
func check(test: bool,label: String):
    checks+=1
    print("TEXT01_GAME_CHECK ",label,": ",test)
    ok=ok and test
func frames(tree: SceneTree):
    for index in range(12): await tree.process_frame
func key(tree: SceneTree,code: int):
    for down in [true,false]:
        var event=InputEventKey.new()
        event.keycode=code
        event.pressed=down
        Input.parse_input_event(event)
        await frames(tree)
func capture(tree: SceneTree,name: String):
    await RenderingServer.frame_post_draw
    tree.root.get_texture().get_image().save_png("res://text01-"+name+".png")
func run(host: Node):
    var tree=host.get_tree()
    await frames(tree)
    var ui=host.get_node("UI")
    var intro=ui.get_node("Intro")
    var input=ui.get_node("Input")
    var submit=ui.get_node("Submit")
    var disabled=ui.get_node("Disabled")
    var consent=ui.get_node("Consent")
    var rtl=ui.get_node("Languages/RTL")
    var scroll=ui.get_node("Scroll")
    var multiline=scroll.get_layout_child("Multiline")
    var identity=intro.get_instance_id()
    var input_control=input.get_focus_control()
    check(intro.autowrap_mode==3 and intro.layout_size.y>intro.font.get_height(20),"compiled long form label actually wraps")
    check(input.position.y>=intro.position.y+intro.layout_size.y,"next form input follows measured label")
    check(rtl.text_direction==2 and rtl.language=="ar" and rtl.horizontal_alignment==2,"native RTL shaping language and alignment")
    check(multiline.layout_size.y>scroll.layout_size.y and multiline.layout_size.x<scroll.layout_size.x,"multiline content overflows actual scrolling viewport")
    await capture(tree,"wide")
    var height: float=intro.layout_size.y
    tree.root.size=Vector2i(520,860)
    await frames(tree)
    check(intro.layout_size.y>=height and input.position.y>=intro.position.y+intro.layout_size.y,"native resize recomputes height before next control")
    check(intro.get_instance_id()==identity and input.get_focus_control()==input_control,"resize retains native Node and editing endpoint identity")
    await capture(tree,"narrow")
    input.grab_focus()
    await frames(tree)
    check(input.has_focus() and tree.root.gui_get_focus_owner()==input_control,"shared native keyboard route starts at text entry")
    await key(tree,KEY_TAB)
    check(consent.has_focus(),"Tab reaches readable checkbox label")
    await key(tree,KEY_TAB)
    check(submit.has_focus(),"Tab reaches wrapped submit label and actual native focus")
    await key(tree,KEY_ENTER)
    check(host.activations==1,"keyboard activation routes once through wrapped Button")
    await capture(tree,"focus")
    disabled.grab_focus()
    await frames(tree)
    check(not disabled.has_focus() and disabled.get_focus_control().focus_mode==Control.FOCUS_NONE,"disabled labelled action excluded from focus")
    host.revision+=1
    await frames(tree)
    check(intro.get_instance_id()==identity and submit.has_focus() and input.get_focus_control()==input_control,"unrelated Gogo rerender preserves labels and native focus")
    var stats=intro.get_text_layout_stats()
    var measures=intro.layout.model.measure_count
    await frames(tree)
    check(intro.get_text_layout_stats()==stats and intro.layout.model.measure_count==measures,"idle has no shaping/reflow/measure churn")
    check(submit.get_focus_control().size==submit.layout_size and submit.get_focus_control().get_parent()==submit,"visible focus ring uses actual native endpoint border box")
    host.scale_size=40
    await frames(tree)
    check(intro.font_size==40 and intro.layout_size.y>height and input.position.y>=intro.position.y+intro.layout_size.y,"2x font scale simulation reflows real form")
    await capture(tree,"font-scale")
    host.scale_size=20
    tree.root.size=Vector2i(760,760)
    await frames(tree)
    # Native high-DPI/content scaling changes logical viewport coordinates;
    # physical monitor DPI and raster quality are separate untested properties.
    tree.root.content_scale_factor=1.5
    await frames(tree)
    check(intro.layout_size.x>0 and input.position.y>=intro.position.y+intro.layout_size.y,"native 1.5 content scaling preserves width-dependent form flow")
    await capture(tree,"content-scale")
    tree.root.content_scale_factor=1
    await frames(tree)
    var packed=PackedScene.new()
    check(packed.pack(host)==OK,"authored Gogo host packs without managed text output")
    var restored=packed.instantiate()
    restored.name="TextLayoutReload"
    check(restored.get_child_count()==0,"no shaped caches or private GUI delegates serialized")
    tree.root.add_child(restored)
    await frames(tree)
    check(restored.get_node("UI/Intro").layout_size.y>0,"packed host reconstitutes native paragraphs")
    restored.free()
    await frames(tree)
    var native=ui.get_node("Native")
    print("TEXT01_ACCESSIBILITY ",JSON.stringify({"native_api":ClassDB.class_exists("AccessibilityServer"),"native_label":native.get_class(),"custom_endpoint":submit.get_focus_control().get_class(),"custom_semantic_role":"not implemented","screen_reader":"UNTESTED"}))
    return {"ok":ok,"checks":checks}
