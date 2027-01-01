class_name RunShelf
extends DecorBox
## The box for the whole party: fabrics by the patch and seven kinds of thing,
## behind little tabs. Fabrics are named "fabric:3".

signal turned_to(tab: int)

const TABS := [
	["Fabric", "colors", []],
	["Seating", "sofa", ["dance_floor", "guest_table", "party_chair", "armchair", "stool", "chair", "round_table", "side_table", "cushion_pile", "rug_round", "rug_long"]],
	["Food", "food", ["feast_table", "cake_tower", "cupcakes", "pan_dulce", "punch_cups", "teacups", "candy_jar", "doily", "long_table"]],
	["Flowers", "decorations", ["flower_column", "marigold_pot", "vase", "bouquet", "flower_arch", "petal_path", "cactus", "marigold_garland", "flower_hoop"]],
	["Hanging", "lamp", ["papel_picado", "fairy_lights", "paper_lanterns", "xv_medallion", "ribbon_swag", "paper_fans", "photo_string", "dino_banner", "wall_quilt", "sun_mirror"]],
	["Fun", "music", ["pinata_star", "pinata_dino", "pinata_heart", "balloons", "jukebox", "plush_dino", "last_doll", "guitar", "music_box", "tiara_cushion", "heels_box", "photo_frame", "candles", "jar_lights", "lantern_stand", "candle_stand", "gift_big", "gift_pile", "lamp", "trunk", "mirror"]],
]
const BRUSHES := ["One patch", "Whole row", "Everywhere"]

var tab := 0
var brush := -1 # The fabric in hand.
var size_of_brush := 0

var _tabs := Cloth.row(6)
var _tab_buttons: Array[FeltButton] = []


func _init() -> void:
	super()
	for extra: Array in [[&"redo", "Redo", "turn"], [&"brush", BRUSHES[0], "broom"], [&"match", "Copy a patch", "copy"]]:
		var button := FeltButton.make("" if Cloth.compact and extra[0] != &"brush" else extra[1], &"milk", extra[2], &"", &"small")
		button.padding = Vector4(13, 7, 13, 9)
		button.custom_minimum_size = Vector2(48, 48)
		button.accessibility_name = extra[1]
		button.tooltip_text = extra[1]
		button.pressed.connect(func() -> void: tool_used.emit(extra[0]))
		_buttons[extra[0]] = button
		_tools.add_child(button)
	add_child(_tabs)
	_tabs.mouse_filter = MOUSE_FILTER_IGNORE
	for i in TABS.size():
		var button := FeltButton.new(&"sky")
		button.padding = Vector4(9, 6, 9, 8)
		button.custom_minimum_size = Vector2(48, 48)
		button.accessibility_name = TABS[i][0]
		button.tooltip_text = TABS[i][0]
		button.pressed.connect(open_tab.bind(i))
		_tab_buttons.append(button)
		_tabs.add_child(button)


func open_tab(which: int) -> void:
	tab = posmod(which, TABS.size())
	page = 0
	brush = -1
	var list := []
	if tab == 0:
		for i in range(2, RunHall.FABRICS.size()):
			list.append("fabric:%d" % i)
		list.append_array(["fabric:0", "fabric:1"])
	else:
		list = TABS[tab][2]
	for i in TABS.size():
		var here := i == tab
		_tab_buttons[i].wear(&"marigold" if here else &"sky", 5.0)
		_tab_buttons[i].write(TABS[i][0] if here and not Cloth.compact else "", TABS[i][1], &"small")
	fill(list)
	Sounds.play(&"paper")
	turned_to.emit(tab)


func show_tools(on: bool, snapping: bool) -> void:
	super(on, snapping)
	for tool: Array in TOOLS.slice(0, 4): # Pictures only, so the tabs keep their room.
		_buttons[tool[0]].write("", tool[2], &"small")
	var painting := tab == 0
	_buttons[&"snap"].visible = not painting
	_buttons[&"redo"].visible = true
	_buttons[&"brush"].visible = painting
	_buttons[&"match"].visible = painting
	_buttons[&"brush"].write(BRUSHES[size_of_brush], "" if Cloth.compact else "broom", &"small")
	_place()


func can_redo(on: bool) -> void:
	_buttons[&"redo"].disabled = not on


func matching(on: bool) -> void:
	_buttons[&"match"].chosen = on


func pick_up(fabric: int) -> void:
	brush = fabric
	_show()


func _choice(kind: String) -> FeltButton:
	if not kind.begins_with("fabric:"):
		return super(kind)
	var which := int(kind.trim_prefix("fabric:"))
	var button := FeltButton.new(&"petal")
	button.padding = Vector4.ONE * 5.0
	button.custom_minimum_size = Vector2.ONE * _side()
	button.accessibility_name = RunHall.FABRICS[which][0]
	button.tooltip_text = RunHall.FABRICS[which][0]
	button.fill(Swatch.new(which, _side() - 14.0))
	button.chosen = brush == which
	button.set_meta(&"kind", kind)
	button.pressed.connect(func() -> void: wanted.emit(kind))
	return button


func _place() -> void:
	super()
	_tabs.size = _tabs.get_combined_minimum_size()
	_tabs.position = Vector2(_tray.size.x - _tabs.size.x, _tools.position.y)


func _process(_delta: float) -> void:
	if not is_equal_approx(_tray.position.y + _tray.size.y, size.y) or _tray.size != _tray.get_combined_minimum_size():
		_place()


func pictured() -> Array:
	var all := []
	for group: Array in TABS:
		all.append_array(group[2])
	return all


## A square of printed cotton, drawn flat.
class Swatch extends Control:
	var which := 0

	func _init(of: int, side: float) -> void:
		which = of
		custom_minimum_size = Vector2.ONE * side
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var of: Array = RunHall.FABRICS[which]
		var side := custom_minimum_size.x
		var cloth := Color(of[2])
		var ink := Color(of[3])
		draw_rect(Rect2(0, 0, side, side), cloth)
		var step := side / 6.0
		match of[1]:
			Felt.Pattern.GINGHAM:
				for i in 3:
					draw_rect(Rect2(i * step * 2, 0, step, side), Color(ink, 0.6))
					draw_rect(Rect2(0, i * step * 2, side, step), Color(ink, 0.6))
			Felt.Pattern.STRIPES:
				for i in 3:
					draw_rect(Rect2(i * step * 2, 0, step, side), ink)
			_:
				for i in 9:
					var at := Vector2(i % 3 + 0.5, i / 3 + 0.5) * step * 2.0
					if of[1] == Felt.Pattern.FLORAL:
						for j in 5:
							draw_circle(at + Vector2.from_angle(j * TAU / 5) * step * 0.42, step * 0.34, ink.lightened(0.15), true, -1.0, true)
						draw_circle(at, step * 0.26, Color(of[5]), true, -1.0, true)
					else:
						draw_circle(at, step * 0.5, ink, true, -1.0, true)
