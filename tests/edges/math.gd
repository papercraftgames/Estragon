extends SceneTree
const Core=preload("res://addons/estragon/runtime/node/internal/layout_core.gd")
const Length=preload("res://addons/estragon/runtime/node/internal/length.gd")
const Geometry=preload("res://addons/estragon/runtime/node/internal/geometry_contract.gd")
var checks:=0
var failed:=false
func check(ok:bool,label:String):
    checks+=1
    failed=failed or not ok
    print("LAYOUT02B_MATH ",label,": ",ok)
func model(values:Dictionary={}):
    var node=Core.new()
    node.configure(Vector3(-1,-1,0),0,false,0,Vector3.ZERO,Vector3.ZERO)
    var specs={}
    for key in values: specs[key]=Length.parse(values[key],Length.domain(key))
    node.set_lengths(specs,0,0,1,0)
    node.set_strategy("none")
    return node
func spec(node,key,value):
    var values=node.length_specs.duplicate()
    values[key]=Length.parse(value,Length.domain(key))
    node.set_lengths(values,node.grow,node.stretch,1,node.axis)
func layout(node):
    node.prepare(Vector3(800,600,0),Vector2(800,600))
    node.arrange(node.measure())
func _initialize():
    for axis in range(2):
        var size_key=["width","height"][axis]
        var cross_key=["height","width"][axis]
        var start=["left","top"][axis]
        var end=["right","bottom"][axis]
        var parent=model({"width":400,"height":400,"padding":20,"border_width":5})
        var child=model({size_key:80,cross_key:30,end:20,"margin":5})
        parent.set_children([child])
        layout(parent)
        check(child.offset[axis]==270 and child.size[axis]==80,"end-only final80 pins270 axis"+str(axis))
        spec(child,size_key,120)
        layout(parent)
        check(child.offset[axis]==230,"dynamic120 pins230 axis"+str(axis))
        spec(child,size_key,"auto")
        spec(child,start,10)
        layout(parent)
        check(child.offset[axis]==40 and child.size[axis]==310,"pair40/310 axis"+str(axis))
        var descendant=model({size_key:"50%",cross_key:10})
        child.set_children([descendant])
        layout(parent)
        check(descendant.size[axis]==155,"pair allocation supplies descendant percent axis"+str(axis))
        spec(child,"min_"+size_key,330)
        layout(parent)
        check(child.offset[axis]==40 and child.size[axis]==330,"minimum wins retains start axis"+str(axis))
        spec(child,"min_"+size_key,0)
        spec(child,"max_"+size_key,200)
        layout(parent)
        check(child.offset[axis]==40 and child.size[axis]==200,"maximum wins retains start axis"+str(axis))
        spec(child,start,"auto")
        layout(parent)
        check(child.offset[axis]+child.size[axis]+5==355,"end-only pins constrained actual size axis"+str(axis))
        spec(child,end,-20)
        layout(parent)
        check(child.offset[axis]+child.size[axis]+5==395,"negative end extends axis"+str(axis))
        spec(child,end,0)
        layout(parent)
        check(child.offset[axis]+child.size[axis]+5==375,"zero is active axis"+str(axis))
        for strategy in ["stack","wrap","grid","none"]:
            parent.axis=axis
            parent.set_strategy(strategy,"start",{"columns":2})
            spec(child,end,20)
            layout(parent)
            check(child.positioned(axis) and parent.flow_indices==([0] if strategy in ["grid","none"] or axis!=parent.axis else []),"edge ownership slots "+strategy+str(axis))
        var auto=model()
        auto.set_children([model({size_key:90,cross_key:30,end:10})])
        layout(auto)
        check(auto.size[axis]==0,"positioned end does not create auto floor axis"+str(axis))
    for axis in range(2):
        var grid=model({"width":400,"height":300})
        grid.set_strategy("grid","start",{"columns":2,"rows":["1fr"]})
        grid.set_policy(["stretch","stretch","start"])
        var partial=model({["left","top"][axis]:10,["right","bottom"][axis]:20})
        grid.set_children([partial,model({"width":10,"height":10})])
        layout(grid)
        check(grid.flow_indices==[0,1] and partial.size[axis]==(370 if axis==0 else 270) and partial.size[1-axis]==(300 if axis==0 else 200),"partial Grid pair overrides only its size axis "+str(axis))
    var fractional=model({"width":400.5,"height":300.5,"padding_left":17.25,"padding_right":8.5,"padding_top":11.5,"padding_bottom":6.25,"border_width":3.5,"scrollbar_size":12.25})
    fractional.set_scroll_axes(Vector2.ONE)
    var pair=model({"left":6.5,"right":9.25,"top":4.5,"bottom":8.25,"margin_left":3,"margin_right":5,"margin_top":2.5,"margin_bottom":4})
    fractional.set_children([pair])
    layout(fractional)
    check(pair.offset.is_equal_approx(Vector3(30.25,22,0)) and pair.size.is_equal_approx(Vector3(331.75,244.25,0)),"fractional asymmetric insets margins and dual gutters count once")
    var bounded=model({"width":150,"height":200})
    var wrap=model({"left":10,"right":10,"gap":10})
    wrap.set_strategy("wrap")
    wrap.set_children([model({"width":60,"height":20}),model({"width":60,"height":20}),model({"width":60,"height":20})])
    bounded.set_children([wrap])
    layout(bounded)
    check(wrap.size==Vector3(130,50,0),"pair width is authority for bounded dependent Wrap height")
    check(Geometry.allocation({"left":0,"right":0,"stretch":1},"row").is_empty(),"paired main leaves real cross stretch eligible")
    check(Geometry.allocation({"top":0,"bottom":0,"grow":1},"row").is_empty(),"paired cross leaves real main growth eligible")
    check(not Geometry.allocation({"top":0,"bottom":0,"stretch":1},"row").is_empty(),"paired cross rejects competing cross stretch")
    for values in [{"x":0,"left":0},{"y":0,"top":0},{"left":0,"right":0,"width":10},{"top":0,"bottom":0,"height":"20px"},{"left":0,"right":"@0px"},{"top":"@0px","bottom":0}]:
        check(not Geometry.error(values).is_empty(),"conflict "+str(values))
    for key in Geometry.EDGES:
        for value in [0,-20,"auto","@20px","@-2.5in","@1e2px","10%","@10vw","@2cm","@2mm","@2q","@2pt","@2pc","@2vh","@2vmin","@2vmax"]:
            check(not Length.parse(value,Length.domain(key)).has("error"),"sole grammar "+key+str(value))
    print("LAYOUT02B_MATH_ASSERTIONS ",checks," failed=",failed)
    if not failed: print("LAYOUT02B_MATH_OK")
    quit(1 if failed else 0)
