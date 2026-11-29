extends SceneTree
const Compiler=preload("res://addons/estragon/compiler/compiler.gd")
var checks:=0
var ok:=true
func check(test: bool,label: String):
    checks+=1
    print("TEXT01_FRONTEND_CHECK ",label,": ",test)
    ok=ok and test
func _initialize():
    var header='extends Node2D\nconst Element = preload("res://addons/estragon/runtime/composition/element.gd")\nconst Text = preload("res://addons/estragon/runtime/node/text.gd")\nconst Submit = preload("res://addons/estragon/runtime/node/button.gd")\nconst Check = preload("res://addons/estragon/runtime/node/checkbox.gd")\n'
    var source=header+'func view(): return <Text text="مرحبا é" autowrap_mode={3} text_direction={2} language="ar" horizontal_alignment={2} localize={false} max_width="200px" />\nfunc button(): return <Submit autowrap_mode={3}>Wrapped label</Submit>\nfunc checkbox(): return <Check autowrap_mode={3}>Checkbox label</Check>\n'
    var result=Compiler.compile(source,"tests/text/Probe.gogo","res://tests/text/generated/Probe.gd")
    check(result.ok,"native text metadata/GGX compile")
    if result.ok:
        var script=GDScript.new()
        script.resource_path="res://tests/text/generated/Probe.gd"
        script.source_code=result.code
        var valid=script.reload()==OK
        check(valid,"actual native text property types")
        if not valid: quit(1); return
        var host=script.new()
        var description=host.view()
        check(description.properties.text=="مرحبا é" and description.properties.language=="ar" and not description.properties.localize,"Unicode and explicit localization preserved")
        check(description.properties.autowrap_mode==3 and description.properties.text_direction==2,"native enum values preserved")
        check(host.button().properties.autowrap_mode==3 and host.checkbox().properties.autowrap_mode==3,"inherited control text metadata")
        var again=Compiler.compile(source,"tests/text/Probe.gogo","res://tests/text/generated/Probe.gd")
        check(result.code==again.code and result.source_map.serialize()==again.source_map.serialize(),"deterministic code and maps")
        check(result.source_map.source.text==source,"exact authored text map")
        host.free()
    for attribute in ['autowrap_mode="bad"','text_direction="rtl"','font_size="large"','horizontal_alignment="center"','localize="no"','wrap_text={true}']:
        var bad=Compiler.compile(header+'func view(): return <Text '+attribute+' />\n',"tests/text/Bad.gogo","res://tests/text/generated/Bad.gd")
        check(not bad.ok and not bad.diagnostics.is_empty() and bad.diagnostics[0].span.start.line==6,"authored type/unknown property rejection "+attribute)
    print("TEXT01_FRONTEND_ASSERTIONS ",checks," ok=",ok)
    if ok: print("TEXT01_FRONTEND_OK")
    quit(0 if ok else 1)
