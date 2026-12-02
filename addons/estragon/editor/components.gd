@tool
extends RefCounted
## Trusted installed resources, not guessed global classes or installation roots.
const ITEMS := [
	{"alias":"Select","canonical":"EstragonSelect","script":preload("../runtime/node/select.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"Option","canonical":"EstragonOption","script":preload("../runtime/node/option.gd"),"dimension":0,"origin":"Estragon native; explicit import"},
	{"alias":"Slider","canonical":"EstragonSlider","script":preload("../runtime/node/slider.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"NumberInput","canonical":"EstragonNumberInput","script":preload("../runtime/node/number_input.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"IntegerInput","canonical":"EstragonIntegerInput","script":preload("../runtime/node/integer_input.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"RadioGroup","canonical":"EstragonRadioGroup","script":preload("../runtime/node/radio_group.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"Radio","canonical":"EstragonRadio","script":preload("../runtime/node/radio.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"Input","canonical":"EstragonInput","script":preload("../runtime/node/input.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"Toggle","canonical":"EstragonToggle","script":preload("../runtime/node/toggle.gd"),"dimension":2,"origin":"native widget"},
	{"alias":"Checkbox","canonical":"EstragonCheckbox","script":preload("../runtime/node/checkbox.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"Grid","canonical":"EstragonGrid","script":preload("../runtime/node/grid.gd"),"dimension":2,"origin":"native layout"},
	{"alias":"Spacer","canonical":"EstragonSpacer","script":preload("../runtime/node/spacer.gd"),"dimension":2,"origin":"native layout"},
	{"alias":"Box","canonical":"EstragonBox","script":preload("../runtime/node/box.gd"),"dimension":2,"origin":"native layout"},
	{"alias":"Text","canonical":"EstragonText","script":preload("../runtime/node/text.gd"),"dimension":2,"origin":"native widget"},
	{"alias":"Rect","canonical":"EstragonRect","script":preload("../runtime/node/rect.gd"),"dimension":2,"origin":"native widget"},
	{"alias":"Button","canonical":"EstragonButton","script":preload("../runtime/node/button.gd"),"dimension":2,"origin":"Estragon native; explicit import"},
	{"alias":"VBox","canonical":"EstragonVBox","script":preload("../runtime/node/vbox.gd"),"dimension":2,"origin":"native layout"},
	{"alias":"HBox","canonical":"EstragonHBox","script":preload("../runtime/node/hbox.gd"),"dimension":2,"origin":"native layout"},
	{"alias":"Entry2D","canonical":"Estragon2D","script":preload("../runtime/node/estragon_2d.gd"),"dimension":2,"origin":"layout entry"},
	{"alias":"Native2D","canonical":"EstragonNative2D","script":preload("../runtime/node/native_2d.gd"),"dimension":2,"origin":"native layout adapter"},
	{"alias":"Native3D","canonical":"EstragonNative3D","script":preload("../runtime/node/native_3d.gd"),"dimension":3,"origin":"native layout adapter"},
	{"alias":"Entry3D","canonical":"Estragon3D","script":preload("../runtime/node/estragon_3d.gd"),"dimension":3,"origin":"layout entry"},
	{"alias":"Element","canonical":"Element","script":preload("../runtime/composition/element.gd"),"dimension":0,"origin":"GGX description type"}
]
static func path(item: Dictionary) -> String: return item.path if item.has("path") else (item.script as Script).resource_path
static func named(name: String) -> Dictionary:
	for item in ITEMS:
		if name in [item.alias,item.canonical]: return item
	return {}
