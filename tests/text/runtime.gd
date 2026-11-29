extends SceneTree
const Text = preload("res://addons/estragon/runtime/node/text.gd")
const Entry = preload("res://addons/estragon/runtime/node/estragon_2d.gd")
const VBox = preload("res://addons/estragon/runtime/node/vbox.gd")
const Grid = preload("res://addons/estragon/runtime/node/grid.gd")
const Box = preload("res://addons/estragon/runtime/node/box.gd")
const UiButton = preload("res://addons/estragon/runtime/node/button.gd")
const Checkbox = preload("res://addons/estragon/runtime/node/checkbox.gd")
const Radio = preload("res://addons/estragon/runtime/node/radio.gd")
var checks := 0
var ok := true
var entry
func check(test: bool, label: String) -> void:
    checks += 1
    print("TEXT01_NATIVE_CHECK ",label,": ",test)
    ok = ok and test
func frames() -> void:
    for index in range(8): await process_frame
func near(a: float,b: float) -> bool: return absf(a-b)<1.1
func label(value: String):
    var node=Text.new()
    node.text=value
    node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    return node
func native_height(node,width: float) -> float:
    var native=Label.new()
    native.text=node.get_display_text()
    native.autowrap_mode=node.autowrap_mode
    native.text_direction=node.text_direction
    native.language=node.language
    native.add_theme_font_override("font",node.font)
    native.add_theme_font_size_override("font_size",node.font_size)
    native.add_theme_constant_override("line_spacing",0)
    native.size.x=width
    native.position=Vector2(340,0)
    root.add_child(native)
    await frames()
    var height: float=native.get_minimum_size().y
    var paragraph=TextParagraph.new()
    paragraph.direction=node.text_direction
    paragraph.width=width if node.autowrap_mode!=TextServer.AUTOWRAP_OFF else -1
    paragraph.break_flags=TextServer.BREAK_MANDATORY
    if node.autowrap_mode==1: paragraph.break_flags|=TextServer.BREAK_GRAPHEME_BOUND
    elif node.autowrap_mode==2: paragraph.break_flags|=TextServer.BREAK_WORD_BOUND
    elif node.autowrap_mode==3: paragraph.break_flags|=TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
    paragraph.add_string(node.get_display_text(),node.font,node.font_size,node.language)
    var expected: float=paragraph.get_size().y
    # 4.7 Label floors each line to Font height and retains a final empty
    # line; TextParagraph uses native tight per-line metrics on both engines.
    var label_expected=expected
    if Engine.get_version_info().minor==7:
        label_expected=0.0
        for index in range(paragraph.get_line_count()): label_expected+=maxf(node.font.get_height(node.font_size),paragraph.get_line_size(index).y)
        if node.get_display_text().ends_with("\n"): label_expected+=node.font.get_height(node.font_size)
    check(near(height,label_expected),"actual Label metrics match native engine line policy")
    print("TEXT01_LABEL ",JSON.stringify({"width":width,"height":height,"lines":native.get_line_count(),"estragon":node.layout_size.y}))
    if DisplayServer.get_name()!="headless" and (node.text.begins_with("London") or node.text.begins_with("مرحبا") or width==240):
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://text01-native-comparison-"+str(checks)+".png")
    native.free()
    return expected
func mount(node):
    entry.add_child(node)
    await frames()
func release(node):
    node.free()
    await frames()
func _initialize(): run.call_deferred()
func run():
    entry=Entry.new()
    entry.direction="column"
    entry.width=640
    root.add_child(entry)
    var prose="The quick brown fox jumps over the lazy dog. Longer field descriptions must wrap into readable lines instead of covering the next form control."
    var node=label(prose)
    node.width=240
    await mount(node)
    check(near(node.layout_size.y,await native_height(node,240)),"wrapped native paragraph height with Label comparison at240")
    var wide: float=node.layout_size.y
    node.width=120
    await frames()
    check(node.layout_size.y>wide and near(node.layout_size.y,await native_height(node,120)),"width-driven natural height and Label parity at120")
    node.width=240
    await frames()
    check(near(node.layout_size.y,wide),"widening restores height")
    node.padding=10
    node.border_width=2
    await frames()
    check(near(node.layout_size.y,24+await native_height(node,216)),"border and padding subtracted exactly once")
    node.autowrap_mode=TextServer.AUTOWRAP_OFF
    await frames()
    check(near(node.layout_size.y,24+node.font.get_height(node.font_size)),"off preserves natural single line despite fixed width")
    node.text="first\n\nlast\n"
    await frames()
    check(near(node.layout_size.y,24+await native_height(node,216)),"explicit empty and trailing lines follow native Label")
    await release(node)

    for mode in [TextServer.AUTOWRAP_ARBITRARY,TextServer.AUTOWRAP_WORD,TextServer.AUTOWRAP_WORD_SMART]:
        node=label("Supercalifragilisticexpialidocious and words é 👩‍💻")
        node.autowrap_mode=mode
        node.width=95
        await mount(node)
        check(near(node.layout_size.y,await native_height(node,95)),"native arbitrary/word/smart break parity mode"+str(mode))
        await release(node)
    for sample in ["مرحبا بالعالم — نموذج عربي 123", "שלום עולם — 123", "Café Ελληνικά Кириллица 日本語 👩‍💻"]:
        node=label(sample)
        node.width=180
        node.text_direction=TextServer.DIRECTION_RTL if sample.begins_with("مرحبا") or sample.begins_with("שלום") else TextServer.DIRECTION_AUTO
        node.language="ar" if sample.begins_with("مرحبا") else ""
        await mount(node)
        check(near(node.layout_size.y,await native_height(node,180)),"Unicode/bidi native Label parity "+sample)
        await release(node)

    var fallback=FontVariation.new()
    var primary=FontFile.new()
    check(primary.load_dynamic_font("res://Assets/Fonts/LondonTwo.ttf")==OK,"load exact supplied font bytes without import mutation")
    fallback.base_font=primary
    primary.allow_system_fallback=false
    var secondary=FontFile.new()
    check(secondary.load_dynamic_font("res://Assets/Fonts/Fallback.ttf")==OK,"load pinned collector fallback font")
    secondary.allow_system_fallback=false
    fallback.fallbacks=[secondary]
    node=label("London + שלום + العربية")
    node.font=fallback
    node.width=220
    await mount(node)
    check(not primary.get_supported_chars().contains("ש") and secondary.get_supported_chars().contains("ש"),"fixture really needs fallback for Hebrew glyph")
    check(near(node.layout_size.y,await native_height(node,220)),"explicit FontVariation fallback native parity")
    var previous: float=node.layout_size.y
    var stats: Dictionary=node.get_text_layout_stats()
    fallback.variation_embolden=1.0
    fallback.emit_changed()
    await frames()
    check(node.get_text_layout_stats().shapes>stats.shapes,"mutable Font resource invalidates native paragraph")
    node.font_size=40
    await frames()
    check(node.layout_size.y>previous and near(node.layout_size.y,await native_height(node,220)),"2x logical font-size simulation remeasures and matches Label")
    stats=node.get_text_layout_stats()
    node.color=Color.CORAL
    await frames()
    check(node.get_text_layout_stats()==stats,"local color redraw does not reshape/reflow")
    await release(node)

    var translation=Translation.new()
    translation.locale="fr"
    translation.add_message("TEXT01_KEY","Une description traduite beaucoup plus longue que la clef originale.")
    TranslationServer.add_translation(translation)
    var locale=TranslationServer.get_locale()
    node=label("TEXT01_KEY")
    node.width=160
    await mount(node)
    previous=node.layout_size.y
    TranslationServer.set_locale("fr")
    await frames()
    check(node.get_display_text().begins_with("Une description") and node.layout_size.y>previous,"locale notification translates and remeasures key")
    node.localize=false
    await frames()
    check(node.get_display_text()=="TEXT01_KEY" and near(node.layout_size.y,previous),"explicit literal localization boundary")
    TranslationServer.set_locale(locale)
    TranslationServer.remove_translation(translation)
    await release(node)

    for policy in ["column","grid","wrap"]:
        var container=Grid.new() if policy=="grid" else Box.new() if policy=="wrap" else VBox.new()
        if policy=="wrap": container.wrap=true
        container.width=280
        if policy=="grid": container.columns=["1fr","1fr"]; container.column_gap=12
        node=label(prose)
        node.stretch=1
        container.add_child(node)
        var sibling=label("After")
        if policy=="column": sibling.height=30
        container.add_child(sibling)
        await mount(container)
        var expected=134.0 if policy=="grid" else 280.0
        check(near(node.layout_size.x,expected) and near(node.layout_size.y,await native_height(node,expected)),"allocated "+policy+" width-dependent measurement")
        check(container.layout_size.y>=node.layout_size.y,"auto "+policy+" contains wrapped height")
        var identity=node.get_instance_id()
        var counters=[node.get_text_layout_stats(),node.layout.model.measure_count,container.layout.model.measure_count]
        await frames()
        check(counters==[node.get_text_layout_stats(),node.layout.model.measure_count,container.layout.model.measure_count],"zero idle shaping/measurement "+policy)
        container.width=400
        await frames()
        check(node.get_instance_id()==identity and node.layout_size.y>0,"resize retains native text "+policy)
        container.width=280
        await frames()
        check(near(node.layout_size.y,await native_height(node,expected)),"shrink restores allocated height "+policy)
        await release(container)

    node=label(prose)
    node.max_width=150
    await mount(node)
    check(node.layout_size.x<=150 and near(node.layout_size.y,await native_height(node,150)),"max_width wraps auto text")
    node.width=0
    await frames()
    check(node.layout_size.x==0 and is_finite(node.layout_size.y),"zero width stays finite and does not paint")
    node.width="auto"
    node.max_width="auto"
    node.autowrap_mode=TextServer.AUTOWRAP_OFF
    await frames()
    check(node.layout_size.x>640,"unwrapped overflow remains explicit")
    await release(node)

    var empty=Text.new()
    empty.autowrap_mode=3
    await mount(empty)
    check(near(empty.layout_size.y,empty.font.get_height(empty.font_size)),"empty Text retains one intrinsic font line")
    await release(empty)
    for kind in [UiButton,Checkbox,Radio]:
        node=kind.new()
        node.text=prose
        node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        node.width=180
        await mount(node)
        var inset: float=node._label_inset()
        var content: Rect2=node.get_content_rect()
        check(node.layout_size.y>=await native_height(node,content.size.x-inset),"inherited label wraps within padding/indicator "+str(kind))
        check(node.get_label_origin().x>=content.position.x+inset,"indicator/content origin preserved")
        node.text=""
        node.width="auto"
        await frames()
        check(node.layout_size.x>=node._label_min_height(),"empty wrapped control preserves native indicator footprint")
        await release(node)

    var scroll=VBox.new()
    scroll.width=220; scroll.height=100; scroll.vertical_scroll=true
    node=label(prose)
    node.stretch=1
    scroll.add_child(node)
    await mount(scroll)
    check(node.layout_size.x<220 and node.layout_size.y>100,"scroll gutter participates in wrapped content width/overflow")
    check(scroll.get_scroll_extent().y>0 if scroll.has_method("get_scroll_extent") else scroll._scroll!=null,"existing scroll service retained")
    await release(scroll)
    var detached=label("Detached font and locale")
    await mount(detached)
    entry.remove_child(detached)
    var detached_stats=detached.get_text_layout_stats()
    detached.font_size=32
    entry.add_child(detached)
    await frames()
    check(detached.get_text_layout_stats().shapes>detached_stats.shapes and detached.layout_size.y>=32,"detached change refreshes on reentry")
    await release(detached)
    var row=Box.new()
    row.direction="row"; row.width=300
    node=label(prose); node.width="50%"
    var fixed=Text.new(); fixed.text="Fixed"; fixed.width=80
    row.add_child(node); row.add_child(fixed)
    await mount(row)
    check(near(node.layout_size.x,150) and node.layout_size.y>28 and fixed.position.x>=node.layout_size.x,"row percentage gives a finite label width without overlapping sibling")
    await release(row)
    var outer=VBox.new()
    outer.width=240
    var inner=VBox.new()
    inner.padding=8; inner.stretch=1
    node=label(prose); node.stretch=1
    inner.add_child(node); outer.add_child(inner)
    await mount(outer)
    check(near(node.layout_size.x,224) and near(node.layout_size.y,await native_height(node,224)),"nested auto wrapper forwards finite content capacity")
    check(outer.layout_size.y>=node.layout_size.y+16,"nested natural height includes wrapped content and insets")
    await release(outer)
    var packed=PackedScene.new()
    node=label("مرحبا بالعالم — packed text")
    node.width=140; node.text_direction=TextServer.DIRECTION_RTL
    check(packed.pack(node)==OK,"native text packs")
    node.free()
    node=packed.instantiate()
    await mount(node)
    check(node.text_direction==TextServer.DIRECTION_RTL and node.autowrap_mode==3 and node.layout_size.y>0,"native reload rebuilds paragraph from authored fields")
    var font: Font=node.font
    entry.remove_child(node)
    check(not font.changed.is_connected(node._content_changed),"font subscription disconnected on native removal")
    entry.add_child(node)
    check(font.changed.is_connected(node._content_changed),"one font subscription restored on reentry")
    await release(node)
    print("TEXT01_CAPABILITIES ",JSON.stringify({"text_server":TextServerManager.get_primary_interface().get_name(),"accessibility_api":ClassDB.class_exists("AccessibilityServer"),"display":DisplayServer.get_name(),"os_ime":DisplayServer.has_feature(DisplayServer.FEATURE_IME),"screen_reader":"UNTESTED","physical_dpi":"UNTESTED"}))
    entry.free()
    await frames()
    print("TEXT01_NATIVE_ASSERTIONS ",checks," ok=",ok)
    if ok: print("TEXT01_NATIVE_OK")
    quit(0 if ok else 1)
