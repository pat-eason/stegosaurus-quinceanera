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
const BRUSHES := ["", ", whole row", ", everywhere"]

var tab := 0
var brush := -1 # The fabric in hand.
var size_of_brush := 0

var _tabs := FeltPatch.soft(&"milk")
var _tab_buttons: Array[FeltButton] = []
var _size := SizeIcon.new()


func _init() -> void:
	_tabs.alive = false # Not a text box.
	super()
	add_child(_tabs)
	move_child(_tabs, 0) # Behind the strip, like dividers in a box.
	_tabs.corner = 26.0
	_tabs.padding = Vector4(14, 0, 14, 0)
	_tabs.mouse_filter = MOUSE_FILTER_STOP
	var row := Cloth.row(0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in TABS.size():
		var held := CenterContainer.new()
		held.mouse_filter = MOUSE_FILTER_IGNORE
		var room := _tab_room()
		held.custom_minimum_size = Vector2(room.x, room.y - 20.0)
		held.add_child(Cloth.icon(TABS[i][1], 27.0))
		var button := FeltButton.item(held, TABS[i][0], room, &"tab")
		held.size_flags_vertical = SIZE_SHRINK_BEGIN
		button.tooltip_text = TABS[i][0]
		button.focus_mode = FOCUS_NONE # The shoulder buttons go through them.
		button.pressed.connect(open_tab.bind(i))
		_tab_buttons.append(button)
		row.add_child(button)
	_tabs.fill(row)
	var button := FeltButton.disc(_size, "How much to sew", 48.0 if Cloth.compact else 44.0)
	button.tooltip_text = "How much to sew"
	button.focus_mode = FOCUS_NONE
	button.pressed.connect(func() -> void: tool_used.emit(&"brush"))
	_buttons[&"brush"] = button
	add_child(button)


func _tab_room() -> Vector2:
	return Vector2(50, 54) if Cloth.compact else Vector2(53, 58)


func _wide() -> float:
	return 462.0 if Cloth.compact else 690.0


func open_tab(which: int) -> void:
	tab = posmod(which, TABS.size())
	page = 0
	brush = -1
	_in_hand = ""
	var list := []
	if tab == 0:
		for i in range(2, RunHall.FABRICS.size()):
			list.append("fabric:%d" % i)
		list.append_array(["fabric:0", "fabric:1"])
	else:
		list = TABS[tab][2]
	for i in TABS.size():
		var icon: Control = _tab_buttons[i].find_children("*", "TextureRect", true, false)[0]
		icon.material = null if i == tab else _gray()
		icon.scale = Vector2.ONE * (1.0 if i == tab else 0.86)
		icon.pivot_offset = icon.custom_minimum_size / 2.0
	_buttons[&"brush"].visible = tab == 0 and not Controls.steers()
	fill(list)
	Sounds.play(&"paper")
	turned_to.emit(tab)


static var _put_aside: ShaderMaterial

static func _gray() -> ShaderMaterial:
	if not _put_aside:
		_put_aside = ShaderMaterial.new()
		_put_aside.shader = preload("res://shaders/gray.gdshader")
	return _put_aside


func can_undo(on: bool, again := false) -> void:
	super(on, again)
	_buttons[&"brush"].visible = tab == 0 and not Controls.steers()


## One patch, then a whole row, then everywhere.
func next_size() -> void:
	size_of_brush = (size_of_brush + 1) % 3
	_size.covers = size_of_brush
	_size.queue_redraw()


func pick_up(fabric: int) -> void:
	brush = fabric
	if fabric >= 0: # Turn to where it lies, after copying one off the floor.
		var at := kinds.find("fabric:%d" % fabric) / _per_page()
		if at != page:
			page = at
			_show()
	hold("fabric:%d" % fabric if fabric >= 0 else "")


func _choice(kind: String) -> FeltButton:
	if not kind.begins_with("fabric:"):
		return super(kind)
	var which := int(kind.trim_prefix("fabric:"))
	return _lay(kind, Swatch.new(which, _side() - 8.0), RunHall.FABRICS[which][0])


func _beside() -> float:
	return _size.custom_minimum_size.x + 22.0 if _buttons[&"brush"].visible else 0.0


func _place() -> void:
	super()
	var button: FeltButton = _buttons[&"brush"]
	button.size = button.custom_minimum_size
	button.position = Vector2(_tray.position.x + _tray.size.x + 10.0, _tray.position.y + (tall() - button.size.y) / 2.0)
	_tabs.size = Vector2(_tab_room().x * TABS.size() + 30.0, _tab_room().y)
	_tabs.position = Vector2(_tray.position.x + (_tray.size.x - _tabs.size.x) / 2.0, _tray.position.y - (32.0 if Cloth.compact else 35.0)).round()
	_shoulders(Rect2(_tabs.position, Vector2(_tabs.size.x, 36.0)), true)


## How far up the box reaches, tabs and all.
func top() -> float:
	return global_position.y + _tabs.position.y


func pictured() -> Array:
	var all := []
	for group: Array in TABS:
		all.append_array(group[2])
	return all


## Nine little patches, with the ones a tap will cover filled in.
class SizeIcon extends Control:
	var covers := 0

	func _init() -> void:
		custom_minimum_size = Vector2(25, 25)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 9:
			var on := i == 4 if covers == 0 else i / 3 == 1 if covers == 1 else true
			draw_rect(Rect2(i % 3 * 8.8, i / 3 * 8.8, 7.4, 7.4), Cloth.color(&"rosa") if on else Color("e3cfae"))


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
