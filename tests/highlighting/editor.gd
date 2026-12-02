@tool
extends "res://tests/formatting/editor.gd"
const Profile = preload("res://addons/estragon/editor/profile.tres")
var highlight_checks: Array = []
var native_delegation := false
func expect(ok: bool, label: String):
    highlight_checks.append({"label":label,"passed":ok})
    check(ok,"GOGO01 "+label)
func at(buffer: CodeEdit, marker: String, word: String) -> Vector2i:
    for row in range(buffer.get_line_count()):
        if buffer.get_line(row).contains(marker): return Vector2i(row,buffer.get_line(row).find(word))
    expect(false,"fixture marker exists: "+marker)
    return Vector2i.ZERO
func shade(highlighter: SyntaxHighlighter, row: int, column: int) -> Color:
    var result=Color.WHITE
    var spans=highlighter.get_line_syntax_highlighting(row)
    var keys=spans.keys()
    for key in keys:
        if key>column:break
        result=spans[key].color
    return result
func span(buffer: CodeEdit, marker: String, word: String, kind: String):
    var point=at(buffer,marker,word)
    var correct=true
    for column in range(point.y,point.y+word.length()):
        if shade(buffer.syntax_highlighter,point.x,column)!=buffer.syntax_highlighter.color(kind):correct=false
    expect(correct,kind+" exact span: "+word+" in "+marker)
func boundaries(buffer: CodeEdit):
    span(buffer,'<Box width="100%">',"<Box","tag")
    span(buffer,'<Box width="100%">',"width","property")
    span(buffer,'<Box width="100%">','"100%"',"string")
    span(buffer,'<Box width="100%">',">","tag")
    span(buffer,'<Header name=',"<Header","tag")
    span(buffer,'<Header name=',"/>","tag")
    span(buffer,'<Input value=',"<Input","tag")
    span(buffer,'<Side><Input',"<Side>","tag")
    span(buffer,'<Input value=',"value","property")
    span(buffer,'<Input value=',"{","expression")
    span(buffer,'<Input value=',"}","expression")
    span(buffer,'<Side><Input',"</Side>","tag")
    span(buffer,'<Button name="Say','"Say hi"',"string")
    span(buffer,'<Button name="Say',"Hello 世界 😀","string")
    span(buffer,'<Button name="Say',"</Button>","tag")
    span(buffer,'<Button text="Second',"<Button","tag")
    span(buffer,'<Button text="Second','"Second"',"string")
    span(buffer,'<Button text="Second',"/>","tag")
    span(buffer,'background_color="#123456"',"background_color","property")
    span(buffer,'background_color="#123456"','"#123456"',"string")
    span(buffer,'<!-- multiline', '<!-- multiline markup comment: "quote" <Box>',"comment")
    span(buffer,'remains comment',"remains comment 世界 -->","comment")
    span(buffer,'{<Text text="nested"',"<Text","tag")
    span(buffer,'{<Text text="nested"',"/>","tag")
    span(buffer,'{self.items.map',"<Text","tag")
    span(buffer,'{self.items.map',"/>","tag")
    span(buffer,'} />',"}","expression")
    span(buffer,'} />',"/>","tag")
    span(buffer,'</Content>',"</Content>","tag")
    span(buffer,'</Body>',"</Body>","tag")
func authored(path: String) -> CodeEdit:
    var editor=interface.get_script_editor().get_current_editor()
    if editor==null:return null
    var buffer=editor.get_base_editor() as CodeEdit
    if buffer!=null and plugin._services.entries.has(buffer.get_instance_id()) and plugin._services.entries[buffer.get_instance_id()].path==path:return buffer
    return null
func store_highlights(name: String, warm: Dictionary):
    FileAccess.open("res://"+name,FileAccess.WRITE).store_string(JSON.stringify({"checks":highlight_checks,"warm_profile":warm,"native_delegation":native_delegation,"macos":"UNTESTED"}))
func proof():
    var path="res://app/Highlight.gogo"
    var source=FileAccess.get_file_as_string(path)
    await wait(1.0)
    await settle()
    for attempt in range(3):
        await plugin._navigation.open(path)
        await wait(0.5)
        if authored(path)!=null:break
    if not await until(func():return authored(path)!=null,"exact authenticated Highlight tab opens"):return
    var buffer=authored(path)
    expect(plugin._services.entries.has(buffer.get_instance_id()) and plugin._services.entries[buffer.get_instance_id()].path==path,"authenticated authored tab")
    var highlighter=buffer.syntax_highlighter
    expect(highlighter!=null and highlighter._get_name()=="Gogo","production Gogo highlighter")
    boundaries(buffer)
    native_delegation=highlighter.uses_native()
    expect(native_delegation==(ClassDB.class_exists("GDScriptSyntaxHighlighter") and ClassDB.can_instantiate("GDScriptSyntaxHighlighter")),"native delegation matches engine capability")
    var markup_rows=[]
    for marker in ['<Box width="100%">','<Button name="Say','<Button text="Second','width="100%"','background_color="#123456"']:markup_rows.append(at(buffer,marker,marker).x)
    var bad_ownership=[]
    for row in range(buffer.get_line_count()):
        for token in highlighter.lexical.line(row).tokens:
            if token.kind in ["tag","expression"] or token.kind=="string" and row in markup_rows:
                if token.native:bad_ownership.append([row,token.text])
    expect(bad_ownership.is_empty(),"all GGX punctuation/quotes owned by overlay: "+str(bad_ownership))
    var quote=at(buffer,'<Box width="100%">','"100%"')
    var native_runs={0:{"color":Color.RED},quote.y+2:{"color":Color.BLUE}}
    var merged=highlighter._overlay(native_runs,highlighter.lexical.line(quote.x).tokens)
    expect(not merged.has(quote.y+2) and merged[0].color==Color.RED,"GGX spans erase interior native runs while preserving exterior runs")
    var monotonic=true
    for row in range(buffer.get_line_count()):
        var keys=highlighter.get_line_syntax_highlighting(row).keys()
        var sorted=keys.duplicate();sorted.sort()
        if keys!=sorted:monotonic=false
    expect(monotonic,"native TextEdit receives color runs in increasing insertion order")
    if native_delegation:
        var preview=highlighter._preview
        expect(not preview.text.contains("100%") and not preview.text.contains("#123456") and not preview.text.contains("</"),"native preview excludes markup strings/punctuation")
        expect(preview.get_line(quote.x).substr(quote.y,6)==" ".repeat(6),"markup quote opening/value/closing are masked at exact columns")
        var ending=at(buffer,'<Box width="100%">',">")
        expect(preview.get_line(ending.x)[ending.y]==" ","native preview masks opening-tag ending")
        var closing=at(buffer,'<Input value=',"}")
        expect(preview.get_line(closing.x)[closing.y]==" ","native preview masks expression-closing boundary")
        expect(preview.text.contains('"expression string 世界"') and preview.text.contains('# embedded GDScript comment'),"native preview retains embedded strings/comments")
        var reference=TextEdit.new()
        reference.syntax_highlighter=ClassDB.instantiate("GDScriptSyntaxHighlighter")
        reference.text='func ordinary(value: int) -> String:\n    # ordinary GDScript must retain its own native theme\n    return "ordinary string" + str(value + 42)\nvar after: String = "after markup"\nvar embedded = self.textData\nvar conditional = true if self.active else null\n'
        reference.text+='var escaped: String = "escaped \\"quotes\\""'+"\n"
        for item in [["func ordinary",0],["# ordinary GDScript",1],['return "ordinary string"',2],['var after:',3],['var escaped:',6]]:
            var point=at(buffer,item[0],item[0])
            var equal=true
            var first=reference.get_line(item[1]).find(item[0])
            for column in range(buffer.get_line(point.x).length()-point.y):
                if shade(highlighter,point.x,point.y+column)!=shade(reference.syntax_highlighter,item[1],first+column):equal=false
            expect(equal,"native GDScript colors equal stock editor: "+item[0])
        var embedded=at(buffer,'<Input value=',"self.textData")
        var ref_column=reference.get_line(4).find("self.textData")
        var equal=true
        for offset in range("self.textData".length()):
            if shade(highlighter,embedded.x,embedded.y+offset)!=shade(reference.syntax_highlighter,4,ref_column+offset):equal=false
        expect(equal,"embedded expression retains native GDScript colors")
        reference.free()
    else:
        span(buffer,"func ordinary","func","keyword")
        span(buffer,"# ordinary GDScript","# ordinary GDScript must retain its own native theme","comment")
        span(buffer,'var after:',"String","type")
        span(buffer,'var after:','"after markup"',"string")
        span(buffer,'var escaped:','"escaped \\"quotes\\""',"string")
    Profile.set_enabled(true);Profile.reset()
    for repeat in range(3):
        for row in range(buffer.get_line_count()):highlighter._get_line_syntax_highlighting(row)
    var warm=Profile.snapshot()
    expect(warm.counts.get("highlighter.rebuild",0)==0 and warm.counts.get("lexical.scan_line",0)==0,"warm highlights reuse native and lexical caches")
    expect(warm.counts.get("format.parse",0)==0 and warm.counts.get("completion.syntax_revision",0)==0 and warm.counts.get("plugin.build",0)==0,"highlight requests never parse/compile/analyze source")
    if FileAccess.file_exists("res://.godot/edit01-restart"):
        Profile.set_enabled(false)
        store_highlights("highlight-restart-results.json",warm)
        return
    var scanned_before=highlighter.lexical.scanned_lines
    var point=at(buffer,'<Box width="100%">','"100%"')
    buffer.begin_complex_operation()
    buffer.set_line(point.x,buffer.get_line(point.x).replace('"100%"','"changed 世界"'))
    buffer.end_complex_operation()
    await wait()
    span(buffer,'<Box width="changed','"changed 世界"',"string")
    span(buffer,'<Button text="Second',"<Button","tag")
    for row in range(buffer.get_line_count()):highlighter._get_line_syntax_highlighting(row)
    expect(highlighter.lexical.scanned_lines-scanned_before==buffer.get_line_count()-point.x,"incremental edit rescans only changed lexical suffix")
    buffer.undo();await wait()
    expect(buffer.text==source,"native undo restores exact source")
    span(buffer,'<Box width="100%">',"<Box","tag")
    span(buffer,'<Box width="100%">','"100%"',"string")
    buffer.redo();await wait()
    span(buffer,'<Box width="changed','"changed 世界"',"string")
    buffer.undo();await wait()
    var saved=FileAccess.get_file_as_bytes(path)
    buffer.indent_use_spaces=false
    buffer.grab_focus()
    Profile.reset()
    await shortcut(false)
    expect(plugin._services.last_format.ok and plugin._services.last_format.changed,"real native format modifies indentation")
    boundaries(buffer)
    var counts=Profile.snapshot().counts
    expect(counts.get("services.text_event",0)==1,"format still emits one logical revision")
    Profile.reset();await shortcut(true)
    expect(not plugin._services.last_format.changed and Profile.snapshot().counts.get("format.parse",0)==0,"warm native no-op format preserves exact cache")
    expect(FileAccess.get_file_as_bytes(path)==saved,"format/highlighting never auto-saves")
    buffer.undo();await wait()
    expect(buffer.text==source,"one undo restores pre-format text")
    # Incomplete editing remains tolerant and recovers across lines.
    buffer.text=source.replace('<Box width="100%">','<Box width="100%\n            >')
    await wait()
    span(buffer,'<Button text="Second',"<Button","tag")
    span(buffer,'</Body>',"</Body>","tag")
    buffer.text=source;await wait()
    buffer.text=source.replace('name="Say hi"','name="Say \\"hi\\""')
    await wait()
    span(buffer,'<Button name="Say','"Say \\"hi\\""',"string")
    span(buffer,'<Button text="Second',"<Button","tag")
    expect(not plugin._services.Formatter.new().format_source(buffer.text,path).ok,"unsupported literal escapes retain native formatter refusal")
    buffer.text=source;await wait()
    expect(plugin._services.entries[buffer.get_instance_id()].records.is_empty(),"repair clears incomplete/escaped-literal diagnostics")
    var prefs=interface.get_editor_settings()
    var keys=["user_type_color","member_variable_color","string_color","symbol_color","comment_color"]
    var old={}
    var theme_key="text_editor/theme/color_theme"
    old[theme_key]=prefs.get_setting(theme_key)
    prefs.set_setting(theme_key,"Custom")
    await wait(0.8)
    var requested={}
    for index in range(keys.size()):
        var key="text_editor/theme/highlighting/"+keys[index]
        old[key]=prefs.get_setting(key)
        requested[key]=Color.from_hsv(float(index)/keys.size(),0.7,0.9)
        prefs.set_setting(key,requested[key])
    get_tree().root.propagate_notification(EditorSettings.NOTIFICATION_EDITOR_SETTINGS_CHANGED)
    await wait(0.8)
    highlighter=buffer.syntax_highlighter
    highlighter.clear_highlighting_cache()
    expect(highlighter.settings==prefs,"active highlighter retains actual native EditorSettings identity")
    expect(highlighter.color("tag")==requested["text_editor/theme/highlighting/user_type_color"],"active GGX palette uses requested native tag preference")
    for key in requested:expect(prefs.get_setting(key)==requested[key],"custom native theme retains requested color: "+key)
    boundaries(buffer)
    buffer.set_caret_line(21);buffer.set_caret_column(0);buffer.scroll_vertical=17
    await get_tree().process_frame
    buffer.queue_redraw();await RenderingServer.frame_post_draw
    var image=get_tree().root.get_texture().get_image()
    warm.rendered_samples=[]
    for sample in [['<Box width="100%">',"Box","user_type_color"],['<Side><Input',"Input","user_type_color"],['{<Text text="nested"',"Text","user_type_color"],['<Input value=',"value","member_variable_color"]]:
        var location=at(buffer,sample[0],sample[1])
        var glyph=buffer.get_rect_at_line_column(location.x,location.y)
        glyph=glyph.merge(buffer.get_rect_at_line_column(location.x,location.y+sample[1].length()-1))
        var origin=Vector2i(buffer.get_global_position())+glyph.position
        var requested_color: Color=requested["text_editor/theme/highlighting/"+sample[2]]
        var rendered=false
        var closest=10.0
        var closest_color=Color.TRANSPARENT
        for y in range(origin.y,origin.y+glyph.size.y):
            for x in range(origin.x,origin.x+glyph.size.x):
                if x>=0 and y>=0 and x<image.get_width() and y<image.get_height():
                    var pixel=image.get_pixel(x,y)
                    var distance=absf(pixel.r-requested_color.r)+absf(pixel.g-requested_color.g)+absf(pixel.b-requested_color.b)
                    if distance<closest:closest=distance;closest_color=pixel
                    if distance<0.06:rendered=true
        warm.rendered_samples.append({"word":sample[1],"glyph":str(glyph),"origin":str(origin),"expected":requested_color.to_html(),"closest":closest,"observed":closest_color.to_html()})
        expect(rendered,"actual rendered glyph uses requested native theme color: "+sample[1])
    expect(image.save_png("res://highlight-custom-theme.png")==OK,"rendered custom native theme capture")
    for key in old:prefs.set_setting(key,old[key])
    get_tree().root.propagate_notification(EditorSettings.NOTIFICATION_EDITOR_SETTINGS_CHANGED)
    await wait(0.8)
    highlighter.update_cache()
    span(buffer,'<Box width="100%">',"<Box","tag")
    span(buffer,'<Box width="100%">','"100%"',"string")
    buffer.set_caret_line(21);buffer.scroll_vertical=17
    buffer.queue_redraw();await RenderingServer.frame_post_draw
    expect(get_tree().root.get_texture().get_image().save_png("res://highlight-default-theme.png")==OK,"rendered default native theme capture")
    Profile.set_enabled(false)
    if OS.get_environment("GOGO_HIGHLIGHT_ONLY")=="1":
        prefs.set_setting("text_editor/behavior/indent/type",1)
        prefs.set_setting("text_editor/behavior/indent/size",4)
        buffer.indent_use_spaces=true;buffer.indent_size=4
        expect(plugin._build_sources(),"explicit fixture cleanup save validates current native maps")
    store_highlights("highlight-results.json",warm)
func run():
    if not await until(ready,"installed addon ready"):finish();return
    await proof()
    if failed or OS.get_environment("GOGO_HIGHLIGHT_ONLY")=="1":finish();return
    await super.run()
