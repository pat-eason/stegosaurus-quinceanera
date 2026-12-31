class_name Glyph
extends Control
## The picture of the button that does something, for whichever device was used
## last. Drawn in code, and hidden for mouse and touch.

const INK := Color("2a1026")
const PALE := Color("fffaf0")
const KEYS := {
	&"confirm": "Enter", &"back": "Esc", &"undo": "Z", &"hint": "H", &"prev": "Q", &"next": "E",
	&"main": "R", &"reset": "X", &"settings": "Tab", &"move": "Arrows",
}
## Letter and letter color for each face button, by position.
const XBOX := {
	&"south": ["A", Color("7bc65a")], &"east": ["B", Color("f0685c")],
	&"west": ["X", Color("5fb4ee")], &"north": ["Y", Color("ffc93c")],
}
const SONY := {&"south": Color("8fb8f0"), &"east": Color("f58a8a"), &"west": Color("f0a0d0"), &"north": Color("7fd9b4")}
const NINTENDO := {&"south": "B", &"east": "A", &"west": "Y", &"north": "X"}
const PLACES := {&"confirm": &"south", &"back": &"east", &"undo": &"west", &"hint": &"north"}
const PILLS := {
	&"prev": ["LB", "L1", "L"], &"next": ["RB", "R1", "R"], &"reset": ["RS", "R3", "R"],
}

var action: StringName
var side: float


func _init(for_action: StringName, tall := 28.0) -> void:
	action = for_action
	side = tall
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER
	Controls.device_changed.connect(_match_device)
	_match_device()


func _match_device() -> void:
	visible = action != &"" and Controls.steers()
	var wide := side
	if Controls.family == Controls.Family.KEYS:
		wide = maxf(side, _width(KEYS.get(action, "")) + side * 0.5)
	elif PILLS.has(action):
		wide = side * 1.35
	elif action == &"main" and Controls.family == Controls.Family.PLAYSTATION:
		wide = _width("Options") + side * 0.5
	custom_minimum_size = Vector2(wide, side)
	queue_redraw()


func _width(text: String) -> float:
	return Cloth.font(&"label").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(side * 0.52)).x


func _draw() -> void:
	var middle := custom_minimum_size / 2.0
	var r := side / 2.0
	if Controls.family == Controls.Family.KEYS:
		_box(Rect2(Vector2.ZERO, custom_minimum_size), PALE, side * 0.24)
		_write(KEYS.get(action, ""), middle, INK, 0.52)
		return
	if action == &"move":
		_stick(middle, r)
		return
	var maker := Controls.PADS.find(Controls.family)
	if PILLS.has(action) and not (action == &"reset"):
		_box(Rect2(Vector2(0, side * 0.12), Vector2(custom_minimum_size.x, side * 0.76)), INK, side * 0.3)
		_write(PILLS[action][maxi(maker, 0)], middle, PALE, 0.5)
		return
	if action == &"reset": # Pressing the right stick.
		draw_circle(middle, r, INK, true, -1.0, true)
		draw_circle(middle, r * 0.72, PALE, false, 1.6, true)
		_write(PILLS[action][maxi(maker, 0)], middle, PALE, 0.4)
		return
	if action == &"main" or action == &"settings":
		_menu(middle, r)
		return
	var place: StringName = PLACES.get(action, &"south")
	if Controls.family == Controls.Family.NINTENDO and place in [&"south", &"east"]:
		place = &"east" if place == &"south" else &"south"
	draw_circle(middle, r, INK, true, -1.0, true)
	match Controls.family:
		Controls.Family.PLAYSTATION: _shape(place, middle, r * 0.48)
		Controls.Family.NINTENDO: _write(NINTENDO[place], middle, PALE, 0.62)
		_: _write(XBOX[place][0], middle, XBOX[place][1], 0.62)


func _menu(middle: Vector2, r: float) -> void:
	var main := action == &"main"
	match Controls.family:
		Controls.Family.PLAYSTATION:
			if main:
				_box(Rect2(Vector2(0, side * 0.14), Vector2(custom_minimum_size.x, side * 0.72)), INK, side * 0.36)
				_write("Options", middle, PALE, 0.52)
			else: # Share or Create: a small upright pill with rays.
				_box(Rect2(middle - Vector2(r * 0.3, r * 0.45), Vector2(r * 0.6, r * 1.3)), INK, r * 0.3)
				for x: float in [-0.5, 0.0, 0.5]:
					draw_line(middle + Vector2(x * r, -r * 0.62), middle + Vector2(x * r * 1.4, -r), INK, 2.0, true)
		Controls.Family.NINTENDO:
			draw_circle(middle, r, INK, true, -1.0, true)
			draw_line(middle - Vector2(r * 0.5, 0), middle + Vector2(r * 0.5, 0), PALE, r * 0.26)
			if main:
				draw_line(middle - Vector2(0, r * 0.5), middle + Vector2(0, r * 0.5), PALE, r * 0.26)
		_:
			draw_circle(middle, r, INK, true, -1.0, true)
			if main:
				for y: float in [-0.32, 0.0, 0.32]:
					draw_line(middle + Vector2(-r * 0.45, y * r), middle + Vector2(r * 0.45, y * r), PALE, r * 0.15)
			else:
				draw_rect(Rect2(middle - Vector2(r * 0.42, r * 0.4), Vector2.ONE * r * 0.58), PALE, false, 1.6)
				draw_rect(Rect2(middle - Vector2(r * 0.14, r * 0.14), Vector2.ONE * r * 0.58), INK)
				draw_rect(Rect2(middle - Vector2(r * 0.14, r * 0.14), Vector2.ONE * r * 0.58), PALE, false, 1.6)


func _stick(middle: Vector2, r: float) -> void:
	draw_circle(middle, r, INK, true, -1.0, true)
	draw_circle(middle, r * 0.42, PALE, true, -1.0, true)
	for i in 4:
		var out := Vector2.from_angle(i * PI / 2.0)
		var tip := middle + out * r * 0.86
		var half := out.orthogonal() * r * 0.2
		draw_colored_polygon(PackedVector2Array([tip, tip - out * r * 0.24 + half, tip - out * r * 0.24 - half]), PALE)


## Cross, circle, square and triangle.
func _shape(place: StringName, middle: Vector2, r: float) -> void:
	var color: Color = SONY[place]
	var thick := maxf(2.0, r * 0.34)
	match place:
		&"south":
			draw_line(middle - Vector2(r, r) * 0.85, middle + Vector2(r, r) * 0.85, color, thick, true)
			draw_line(middle + Vector2(r, -r) * 0.85, middle + Vector2(-r, r) * 0.85, color, thick, true)
		&"east":
			draw_circle(middle, r, color, false, thick, true)
		&"west":
			draw_rect(Rect2(middle - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), color, false, thick)
		&"north":
			var points := PackedVector2Array()
			for i in 5:
				points.append(middle + Vector2(0, r * 0.14) + Vector2.from_angle(-PI / 2.0 + TAU * i / 3.0) * r * 1.12)
			draw_polyline(points, color, thick, true)


func _box(area: Rect2, color: Color, corner: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(corner))
	if color == PALE:
		box.border_color = INK
		box.set_border_width_all(2)
		box.border_width_bottom = 4
	draw_style_box(box, area)


func _write(text: String, middle: Vector2, color: Color, scaled: float) -> void:
	var font := Cloth.font(&"title")
	var tall := int(side * scaled)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	draw_string(font, middle + Vector2(-wide / 2.0, tall * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)
